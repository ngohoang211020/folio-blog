---
title: How do you scale a relational database — replication, partitioning, sharding?
topic: database
kind: concept
difficulty: hard
tags: [scaling, sharding, replication]
order: 30
spokenAnswer: >-
  I go step by step. First, fix queries and indexes and add caching, which solves most problems. Then read replicas to
  scale reads, accepting replication lag, so reads that must see your own writes go to the primary. Then vertical scaling
  and table partitioning, for example by month for time-series data, which makes queries and archiving cheaper. Sharding
  is the last resort because it's expensive: I choose a shard key that matches the main access pattern and spreads load,
  like tenant id or user id, use consistent hashing or a directory to map keys to shards, and accept that cross-shard
  joins and transactions become hard. Alternatives are distributed SQL like CockroachDB or Vitess, which handle the
  sharding for you.
createdAt: 2026-12-13T00:00:00.000Z
---

## Ladder (do in order)
1. Query/index tuning, connection pooling (HikariCP / PgBouncer).
2. Cache (Redis) for hot reads.
3. **Read replicas** (async) — handle lag: read-your-writes via primary or LSN tracking.
4. **Partitioning** (same server): range by date, list by region → partition pruning, cheap `DROP PARTITION`.
5. Vertical split: move bounded contexts to separate DBs.
6. **Sharding** (horizontal, many servers).

## Shard key choice

| Strategy | Pros | Cons |
|---|---|---|
| Hash(user_id) | even distribution | range queries scatter |
| Range (date/id) | range scans | hotspots on latest range |
| Directory/lookup | flexible rebalancing | extra hop, SPOF |
| Tenant-based | isolation, data locality | big tenants → hotspots |

## Consequences
- Cross-shard queries → scatter-gather or a separate read model (CQRS / search index).
- Cross-shard transactions → saga instead of 2PC.
- Globally unique IDs: Snowflake/ULID instead of auto-increment.
- Resharding: consistent hashing / virtual shards to limit data movement.
