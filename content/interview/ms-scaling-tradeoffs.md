---
title: How do you scale a microservice system? Discuss the trade-offs.
topic: microservices
kind: concept
difficulty: medium
tags: [scaling, stateless, partitioning, trade-offs, caching, sharding, autoscaling, capacity-planning]
order: 150
spokenAnswer: >-
  First, I find the real bottleneck with metrics and a load test. If I scale the wrong tier, the problem just moves
  somewhere else. For the application tier, I keep services stateless. Sessions and state live in Redis or the
  database. Then I can scale horizontally behind a load balancer, and autoscale on CPU, request rate or queue depth.
  The data tier is usually the real limit. So I work through the cheaper levers first. I fix slow queries and indexes.
  Then I look at connection pooling, caching of hot reads, and read replicas. Only then do I partition or shard, by a
  key like tenant or customer id. Async processing through Kafka or a queue smooths out spikes, and workers can scale on
  lag. Every lever has a cost. Caches and replicas bring stale data. Sharding makes cross shard queries, joins and
  transactions hard, and rebalancing is painful. Async adds eventual consistency and more operations work. And more pods
  means more database connections. So before I scale out, I multiply replicas by pool size. I also take vertical
  scaling seriously, because a bigger database instance is often far cheaper than a sharding project. And I always
  measure before and after, with numbers like requests per second per pod and p99 latency.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Scaling is **bottleneck management**. You measure, find the constraint, use the cheapest lever that relieves it, and measure again. Stateless compute scales almost for free. **State** (databases, caches, ordering guarantees) is where the hard trade-offs live. A senior answer quotes numbers. It names the downstream cost of each lever (connections, staleness, consistency, ops). And it knows when to stop and just buy a bigger box.

## Step 0: find the bottleneck

Use Little's law and the USE method:

- **Little's law**: concurrency = throughput × latency. At 2,000 RPS and 100 ms average latency, about 200 requests are in flight. If each one needs a DB connection for 20 ms, you need about 40 busy connections on average, and more at peaks.
- **USE** per resource: Utilization, Saturation (queueing), Errors. The bottleneck is the saturated resource with a growing queue. Examples: Hikari `pending` connections, Kafka lag, the CPU run queue, a thread pool queue.
- Load-test with realistic data volumes (k6, Gatling). Watch p99, not the average.

```mermaid
flowchart TD
    M["Measure: RED + USE, load test"] --> Q{"Where is the queue?"}
    Q -->|"CPU on app pods"| H["Scale out stateless pods, profile hot code"]
    Q -->|"DB connections / slow queries"| D["Indexes, query fixes, pool sizing"]
    D --> RR{"Read heavy?"}
    RR -->|yes| C["Cache + read replicas"]
    RR -->|no, write heavy| V["Vertical scale, batch writes, async"]
    V --> SH["Partition / shard as last resort"]
    Q -->|"Spiky traffic"| AQ["Queue + workers, autoscale on lag"]
```

## The scale cube

- **X-axis**: clone identical instances behind a load balancer.
- **Y-axis**: split by function (microservices), so each part scales on its own.
- **Z-axis**: split by data (shards, tenants, regions). Each instance handles a subset.

Most systems go X first. They add Y when teams and load profiles drift apart. They use Z only for the hottest data.

## Levers and trade-offs

| Lever | Gain | Trade-off / hidden cost |
|---|---|---|
| Horizontal scale (stateless pods) | Close to linear throughput for CPU-bound work | State must live outside, more DB connections, LB and warm-up |
| Vertical scale | No code change, often 2 to 4x headroom | A ceiling, the cost curve, failover time of a big instance |
| Query and index tuning | Often 10 to 100x on the hot path | Engineering time, needs good observability |
| Connection pooling / PgBouncer | Many app connections over few DB backends | Transaction pooling breaks session features |
| Caching (local, Redis, CDN) | Takes a lot of reads off the DB, lower latency | Staleness, invalidation, stampedes, memory |
| Read replicas | Read scaling | Replication lag, read-your-writes issues |
| Async (Kafka, SQS) | Absorbs spikes, decouples, retries | Eventual consistency, ops, harder debugging |
| CQRS read models | Queries shaped for reads | Duplicate data, projection lag, rebuild tooling |
| Partitioning / sharding | Write scaling, smaller indexes | Cross-shard queries and transactions, rebalancing, hot keys |
| Multi-region | Low latency for global users, DR | Data residency, conflict handling, cost |
| Rate limiting / load shedding | Protects you under overload | Rejected requests, needs priorities |

## The connection math that bites

```text
DB max_connections (PostgreSQL, e.g.)       = 500
Hikari maximumPoolSize per pod              = 20
Pods per service × services sharing the DB  = 12 × 3 = 36
Potential connections                        = 36 × 20 = 720  > 500
```

Say you autoscale from 6 to 12 pods during a spike. That doubles connection demand exactly when the DB is busiest. Your options: use smaller pools (a pool of about 10 is often enough, since more connections than CPU cores mostly adds contention), use PgBouncer in transaction mode, or limit HPA `maxReplicas` to what the DB can serve.

## Stateless services and autoscaling

```java
// Keep pods disposable: no in-memory sessions, no local files as source of truth.
@Configuration
@EnableRedisHttpSession(maxInactiveIntervalInSeconds = 1800)
class SessionConfig {}
```

```yaml
# HPA on a custom metric (requests per pod) rather than CPU alone
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
spec:
  minReplicas: 4
  maxReplicas: 16            # bounded by DB connection budget
  metrics:
    - type: Pods
      pods:
        metric: { name: http_requests_per_second }
        target: { type: AverageValue, averageValue: "150" }
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 300   # avoid flapping
```

For queue workers, scaling with KEDA on Kafka lag is common. Remember that a consumer group gets no benefit from more consumers than partitions.

Some JVM details matter here. JIT warm-up makes new pods slower for the first seconds to minutes. So use readiness probes and shift traffic gradually. Consider CDS / AppCDS or CRaC to cut startup time. Virtual threads (Java 21) help I/O-bound services handle more concurrency per pod. But they push the bottleneck to the DB faster, so pair them with a bounded pool or a semaphore.

## Caching done carefully

- Cache **read-mostly** data with clear TTLs. Never cache decisions that need strong consistency, like balances or stock for checkout.
- Prevent **stampedes**. Use request coalescing (Caffeine `AsyncLoadingCache` or a single-flight lock), early probabilistic refresh, and TTLs with jitter.
- A two-level cache (Caffeine locally + Redis) saves network hops. But it needs invalidation through pub/sub, or short local TTLs.
- Watch for **hot keys** in Redis Cluster. One celebrity key can saturate a single shard.

## Sharding: what it really costs

Pick a shard key that matches your main access pattern and spreads the load. That is `tenant_id` for B2B SaaS, or `customer_id` for retail. Then accept these costs:

- Queries without the shard key turn into scatter-gather.
- Transactions that span shards need sagas.
- Uneven tenants create hot shards. You need a way to move a tenant (directory-based routing beats pure hashing for this).
- Resharding is an operations project. First consider PostgreSQL native partitioning (one database, many partitions). Then consider Citus or a distributed SQL database. Only after that, hand-written application sharding.

## Production story

A B2B SaaS team's API p99 went from 250 ms to 3 s every Monday morning. The first instinct was to double the pods. But the metrics showed CPU at 35%. What spiked was `hikaricp_connections_pending`. PostgreSQL sat at 95% CPU because one report query did a sequential scan over 400 million rows. Doubling the pods would have doubled the connection pressure. So the team did four things instead. They added a composite index and rewrote the query (the report went from 9 s to 120 ms). They moved report generation to an async worker that read from a replica. They cached the tenant settings endpoint (60% of all reads). And they capped HPA at 14 replicas. Monday p99 settled at 300 ms on the same database instance. The sharding project planned for next quarter was put off with no new date.

## Common follow-ups

- **"How many pods do you need?"** Load-test one pod up to its p99 limit (for example, 180 RPS). Divide peak RPS by that number, add 30 to 50% headroom, and check the DB connection budget.
- **"Scale up or out?"** Out for stateless compute and availability. Up for databases, until the cost curve or the failover time hurts.
- **"How do you handle a flash sale?"** Scale up ahead of time. Use queue-based admission (a waiting room). Cache the catalog aggressively. Protect inventory with conditional updates. Turn off features that are not critical.
- **"How do you scale writes?"** Batch them, use append-only designs, process async, and partition by key. Shard last.
- **"What about cost?"** Right-size requests and limits, scale down at night, and use spot instances for workers. Every lever has a line on the cloud bill.

## Pitfalls

- Scaling app pods when the database is the bottleneck.
- Autoscaling on CPU for I/O-bound services that never get hot on CPU.
- Ignoring the replicas × pool size multiplication.
- Sticky sessions or in-memory state, so scaling in loses user data.
- Caching with no stampede protection or invalidation plan.
- Sharding early, with a key that does not match the access pattern.
- Not measuring again after a change, so you never learn which lever actually helped.
