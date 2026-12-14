---
title: "Database Sharding, Consistent Hashing & Replication Lag"
part: "Part II: Data & Scale"
order: 3
excerpt: "How to scale past a single primary node with read replicas, consistent hashing rings, and cross-shard trade-offs."
status: "published"
createdAt: "2026-11-14T09:10:00.000Z"
updatedAt: "2026-11-14T09:10:00.000Z"
---

Don't shard a relational database too early. First, try everything else: vertical scaling, query tuning, connection pooling, caching, and read replicas. But at some point, the write throughput or the data size grows too big for one primary node. Then you need horizontal partitioning, also called **sharding**.

## Primary-Replica Replication & Read-Your-Writes

```mermaid
flowchart LR
    App[Application] -->|Writes + Critical Reads| Primary[(Primary DB)]
    Primary -->|Async WAL Stream| R1[(Read Replica 1)]
    Primary -->|Async WAL Stream| R2[(Read Replica 2)]
    App -->|Analytical / Feed Reads| R1
    App -->|Analytical / Feed Reads| R2
```

WAL streaming is asynchronous. A user updates their profile and refreshes the page right away. The read may go to a replica that is behind, and the user sees old data. There are two fixes. You can send reads for the user's own recent writes (for ~5 seconds) back to the primary. Or you can attach an LSN/watermark token to the request.

## Consistent Hashing for Shard Placement

Simple `hash(key) % N` sharding has a big problem. When $N$ changes, almost 100% of keys must move. **Consistent hashing** fixes this. It places both shards (through virtual nodes $v$) and keys onto a ring $[0, 2^{32}-1]$. When you add a new shard, only $\approx \frac{1}{N}$ of the keys move.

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
> Cross-shard JOINs and distributed two-phase commits (`2PC`) are very bad for tail latency. So choose your shard key (`tenant_id`, `user_id`, or `workspace_id`) with care. The goal is that 99% of transactional queries stay inside a single shard.
