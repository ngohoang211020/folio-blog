---
title: Design a highly available Spring Boot service on AWS.
topic: aws
kind: concept
difficulty: medium
tags: [aws, high-availability, architecture, multi-az, disaster-recovery, ecs, aurora]
order: 10
spokenAnswer: >-
  I start by agreeing on targets: the availability SLO, say ninety-nine point nine five percent, and for disaster
  recovery the RTO and RPO, because those decide how much redundancy we pay for. Within one region I design for losing a
  whole availability zone. Traffic goes through Route 53, CloudFront with WAF if there's anything cacheable, then an
  Application Load Balancer spanning three AZs. The Spring Boot service runs as stateless containers on ECS Fargate or
  EKS in private subnets, spread evenly across zones, with enough headroom that losing a third of capacity is fine, and
  autoscaling on CPU or requests per target. Health checks use the Actuator readiness probe, and graceful shutdown
  drains in-flight requests on deploys. Data goes to Aurora with Multi-AZ, which fails over in well under a minute,
  plus read replicas, and ElastiCache Redis with replicas in other zones. Async work goes through SQS so spikes and
  downstream outages don't drop requests. Secrets come from Secrets Manager, and each task gets its own IAM role. Every
  dependency call has timeouts, retries with backoff and circuit breakers, since most outages are partial. For regional
  disasters I pick backup and restore, pilot light, warm standby or active-active depending on the RTO and RPO and
  budget. And I prove it with game days that actually kill an AZ.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

High availability on AWS means **no single point of failure at any layer**, designed against an explicit **failure domain** (instance → AZ → region) and explicit targets (**SLO, RTO, RPO**). The standard blueprint: **multi-AZ everything** in one region (ALB, stateless containers, Aurora Multi-AZ, Redis replicas, SQS), **static stability** (enough capacity pre-provisioned to lose an AZ without scaling), **resilient clients** (timeouts, retries with jitter, circuit breakers), and a **DR strategy** chosen by cost vs RTO/RPO.

## 1. Requirements and targets

| Target | Meaning | Example |
|---|---|---|
| SLO | allowed unavailability | 99.95% = ~22 minutes/month |
| RTO | max time to restore after a disaster | 1 hour |
| RPO | max data loss window | 5 minutes |
| Failure domains | what must be survived without manual action | one AZ, any single instance, a bad deploy |

Availability composes multiplicatively for serial dependencies: a service with four hard dependencies at 99.9% each can't exceed ~99.6%. Fewer hard dependencies, or graceful degradation, beats more nines on each.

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
| DNS | Route 53 | 100% SLA, health checks, failover/latency routing |
| Edge | CloudFront + WAF | global PoPs, absorbs spikes and L7 attacks, Shield Standard |
| Load balancing | ALB | nodes in each enabled AZ, health checks, cross-zone balancing |
| Compute | ECS Fargate or EKS | tasks/pods spread across AZs, replaced automatically |
| Relational DB | Aurora (Postgres/MySQL) | storage replicated 6 ways across 3 AZs, automatic writer failover to a replica |
| Cache | ElastiCache Redis/Valkey | Multi-AZ with automatic failover, cluster mode for sharding |
| Async | SQS / SNS / MSK | regional, multi-AZ by design (MSK: brokers across 3 AZs, RF 3) |
| Secrets/config | Secrets Manager, Parameter Store, AppConfig | regional managed services, rotation |
| Network egress | NAT gateway **per AZ**, VPC endpoints | no cross-AZ single NAT dependency |

## 3. Compute details

- **Static stability**: run N+1 at the AZ level. With 3 AZs, size so that 2 AZs can carry peak (each AZ at most ~50% of peak load capacity, i.e. 150% total). Don't rely on autoscaling *during* an AZ failure, because the control plane may be degraded and new capacity takes minutes.
- **Spread**: ECS spreads Fargate tasks across AZs; on EKS use `topologySpreadConstraints` on `topology.kubernetes.io/zone`, plus PodDisruptionBudgets.
- **Autoscaling**: target tracking on CPU (~50-60%) or `ALBRequestCountPerTarget`; scale out fast, scale in slowly.
- **Deployments**: rolling or blue/green (CodeDeploy) with automatic rollback on alarms; ECS deployment circuit breaker.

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

ALB target group health check → `/actuator/health/readiness`, with deregistration delay (e.g. 30 s) longer than typical request time. Liveness checks only "is the JVM responsive".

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

- **Aurora**: writer fails over to a reader replica, typically within about 30 seconds or less; use the **cluster endpoint** for writes and the **reader endpoint** for reads, and keep JVM DNS TTL low (e.g. `networkaddress.cache.ttl=5`) so clients follow the failover. The AWS Advanced JDBC Wrapper can make failover faster and more transparent. **RDS Proxy** pools connections and smooths failovers, especially with many tasks or Lambdas.
- **Backups**: automated backups + PITR (RPO of minutes within the retention window), snapshot copies to another region/account for ransomware and region loss.
- **Cache**: treat Redis as disposable; the service must survive a cold cache (see stampede protection).
- **DynamoDB** for key-value scale: multi-AZ by default; **global tables** for multi-region active-active.

## 5. Disaster recovery strategies

| Strategy | RTO | RPO | Cost | How |
|---|---|---|---|---|
| Backup & restore | hours | hours (or minutes with PITR copies) | $ | cross-region snapshot copies, IaC to rebuild |
| Pilot light | tens of minutes | minutes | $$ | data replicated (Aurora Global Database), compute off or minimal |
| Warm standby | minutes | seconds-minutes | $$$ | scaled-down full stack running in second region |
| Multi-site active/active | near zero | near zero | $$$$ | both regions serve traffic; DynamoDB global tables or conflict-aware design |

Aurora Global Database replicates to secondary regions with typical lag around a second, and supports managed switchover/failover. Route 53 health checks or Application Recovery Controller shift traffic. **Infrastructure as code** (CDK/Terraform) is what makes any of these executable.

## 6. Security without hurting availability

Private subnets for tasks and databases, security groups referencing each other (not CIDRs), IAM task roles (no static keys), Secrets Manager with rotation (apps must re-read rotated credentials, or rotation causes outages), KMS encryption, WAF managed rules and rate-based rules at the edge.

## 7. Observability

RED metrics per endpoint (rate, errors, duration), SLO burn-rate alarms, ALB 5xx and target health, Aurora replica lag and connections, SQS `ApproximateAgeOfOldestMessage`. Distributed tracing with OpenTelemetry (ADOT collector → X-Ray or another backend). Synthetic canaries (CloudWatch Synthetics) from outside the VPC.

## Production story

During an AZ impairment, a service "deployed in three AZs" still went down. The reasons: a single NAT gateway lived in the impaired AZ, so tasks in the other two AZs lost access to an external payment API; and the liveness probe included the database health indicator, so during the Aurora failover every task was killed and restarted simultaneously. Fixes: NAT gateway per AZ with per-AZ route tables, VPC endpoints for AWS services, liveness without dependencies, readiness with them, and a quarterly game day using AWS Fault Injection Service to stop tasks and fail over the database. The next real AZ event was a non-event.

## Common follow-ups

- **"ECS or EKS?"** ECS Fargate for simplicity and less ops; EKS if you need the Kubernetes ecosystem or portability, at the cost of cluster operations.
- **"Is multi-region worth it?"** Only if the business RTO/RPO demands it; it adds data consistency problems and roughly doubles cost.
- **"How do you handle sessions?"** Stateless JWTs or sessions in Redis/DynamoDB; never sticky sessions as the only mechanism.
- **"What about costs?"** NAT gateway data processing, cross-AZ data transfer, and idle DR capacity are the usual surprises; VPC endpoints and right-sizing help.

## Pitfalls

- Single NAT gateway or any single-AZ resource on the critical path.
- Liveness probes that check dependencies, causing restart storms.
- Connection pools sized so that `tasks × pool` exceeds database `max_connections` during scale-out.
- Long JVM DNS caching that ignores Aurora failover.
- Never testing failover; untested DR is a hope, not a plan.
- Retrying without backoff and jitter, turning a blip into a retry storm.
