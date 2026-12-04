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
> **TL;DR:** Exhaust indexing, connection pooling (PgBouncer), caching, and read replicas **before** sharding. Partitioning splits huge tables inside one node; sharding splits data horizontally across independent machines.

## Scaling Ladder: Don't Shard Too Early

1. **Read Replicas (Leader-Follower Replication)**: Leader streams WAL changes to replicas. Offloads read-heavy analytics/feeds; watch **replication lag** (route read-your-own-writes back to Leader!).
2. **Table Partitioning (Single Instance)**: Declaratively split a 500M-row table by month (`PARTITION BY RANGE (created_at)`). Queries prune irrelevant partitions and dropping old months is an instant metadata drop instead of slow `DELETE`.
3. **Horizontal Sharding (Multi-Node)**: Distribute rows across independent shards by a high-cardinality shard key (`tenant_id`, `user_id`) so transactional queries stay single-shard (avoiding cross-shard JOINs and 2PC).

```mermaid
flowchart LR
    Step1["1. Query Tuning + Indexes"] --> Step2["2. PgBouncer Pool + Redis Cache"]
    Step2 --> Step3["3. Read Replicas + Table Partitioning"]
    Step3 -->|"Only if single primary write ceiling hit"| Step4["4. Horizontal Sharding by Tenant/User Key"]
```

## Choosing SQL vs NoSQL Objectively

| Workload Profile | Recommended Store | Why |
| :--- | :--- | :--- |
| Financial ledgers, orders, relational invariants | **PostgreSQL / MySQL** | Full ACID, constraints, rich joins, `JSONB` hybrid |
| Sub-millisecond caching, rate limits, leaderboards | **Redis** | In-memory atomic structures, sorted sets, Lua |
| High-write IoT / time-series logs across regions | **Cassandra / ScyllaDB** | Masterless LSM write throughput, tunable quorum |
| Flexible catalog documents / high read scale | **MongoDB / DynamoDB** | Predictable key-value/document partition scaling |

## Recommended Sources

- [PostgreSQL Docs — Table Partitioning & Replication](https://www.postgresql.org/docs/current/ddl-partitioning.html)
- [System Design Primer — Sharding & Database Scaling](https://github.com/donnemartin/system-design-primer)
