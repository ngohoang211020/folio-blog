---
title: When would you choose AWS Lambda over ECS/EKS for a Java workload?
topic: aws
kind: concept
difficulty: medium
tags: [aws, serverless, lambda, ecs, eks, snapstart, cold-start, cost]
order: 30
spokenAnswer: >-
  I choose based on the traffic shape, the runtime model and who operates it. Lambda shines for event-driven, spiky or
  low-volume work: S3 or DynamoDB stream triggers, SQS consumers, scheduled jobs, webhooks, glue between services. It
  scales per request, scales to zero, and there's no server or cluster to patch. For Java the trade-offs are cold
  starts, which can be a few seconds with a heavy framework, the fifteen-minute maximum duration, one request per
  execution environment, and burst concurrency that can overwhelm a relational database. I mitigate with SnapStart,
  which restores a snapshot of the initialized JVM, slimmer frameworks or GraalVM native images, provisioned
  concurrency for latency-sensitive paths, and RDS Proxy for connections. For a steady, high-throughput Spring Boot API
  with connection pools, caches, long-lived connections or long jobs, containers on ECS Fargate or EKS are cheaper and
  more predictable, because one JVM handles hundreds of concurrent requests and there are no cold starts after warmup.
  Above a moderate sustained load, containers usually win on cost. In practice I mix them: the core API on containers,
  and Lambdas for async processing, scheduled tasks and integration glue.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**Lambda**: functions invoked per event, billed per millisecond of execution, scale to zero, no infrastructure. Best for **event-driven, spiky, low-to-moderate volume** work and glue. **ECS/EKS**: long-running containers billed per provisioned vCPU/GB, best for **steady, high-throughput, latency-sensitive services**, long-lived connections and heavy frameworks. For Java the deciding factors are **cold starts, concurrency model, database connections, duration limits and cost at sustained load**.

## How Lambda runs Java under the hood

```mermaid
sequenceDiagram
  participant Src as Event source
  participant Svc as Lambda service
  participant Env as Execution environment (Firecracker microVM)
  Src->>Svc: invoke
  alt no warm environment
    Svc->>Env: create microVM, download code
    Env->>Env: start JVM, load classes, run static init + handler constructor (INIT)
  end
  Svc->>Env: invoke handler (one event at a time)
  Env-->>Svc: result
  Note over Env: environment frozen, reused for later invocations (warm), eventually reclaimed
```

Key mechanics:
- **One concurrent request per execution environment.** 100 concurrent requests = 100 JVMs. (Containers: one JVM serves hundreds of concurrent requests.)
- **Cold start** = microVM + JVM start + class loading + your init (Spring context, SDK clients). Plain Java with a small jar: a few hundred ms to ~1 s; full Spring Boot: often several seconds.
- **Memory setting controls CPU** proportionally (up to 10,240 MB and 6 vCPUs). Java often benefits from 1-2 GB even if it doesn't need the memory, because more CPU speeds up JIT and init.
- **Limits**: max duration 15 minutes; synchronous payload 6 MB; `/tmp` configurable up to 10 GB; default account concurrency quota 1,000 per region (raisable), with per-function scaling rate limits.
- **Billing**: requests + GB-seconds at 1 ms granularity (cheaper on Graviton/arm64).

### Cold start mitigations for Java

| Technique | Effect | Trade-off |
|---|---|---|
| **SnapStart** | snapshots the initialized environment, restores it on cold start; often cuts Java cold starts to sub-second | uniqueness issues (random seeds, cached credentials, connections) must be handled with restore hooks |
| Provisioned concurrency | pre-initialized environments, no cold start | you pay for idle; similar to running containers |
| Lighter framework | plain handlers, Micronaut/Quarkus, or Spring Cloud Function with care | less Spring convenience |
| GraalVM native image (custom runtime) | very fast startup, low memory | build complexity, reflection config, peak throughput may be lower than JIT |
| Tiered compilation tweak | `JAVA_TOOL_OPTIONS=-XX:+TieredCompilation -XX:TieredStopAtLevel=1` speeds short invocations | lower peak performance |
| Init work in constructor/static | reused across warm invocations; included in SnapStart snapshot | none |

## Java handler example

```java
// SQS-triggered function with partial batch failure reporting
public class OrderEventsHandler implements RequestHandler<SQSEvent, SQSBatchResponse> {

    // Created once per execution environment (and captured by SnapStart), reused across invocations
    private static final ObjectMapper JSON = new ObjectMapper();
    private static final DynamoDbClient DDB = DynamoDbClient.builder()
            .httpClient(UrlConnectionHttpClient.create())          // lighter than Apache/Netty for Lambda
            .build();

    @Override
    public SQSBatchResponse handleRequest(SQSEvent event, Context ctx) {
        List<SQSBatchResponse.BatchItemFailure> failures = new ArrayList<>();
        for (SQSEvent.SQSMessage m : event.getRecords()) {
            try {
                OrderEvent e = JSON.readValue(m.getBody(), OrderEvent.class);
                process(e);                                          // must be idempotent: at-least-once delivery
            } catch (Exception ex) {
                failures.add(new SQSBatchResponse.BatchItemFailure(m.getMessageId())); // only this message is retried
            }
        }
        return new SQSBatchResponse(failures);                       // requires ReportBatchItemFailures on the mapping
    }

    private void process(OrderEvent e) { /* conditional PutItem keyed by event id for dedupe */ }
}
```

```java
// SnapStart runtime hooks (CRaC API): refresh things that must not be shared across restored copies
public class Hooks implements org.crac.Resource {
    public Hooks() { org.crac.Core.getGlobalContext().register(this); }
    @Override public void beforeCheckpoint(org.crac.Context<? extends org.crac.Resource> c) { /* close pools, warm code paths */ }
    @Override public void afterRestore(org.crac.Context<? extends org.crac.Resource> c)   { /* reseed RNGs, reconnect */ }
}
```

## Comparison

| | Lambda | ECS Fargate | EKS |
|---|---|---|---|
| Unit | function invocation | task (container group) | pod on nodes (EC2 or Fargate) |
| Scaling | per request, to zero, very fast | service autoscaling, minutes | HPA/Karpenter, minutes |
| Concurrency per JVM | 1 | hundreds (threads / virtual threads) | hundreds |
| Max duration | 15 min | unlimited | unlimited |
| Cold start | yes (mitigable) | only at task start | only at pod start |
| DB connections | bursty; use **RDS Proxy** | stable Hikari pools | stable pools |
| Pricing | per request + GB-ms | per vCPU/GB-hour | nodes + control plane fee |
| Ops burden | lowest | low | highest (cluster, upgrades, add-ons) |
| Networking | optional VPC attach (Hyperplane ENIs) | awsvpc ENI per task | CNI, service mesh options |
| Best for | events, glue, cron, spiky APIs | steady services, simple ops | platform teams, k8s ecosystem, portability |

## Cost intuition

A rough mental model (prices vary by region and change, so compute with the AWS pricing calculator for real decisions):

- Lambda cost scales **linearly with requests × duration × memory**. At zero traffic it costs zero.
- A container costs the same whether it handles 1 or 500 concurrent requests per second.

Example: an API at a steady 200 requests/s, 100 ms average at 1 GB on Lambda is ~20 GB-s per second of wall time, i.e. ~52M GB-s/month plus ~520M requests. That typically lands in the high hundreds to over a thousand dollars per month, while a handful of 1 vCPU / 2 GB Fargate tasks able to serve the same load costs a fraction of that. At 2 requests/s, Lambda is cheaper by far because the containers would sit idle. The **break-even** is usually at moderate sustained utilization; the more steady the load, the more containers win.

## Database connections: the classic Lambda trap

1,000 concurrent Lambda environments each opening a Hikari pool of 10 = 10,000 connections against a Postgres that handles a few hundred. Solutions:
- **RDS Proxy** (pooling and multiplexing, also smoother failovers).
- Pool size **1** per environment; one connection per concurrent invocation.
- **Reserved concurrency** on the function to cap parallelism (also protects downstream APIs).
- Prefer DynamoDB or the RDS Data API for Lambda-heavy architectures.

## Decision guide

```mermaid
flowchart TD
  A{"Triggered by events, schedule or rare/spiky traffic?"} -- yes --> B{"Each unit of work < 15 min?"}
  A -- no, steady traffic --> C["Containers (ECS/EKS)"]
  B -- no --> C
  B -- yes --> D{"Strict p99 latency with heavy framework?"}
  D -- "yes and no budget for provisioned concurrency" --> C
  D -- no --> E{"Talks to RDBMS at high concurrency?"}
  E -- yes --> F["Lambda + RDS Proxy + reserved concurrency"]
  E -- no --> G[Lambda]
```

## Production story

A team ran a Spring Boot REST API on Lambda via an adapter. At steady business-hours traffic it cost about 4x a comparable Fargate service, p99 latency was dominated by multi-second cold starts after every deployment and scale-out, and a promotion burst opened thousands of Postgres connections, which took the database down. They moved the synchronous API to ECS Fargate (3 tasks min, autoscaling), kept Lambda for S3 image processing, nightly exports and SQS-driven webhook delivery, and added RDS Proxy plus reserved concurrency to the remaining DB-touching functions. Cost dropped by more than half and the cold-start latency spikes vanished.

## Common follow-ups

- **"Do virtual threads change this?"** They make containers even more efficient for I/O-bound APIs (many concurrent requests per JVM); inside Lambda they help fan out work within one invocation but don't change the one-request-per-environment model.
- **"Lambda for Kafka consumers?"** Possible via MSK/self-managed Kafka event source mappings; fine for moderate throughput, but consumer groups on containers give more control.
- **"What about long jobs?"** Step Functions to orchestrate many Lambdas, or ECS tasks / AWS Batch for long-running work.
- **"Vendor lock-in?"** Keep business logic in plain Java modules; handlers are thin adapters.

## Pitfalls

- Running a heavy Spring Boot monolith on Lambda and fighting cold starts forever.
- Creating SDK clients or DB connections inside the handler method instead of once per environment.
- Unbounded concurrency hammering a relational database or rate-limited third party.
- SnapStart with unique state captured in the snapshot (same random seed, stale credentials).
- Forgetting partial batch responses, so one bad SQS message forces the whole batch to retry.
- Comparing costs at average load only and ignoring idle time or peaks.
