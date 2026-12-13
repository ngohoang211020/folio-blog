---
title: How do you scale a microservice system? Discuss the trade-offs.
topic: microservices
kind: concept
difficulty: medium
tags: [scaling, stateless, partitioning, trade-offs, caching, sharding, autoscaling, capacity-planning]
order: 150
spokenAnswer: >-
  First I find the actual bottleneck with metrics and a load test, because scaling the wrong tier just moves the
  problem somewhere else. For the application tier, I keep services stateless, with sessions and state in Redis or the
  database, so I can scale horizontally behind a load balancer and autoscale on CPU, request rate or queue depth. The
  data tier is usually the real limit, so I work through the cheaper levers first. Fix slow queries and indexes, then
  connection pooling, caching of hot reads, read replicas, and only then partitioning or sharding by a key like tenant
  or customer id. Asynchronous processing through Kafka or a queue smooths spikes and lets workers scale on lag. Every
  lever has a cost. Caches and replicas bring staleness, sharding makes cross shard queries, joins and transactions
  hard and rebalancing painful, async adds eventual consistency and operational overhead, and more pods means more
  database connections, so I do the multiplication of replicas times pool size before scaling out. I also take vertical
  scaling seriously, because a bigger database instance is often far cheaper than a sharding project. And I always
  measure before and after, with numbers like requests per second per pod and p99 latency.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Scaling is **bottleneck management**. Measure, find the constraint, apply the cheapest lever that relieves it, re-measure. Stateless compute scales almost for free; **state** (databases, caches, ordering guarantees) is where the hard trade-offs live. A senior answer quotes numbers, mentions the downstream cost of each lever (connections, staleness, consistency, ops), and knows when to stop and buy a bigger box.

## Step 0: find the bottleneck

Use Little's law and the USE method:

- **Little's law**: concurrency = throughput × latency. At 2,000 RPS and 100 ms average latency, ~200 requests are in flight. If each needs a DB connection for 20 ms, you need ~40 connections busy on average, more at peaks.
- **USE** per resource: Utilization, Saturation (queueing), Errors. The saturated resource with a growing queue is the bottleneck: Hikari `pending` connections, Kafka lag, CPU run queue, thread pool queue.
- Load-test with realistic data volumes (k6, Gatling) and watch p99, not average.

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
- **Y-axis**: split by function (microservices), so each part scales independently.
- **Z-axis**: split by data (shards, tenants, regions), each instance handles a subset.

Most systems go X first, Y when teams and load profiles diverge, Z only for the hottest data.

## Levers and trade-offs

| Lever | Gain | Trade-off / hidden cost |
|---|---|---|
| Horizontal scale (stateless pods) | Near-linear throughput for CPU-bound work | Externalized state, more DB connections, LB and warm-up |
| Vertical scale | Zero code change, often 2 to 4x headroom | Ceiling, cost curve, failover time of a big instance |
| Query and index tuning | Often 10 to 100x on the hot path | Engineering time, needs good observability |
| Connection pooling / PgBouncer | Many app connections over few DB backends | Transaction pooling breaks session features |
| Caching (local, Redis, CDN) | Large read offload, lower latency | Staleness, invalidation, stampedes, memory |
| Read replicas | Read scaling | Replication lag, read-your-writes issues |
| Async (Kafka, SQS) | Absorbs spikes, decouples, retries | Eventual consistency, ops, debugging harder |
| CQRS read models | Queries shaped for reads | Duplicate data, projection lag, rebuild tooling |
| Partitioning / sharding | Write scaling, smaller indexes | Cross-shard queries and transactions, rebalancing, hot keys |
| Multi-region | Latency for global users, DR | Data residency, conflict handling, cost |
| Rate limiting / load shedding | Protects under overload | Rejected requests, needs priorities |

## The connection math that bites

```text
DB max_connections (PostgreSQL, e.g.)       = 500
Hikari maximumPoolSize per pod              = 20
Pods per service × services sharing the DB  = 12 × 3 = 36
Potential connections                        = 36 × 20 = 720  > 500
```

Autoscaling from 6 to 12 pods during a spike doubles connection demand exactly when the DB is busiest. Options: smaller pools (a pool of ~10 is often enough; more connections than CPU cores mostly adds contention), PgBouncer in transaction mode, or limit HPA `maxReplicas` to what the DB can serve.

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

For queue workers, KEDA scaling on Kafka lag is common; remember a consumer group cannot usefully exceed the partition count.

JVM specifics: JIT warm-up makes fresh pods slower for the first seconds to minutes, so use readiness probes, gradual traffic shifting, and consider CDS / AppCDS or CRaC to cut startup time. Virtual threads (Java 21) help I/O-bound services handle more concurrency per pod, but they push the bottleneck to the DB faster; pair them with a bounded pool or semaphore.

## Caching done carefully

- Cache **read-mostly** data with clear TTLs; never cache decisions that need strong consistency (balances, stock for checkout).
- Prevent **stampedes**: request coalescing (Caffeine `AsyncLoadingCache` or a single-flight lock), early probabilistic refresh, jittered TTLs.
- Two-level cache (Caffeine local + Redis) reduces network hops but needs invalidation via pub/sub or short local TTLs.
- Watch **hot keys** in Redis Cluster: one celebrity key can saturate a single shard.

## Sharding: what it really costs

Choose a shard key that matches the dominant access pattern and spreads load: `tenant_id` for B2B SaaS, `customer_id` for retail. Then accept:

- Queries without the shard key become scatter-gather.
- Transactions spanning shards need sagas.
- Uneven tenants create hot shards; you need the ability to move a tenant (directory-based routing beats pure hash for this).
- Resharding is an operational project. Consider PostgreSQL native partitioning first (one database, many partitions), then Citus or a distributed SQL database, before hand-rolled application sharding.

## Production story

A B2B SaaS team's API p99 went from 250 ms to 3 s every Monday morning. The first instinct was to double the pods. Metrics showed CPU at 35% but `hikaricp_connections_pending` spiking and PostgreSQL at 95% CPU from one report query doing a sequential scan over 400 million rows. Doubling pods would have doubled connection pressure. Instead: a composite index and query rewrite (report query from 9 s to 120 ms), moving report generation to an async worker reading from a replica, a cache on the tenant settings endpoint (60% of all reads), and capping HPA at 14 replicas. Monday p99 settled at 300 ms on the same database instance, and the sharding project pencilled in for next quarter was postponed indefinitely.

## Common follow-ups

- **"How many pods do you need?"** Load-test one pod to its p99 limit (e.g. 180 RPS), divide peak RPS by that with 30 to 50% headroom, check the DB connection budget.
- **"Scale up or out?"** Out for stateless compute and availability; up for databases until the cost curve or failover time hurts.
- **"How do you handle a flash sale?"** Pre-scale, queue-based admission (waiting room), cache catalog aggressively, protect inventory with conditional updates, shed non-critical features.
- **"How do you scale writes?"** Batch, append-only designs, async processing, partitioning by key; sharding last.
- **"What about cost?"** Right-size requests and limits, autoscale down at night, spot instances for workers; every lever has a cloud bill line.

## Pitfalls

- Scaling app pods when the database is the bottleneck.
- Autoscaling on CPU for I/O-bound services that never get CPU-hot.
- Ignoring the replicas × pool size multiplication.
- Sticky sessions or in-memory state that make scale-in lose user data.
- Caching without stampede protection or invalidation strategy.
- Sharding early, by a key that does not match the access pattern.
- Not re-measuring after a change, so you never learn which lever actually helped.
