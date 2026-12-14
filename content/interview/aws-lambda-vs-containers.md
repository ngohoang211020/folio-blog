---
title: When would you choose AWS Lambda over ECS/EKS for a Java workload?
topic: aws
kind: concept
difficulty: medium
tags: [aws, serverless, lambda, ecs, eks, snapstart, cold-start, cost]
order: 30
spokenAnswer: >-
  I choose based on the traffic shape, the runtime model, and who operates it. Lambda shines for event driven, spiky,
  or low volume work. Think S3 or DynamoDB stream triggers, SQS consumers, scheduled jobs, webhooks, and glue between
  services. It scales per request and scales to zero. There is no server or cluster to patch. For Java, there are trade
  offs. Cold starts can take a few seconds with a heavy framework. The maximum duration is fifteen minutes. Each
  execution environment handles one request at a time. And burst concurrency can overwhelm a relational database. I
  mitigate this with SnapStart, which restores a snapshot of the initialized JVM. I also use slimmer frameworks or
  GraalVM native images, provisioned concurrency for latency sensitive paths, and RDS Proxy for connections. Now take a
  steady, high throughput Spring Boot API with connection pools, caches, long lived connections, or long jobs. For that,
  containers on ECS Fargate or EKS are cheaper and more predictable. One JVM handles hundreds of concurrent requests,
  and there are no cold starts after warmup. Above a moderate steady load, containers usually win on cost. In practice,
  I mix them. The core API runs on containers. Lambdas handle async processing, scheduled tasks, and integration glue.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**Lambda** runs functions once per event. You pay per millisecond of execution. It scales to zero, and there is no infrastructure to manage. It is best for **event-driven, spiky, low-to-moderate volume** work and glue code. **ECS/EKS** runs long-lived containers, and you pay per provisioned vCPU/GB. It is best for **steady, high-throughput, latency-sensitive services**, long-lived connections, and heavy frameworks. For Java, the deciding factors are **cold starts, the concurrency model, database connections, duration limits, and cost under steady load**.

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
- **One concurrent request per execution environment.** 100 concurrent requests means 100 JVMs. (In containers, one JVM serves hundreds of concurrent requests.)
- **Cold start** = microVM + JVM start + class loading + your init (Spring context, SDK clients). Plain Java with a small jar takes a few hundred ms to ~1 s. Full Spring Boot often takes several seconds.
- **The memory setting controls CPU** in proportion (up to 10,240 MB and 6 vCPUs). Java often gains from 1-2 GB even when it doesn't need the memory. More CPU speeds up JIT and init.
- **Limits**: max duration is 15 minutes. The synchronous payload limit is 6 MB. You can configure `/tmp` up to 10 GB. The default account concurrency quota is 1,000 per region (you can raise it), and each function has scaling rate limits.
- **Billing**: requests + GB-seconds, at 1 ms granularity (cheaper on Graviton/arm64).

### Cold start mitigations for Java

| Technique | Effect | Trade-off |
|---|---|---|
| **SnapStart** | takes a snapshot of the initialized environment and restores it on cold start; often cuts Java cold starts to under a second | you must handle uniqueness issues (random seeds, cached credentials, connections) with restore hooks |
| Provisioned concurrency | pre-initialized environments, no cold start | you pay for idle time; similar to running containers |
| Lighter framework | plain handlers, Micronaut/Quarkus, or Spring Cloud Function used with care | less Spring convenience |
| GraalVM native image (custom runtime) | very fast startup, low memory | build complexity, reflection config, peak throughput may be lower than with JIT |
| Tiered compilation tweak | `JAVA_TOOL_OPTIONS=-XX:+TieredCompilation -XX:TieredStopAtLevel=1` speeds up short invocations | lower peak performance |
| Init work in constructor/static | reused across warm invocations; included in the SnapStart snapshot | none |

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
| Cold start | yes (you can reduce it) | only at task start | only at pod start |
| DB connections | bursty; use **RDS Proxy** | stable Hikari pools | stable pools |
| Pricing | per request + GB-ms | per vCPU/GB-hour | nodes + control plane fee |
| Ops burden | lowest | low | highest (cluster, upgrades, add-ons) |
| Networking | optional VPC attach (Hyperplane ENIs) | awsvpc ENI per task | CNI, service mesh options |
| Best for | events, glue, cron, spiky APIs | steady services, simple ops | platform teams, k8s ecosystem, portability |

## Cost intuition

Here is a rough mental model. Prices vary by region and change over time, so use the AWS pricing calculator for real decisions.

- Lambda cost grows **linearly with requests × duration × memory**. At zero traffic, it costs zero.
- A container costs the same whether it handles 1 or 500 concurrent requests per second.

Here's an example. Take an API at a steady 200 requests/s, 100 ms on average, at 1 GB on Lambda. That is ~20 GB-s per second of wall time. So you get ~52M GB-s/month plus ~520M requests. That usually lands somewhere from the high hundreds to over a thousand dollars per month. A handful of 1 vCPU / 2 GB Fargate tasks can serve the same load for a fraction of that. At 2 requests/s, Lambda is far cheaper, because the containers would sit idle. The **break-even** point is usually at moderate, steady utilization. The steadier the load, the more containers win.

## Database connections: the classic Lambda trap

Say 1,000 concurrent Lambda environments each open a Hikari pool of 10. That's 10,000 connections against a Postgres that handles a few hundred. Solutions:
- **RDS Proxy** (pooling and multiplexing, and smoother failovers too).
- A pool size of **1** per environment, so one connection per concurrent invocation.
- **Reserved concurrency** on the function to cap parallelism (this also protects downstream APIs).
- Prefer DynamoDB or the RDS Data API in architectures that lean heavily on Lambda.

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

A team ran a Spring Boot REST API on Lambda through an adapter. Three things went wrong. At steady business-hours traffic, it cost about 4x a similar Fargate service. Cold starts of several seconds after every deployment and scale-out dominated p99 latency. And a promotion burst opened thousands of Postgres connections, which took the database down. They moved the synchronous API to ECS Fargate (3 tasks minimum, with autoscaling). They kept Lambda for S3 image processing, nightly exports, and webhook delivery driven by SQS. They added RDS Proxy plus reserved concurrency to the remaining functions that touched the database. Cost dropped by more than half, and the cold-start latency spikes went away.

## Common follow-ups

- **"Do virtual threads change this?"** They make containers even more efficient for I/O-bound APIs (many concurrent requests per JVM). Inside Lambda, they help you fan out work within one invocation. But they don't change the model of one request per environment.
- **"Lambda for Kafka consumers?"** Yes, through MSK or self-managed Kafka event source mappings. That's fine for moderate throughput. But consumer groups on containers give you more control.
- **"What about long jobs?"** Use Step Functions to orchestrate many Lambdas, or ECS tasks / AWS Batch for long-running work.
- **"Vendor lock-in?"** Keep business logic in plain Java modules. Handlers are just thin adapters.

## Pitfalls

- Running a heavy Spring Boot monolith on Lambda and fighting cold starts forever.
- Creating SDK clients or DB connections inside the handler method, not once per environment.
- Unbounded concurrency that hammers a relational database or a rate-limited third party.
- SnapStart with unique state captured in the snapshot (the same random seed, stale credentials).
- Forgetting partial batch responses, so one bad SQS message makes the whole batch retry.
- Comparing costs at average load only, and ignoring idle time or peaks.
