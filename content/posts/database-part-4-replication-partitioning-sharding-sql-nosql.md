---
title: "Database Engineering Fundamentals (Part 4): Replication, Sharding & SQL vs NoSQL"
excerpt: "Scaling storage safely: Leader-Follower WAL replication, Postgres declarative partitioning, consistent-hashing sharding, and SQL vs NoSQL choice."
category: "database"
tags:
  - replication
  - sharding
  - partitioning
  - nosql
  - postgresql
status: "published"
series: "Database Engineering Fundamentals"
part: 4
createdAt: "2026-12-03T07:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Use up every other option **before** you shard: indexing, connection pooling (PgBouncer), caching, and read replicas. Know the difference between two terms. Partitioning splits a huge table inside one node. Sharding splits data horizontally across separate machines.

## Scaling Ladder: Don't Shard Too Early

1. **Read Replicas (Leader-Follower Replication)**: The leader streams WAL changes to the replicas. This takes read-heavy work, like analytics and feeds, off the leader. Watch out for **replication lag**. When a user must see their own recent writes, send that read back to the leader!
2. **Table Partitioning (Single Instance)**: Split a 500M-row table by month in a declarative way (`PARTITION BY RANGE (created_at)`). Queries skip partitions they don't need (this is called pruning). And removing an old month becomes an instant metadata drop, not a slow `DELETE`.
3. **Horizontal Sharding (Multi-Node)**: Spread rows across separate shards using a shard key with many distinct values (`tenant_id`, `user_id`). This keeps each transactional query on a single shard. So you avoid cross-shard JOINs and 2PC (two-phase commit).

```mermaid
flowchart LR
    Step1["1. Query Tuning + Indexes"] --> Step2["2. PgBouncer Pool + Redis Cache"]
    Step2 --> Step3["3. Read Replicas + Table Partitioning"]
    Step3 -->|"Only if single primary write ceiling hit"| Step4["4. Horizontal Sharding by Tenant/User Key"]
```

## Choosing SQL vs NoSQL Objectively

Pick the store based on your workload, not on trends.

| Workload Profile | Recommended Store | Why |
| :--- | :--- | :--- |
| Financial ledgers, orders, relational rules that must hold | **PostgreSQL / MySQL** | Full ACID, constraints, rich joins, and `JSONB` for hybrid data |
| Caching under 1 ms, rate limits, leaderboards | **Redis** | Atomic in-memory structures, sorted sets, Lua |
| High-write IoT or time-series logs across regions | **Cassandra / ScyllaDB** | High write throughput from a masterless LSM design, plus tunable quorum |
| Flexible catalog documents, high read scale | **MongoDB / DynamoDB** | Predictable scaling through key-value or document partitions |

## Recommended Sources

- [PostgreSQL Docs — Table Partitioning & Replication](https://www.postgresql.org/docs/current/ddl-partitioning.html)
- [System Design Primer — Sharding & Database Scaling](https://github.com/donnemartin/system-design-primer)
