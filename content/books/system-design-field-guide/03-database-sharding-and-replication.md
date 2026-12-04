---
title: "Database Sharding, Consistent Hashing & Replication Lag"
part: "Part II: Data & Scale"
order: 3
excerpt: "Scaling beyond a single primary node using read replicas, consistent hashing rings, and cross-shard trade-offs."
status: "published"
createdAt: "2026-11-14T09:10:00.000Z"
updatedAt: "2026-11-14T09:10:00.000Z"
---

Before sharding a relational database, exhaust vertical scaling, query tuning, connection pooling, caching, and read replicas. Once write throughput or dataset size exceeds a single primary node, horizontal partitioning (**sharding**) becomes necessary.

## Primary-Replica Replication & Read-Your-Writes

```mermaid
flowchart LR
    App[Application] -->|Writes + Critical Reads| Primary[(Primary DB)]
    Primary -->|Async WAL Stream| R1[(Read Replica 1)]
    Primary -->|Async WAL Stream| R2[(Read Replica 2)]
    App -->|Analytical / Feed Reads| R1
    App -->|Analytical / Feed Reads| R2
```

Because WAL streaming is asynchronous, a user who updates their profile and immediately refreshes may hit a lagging replica and see stale state. Route reads for the actor's own recent writes (for ~5 seconds) back to the primary or attach an LSN/watermark token.

## Consistent Hashing for Shard Placement

Naive `hash(key) % N` sharding forces nearly 100% of keys to move whenever $N$ changes. **Consistent hashing** places both shards (via virtual nodes $v$) and keys onto a ring $[0, 2^{32}-1]$, moving only $\approx \frac{1}{N}$ of keys when adding a new shard.

```sql
-- Example shard key design: co-locate tenant data on the same shard
CREATE TABLE orders (
    tenant_id   UUID NOT NULL,
    order_id    UUID NOT NULL,
    total_cents BIGINT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, order_id)
);
```

> [!CAUTION]
> Cross-shard JOINs and distributed two-phase commits (`2PC`) destroy tail latency. Design your shard key (`tenant_id`, `user_id`, or `workspace_id`) so 99% of transactional queries stay inside a single shard.
