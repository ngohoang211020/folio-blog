---
title: Design a highly available Spring Boot service on AWS.
topic: aws
kind: concept
difficulty: medium
tags: [aws, high-availability, architecture, multi-az, disaster-recovery, ecs, aurora]
order: 10
spokenAnswer: >-
  I start by agreeing on targets. That means the availability SLO, say ninety nine point nine five percent. For
  disaster recovery, it means the RTO and RPO. Those decide how much redundancy we pay for. Inside one region, I design
  for losing a whole availability zone. Traffic goes through Route 53. Then CloudFront with WAF, if anything is
  cacheable. Then an Application Load Balancer that spans three zones. The Spring Boot service runs as stateless
  containers on ECS Fargate or EKS, in private subnets, spread evenly across zones. I keep enough headroom that losing a
  third of capacity is fine. Autoscaling runs on CPU or requests per target. Health checks use the Actuator readiness
  probe. Graceful shutdown drains in flight requests during deploys. Data goes to Aurora with Multi AZ, which fails over
  in well under a minute, plus read replicas. I add ElastiCache Redis with replicas in other zones. Async work goes
  through SQS, so spikes and downstream outages don't drop requests. Secrets come from Secrets Manager, and each task
  gets its own IAM role. Every call to a dependency has timeouts, retries with backoff, and circuit breakers, because
  most outages are partial. For regional disasters, I pick backup and restore, pilot light, warm standby, or active
  active. That depends on the RTO, the RPO, and the budget. And I prove it with game days that actually kill a zone.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

High availability on AWS means **no single point of failure at any layer**. You design against a clear **failure domain** (instance, then AZ, then region) and clear targets (**SLO, RTO, RPO**). The standard blueprint has four parts. First, **multi-AZ everything** in one region (ALB, stateless containers, Aurora Multi-AZ, Redis replicas, SQS). Second, **static stability**: you pre-provision enough capacity to lose an AZ without scaling. Third, **resilient clients**: timeouts, retries with jitter, and circuit breakers. Fourth, a **DR strategy** that you choose by weighing cost against RTO/RPO.

## 1. Requirements and targets

| Target | Meaning | Example |
|---|---|---|
| SLO | how much downtime is allowed | 99.95% = ~22 minutes/month |
| RTO | max time to restore after a disaster | 1 hour |
| RPO | max window of data you can lose | 5 minutes |
| Failure domains | what you must survive with no manual action | one AZ, any single instance, a bad deploy |

For dependencies in series, availability multiplies. A service with four hard dependencies at 99.9% each can't go above ~99.6%. Having fewer hard dependencies, or degrading gracefully, beats adding more nines to each one.

## 2. Architecture

```mermaid
flowchart TB
  U[Users] --> R53["Route 53 (health-checked records)"]
  R53 --> CF["CloudFront + AWS WAF"]
  CF --> ALB["Application Load Balancer (3 AZs)"]
  subgraph VPC["VPC: private subnets in AZ a, b, c"]
    ALB --> T1["Fargate tasks AZ-a"]
    ALB --> T2["Fargate tasks AZ-b"]
    ALB --> T3["Fargate tasks AZ-c"]
    T1 --> AUR[("Aurora: writer + readers across AZs")]
    T2 --> AUR
    T3 --> AUR
    T1 --> EC[("ElastiCache Redis: primary + replicas")]
    T2 --> SQS[[SQS queue + DLQ]]
    SQS --> WK["Worker tasks (all AZs)"]
  end
  T1 -.-> SM["Secrets Manager / Parameter Store via VPC endpoints"]
  T1 -.-> OBS["CloudWatch / OpenTelemetry"]
```

| Layer | Building block | HA mechanism |
|---|---|---|
| DNS | Route 53 | 100% SLA, health checks, failover and latency routing |
| Edge | CloudFront + WAF | global PoPs, absorbs spikes and L7 attacks, Shield Standard |
| Load balancing | ALB | nodes in each enabled AZ, health checks, cross-zone balancing |
| Compute | ECS Fargate or EKS | tasks/pods spread across AZs and replaced automatically |
| Relational DB | Aurora (Postgres/MySQL) | storage copied 6 ways across 3 AZs, automatic writer failover to a replica |
| Cache | ElastiCache Redis/Valkey | Multi-AZ with automatic failover, cluster mode for sharding |
| Async | SQS / SNS / MSK | regional and multi-AZ by design (MSK: brokers across 3 AZs, RF 3) |
| Secrets/config | Secrets Manager, Parameter Store, AppConfig | regional managed services, rotation |
| Network egress | a NAT gateway **per AZ**, VPC endpoints | no dependency on a single NAT in another AZ |

## 3. Compute details

- **Static stability**: run N+1 at the AZ level. With 3 AZs, size things so that 2 AZs can carry the peak. Each AZ has capacity for at most ~50% of peak load, so 150% in total. Don't count on autoscaling *during* an AZ failure. The control plane may be degraded, and new capacity takes minutes.
- **Spread**: ECS spreads Fargate tasks across AZs. On EKS, use `topologySpreadConstraints` on `topology.kubernetes.io/zone`, plus PodDisruptionBudgets.
- **Autoscaling**: use target tracking on CPU (~50-60%) or on `ALBRequestCountPerTarget`. Scale out fast, and scale in slowly.
- **Deployments**: rolling or blue/green (CodeDeploy), with automatic rollback on alarms. Turn on the ECS deployment circuit breaker.

### Spring Boot specifics

```yaml
server:
  shutdown: graceful                      # stop accepting, finish in-flight requests
spring:
  lifecycle:
    timeout-per-shutdown-phase: 25s       # keep below ECS stopTimeout / k8s terminationGracePeriod
  datasource:
    hikari:
      maximum-pool-size: 20               # tasks x pool size must fit Aurora max_connections
      connection-timeout: 2000            # fail fast instead of queueing forever
management:
  endpoint:
    health:
      probes:
        enabled: true                     # /actuator/health/liveness and /readiness
      group:
        readiness:
          include: readinessState, db     # readiness may check critical deps
  # liveness must NOT include the DB: a DB blip would restart every task at once
```

Point the ALB target group health check at `/actuator/health/readiness`. Set the deregistration delay (for example, 30 s) longer than a typical request takes. Liveness checks only one thing: "is the JVM responsive?"

### Resilient calls

```java
@Bean
RestClient paymentClient(RestClient.Builder b) {
    var factory = new JdkClientHttpRequestFactory(HttpClient.newBuilder()
            .connectTimeout(Duration.ofMillis(500)).build());
    factory.setReadTimeout(Duration.ofSeconds(2));               // every remote call has a deadline
    return b.baseUrl("https://payments.internal").requestFactory(factory).build();
}

@CircuitBreaker(name = "payments", fallbackMethod = "queueForLater")
@Retry(name = "payments")                    // e.g. 3 attempts, exponential backoff with jitter, only on retryable errors
public PaymentResult authorize(PaymentRequest r) { return paymentClient.post()...; }

PaymentResult queueForLater(PaymentRequest r, Throwable t) {
    sqs.sendMessage(...);                    // degrade gracefully: accept and process async
    return PaymentResult.pending();
}
```

## 4. Data layer

- **Aurora**: the writer fails over to a reader replica, usually in about 30 seconds or less. Use the **cluster endpoint** for writes and the **reader endpoint** for reads. Keep the JVM DNS TTL low (for example, `networkaddress.cache.ttl=5`), so clients follow the failover. The AWS Advanced JDBC Wrapper can make failover faster and more transparent. **RDS Proxy** pools connections and smooths failovers, especially when you have many tasks or Lambdas.
- **Backups**: use automated backups + PITR (an RPO of minutes inside the retention window). Copy snapshots to another region or account to protect against ransomware and region loss.
- **Cache**: treat Redis as disposable. The service must survive a cold cache (see stampede protection).
- **DynamoDB** for key-value scale: it is multi-AZ by default. Use **global tables** for multi-region active-active.

## 5. Disaster recovery strategies

| Strategy | RTO | RPO | Cost | How |
|---|---|---|---|---|
| Backup & restore | hours | hours (or minutes with PITR copies) | $ | snapshot copies in another region, IaC to rebuild |
| Pilot light | tens of minutes | minutes | $$ | data replicated (Aurora Global Database), compute off or minimal |
| Warm standby | minutes | seconds-minutes | $$$ | a scaled-down full stack running in a second region |
| Multi-site active/active | near zero | near zero | $$$$ | both regions serve traffic; DynamoDB global tables or a design that handles conflicts |

Aurora Global Database copies data to secondary regions, usually with about a second of lag. It supports managed switchover and failover. Route 53 health checks or Application Recovery Controller move the traffic. **Infrastructure as code** (CDK/Terraform) is what lets you actually carry out any of these.

## 6. Security without hurting availability

Put tasks and databases in private subnets. Let security groups reference each other (not CIDRs). Use IAM task roles, with no static keys. Use Secrets Manager with rotation. (Apps must re-read rotated credentials, or rotation causes outages.) Add KMS encryption. At the edge, use WAF managed rules and rate-based rules.

## 7. Observability

Track RED metrics per endpoint (rate, errors, duration) and set SLO burn-rate alarms. Watch ALB 5xx and target health, Aurora replica lag and connections, and SQS `ApproximateAgeOfOldestMessage`. Add distributed tracing with OpenTelemetry (an ADOT collector sending to X-Ray or another backend). Run synthetic canaries (CloudWatch Synthetics) from outside the VPC.

## Production story

During an AZ impairment, a service that was "deployed in three AZs" still went down. There were two reasons. First, the only NAT gateway lived in the impaired AZ. So tasks in the other two AZs lost access to an external payment API. Second, the liveness probe included the database health indicator. During the Aurora failover, every task was killed and restarted at the same time. The fixes: a NAT gateway per AZ with route tables per AZ, VPC endpoints for AWS services, liveness without dependencies, and readiness with them. We also added a game day every quarter. It used AWS Fault Injection Service to stop tasks and fail over the database. The next real AZ event was a non-event.

## Common follow-ups

- **"ECS or EKS?"** ECS Fargate for simplicity and less ops work. EKS if you need the Kubernetes ecosystem or portability, but then you pay for cluster operations.
- **"Is multi-region worth it?"** Only if the business RTO/RPO demands it. It adds data consistency problems and roughly doubles the cost.
- **"How do you handle sessions?"** Stateless JWTs, or sessions in Redis/DynamoDB. Never rely on sticky sessions alone.
- **"What about costs?"** The usual surprises are NAT gateway data processing, data transfer across AZs, and idle DR capacity. VPC endpoints and right-sizing help.

## Pitfalls

- A single NAT gateway, or any single-AZ resource, on the critical path.
- Liveness probes that check dependencies and cause restart storms.
- Connection pools sized so that `tasks × pool` goes over the database `max_connections` during scale-out.
- Long JVM DNS caching that ignores Aurora failover.
- Never testing failover. Untested DR is a hope, not a plan.
- Retrying without backoff and jitter, which turns a blip into a retry storm.
