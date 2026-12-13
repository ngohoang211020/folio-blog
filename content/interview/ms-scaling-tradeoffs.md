---
title: How do you scale a microservice system? Discuss the trade-offs.
topic: microservices
kind: concept
difficulty: medium
tags: [scaling, stateless, partitioning, trade-offs]
order: 150
spokenAnswer: >-
  First I find the actual bottleneck with metrics, because scaling the wrong tier just moves the problem. Stateless
  services scale horizontally behind a load balancer with autoscaling, so I keep session and state out of the instances,
  in Redis or the database. Then the data tier, which is usually the real limit: caching, read replicas, connection
  pooling, and eventually partitioning or sharding by a key. Asynchronous processing with queues smooths spikes and lets
  workers scale on queue depth. Each step has trade-offs: caches and replicas bring staleness, sharding makes cross-shard
  queries and transactions hard, async adds eventual consistency and operational complexity, and more instances mean more
  connections hitting the database. I also consider cost and vertical scaling, which is underrated: a bigger database
  instance is often cheaper than a sharding project.
createdAt: 2026-12-13T00:00:00.000Z
---

## Scaling levers & trade-offs

| Lever | Gain | Trade-off |
|---|---|---|
| Horizontal scale of stateless services | linear-ish throughput | needs externalized state; more DB connections |
| Vertical scale | zero code change | ceiling, cost, single point |
| Caching (CDN, Redis, local) | huge read offload | staleness, invalidation |
| Read replicas | read scaling | replication lag |
| Queues / async workers | absorb spikes, decouple | eventual consistency, ops |
| Partitioning / sharding | write scaling | cross-shard queries, rebalancing |
| CQRS read models | fast queries | duplication, lag |
| Bulkheads / rate limits | protect under overload | rejected requests |

## Scale cube
- **X-axis**: clone instances.
- **Y-axis**: split by function (services).
- **Z-axis**: split by data (shards, tenants, regions).

**Senior signal:** quote numbers (RPS per pod, p99 budget, DB connections × replicas) and load-test before and after.
