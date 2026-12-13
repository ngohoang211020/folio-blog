---
title: How do you scale a relational database — replication, partitioning, sharding?
topic: database
kind: concept
difficulty: hard
tags: [scaling, sharding, replication, partitioning, read-replicas, consistent-hashing]
order: 30
spokenAnswer: >-
  I treat it as a ladder and climb only as far as the numbers force me. First I make sure the database is not just badly
  used, so I look at the top queries, indexes, N plus one patterns and connection pooling, which fixes most problems.
  Then I cache hot reads. Next come read replicas. Postgres streams the write ahead log to replicas, usually
  asynchronously, so replicas lag by milliseconds normally and by seconds under load. That means any read that must see
  the user's own write goes to the primary, or I track the commit position. Then partitioning inside one server, for
  example orders by month, which gives partition pruning and lets me drop old data instantly instead of running huge
  deletes. I might also split by bounded context so different services own different databases, and scale vertically,
  which is cheaper than people think. Sharding comes last because it changes the application. I pick a shard key that
  matches the dominant access pattern and spreads load, typically tenant or user id, route through a directory or
  consistent hashing with many virtual shards so rebalancing is possible, and accept that cross-shard joins and
  transactions become expensive, so I use sagas and a separate read model for global queries. If I can, I would rather
  use Vitess, Citus or a distributed SQL database than build sharding by hand.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Scale a relational database **incrementally**, cheapest and least invasive first: tune queries and indexes → pool connections → cache → **read replicas** (scale reads, accept lag) → **partitioning** (manage big tables on one node) → vertical scale and **functional split** → **sharding** (scale writes and storage across nodes, at a large complexity cost). The interview signal is knowing the trade-offs of each step, especially replication lag semantics and shard-key choice, and preferring managed solutions (Vitess, Citus, Aurora, distributed SQL) over homemade sharding.

## The ladder

```mermaid
flowchart TD
    A["1. Query and index tuning, pool sizing"] --> B["2. Cache hot reads (Redis, HTTP caching)"]
    B --> C["3. Read replicas for read scaling"]
    C --> D["4. Partition big tables on the same node"]
    D --> E["5. Bigger box, functional split per bounded context"]
    E --> F["6. Shard: horizontal split across nodes"]
    F --> G["Or adopt Vitess, Citus, CockroachDB, Spanner"]
```

A single modern PostgreSQL or MySQL node (64+ cores, NVMe, hundreds of GB RAM) handles tens of thousands of transactions per second and multiple terabytes. Many teams shard years before they need to.

## Step 1-2: tuning, pooling, caching

- `pg_stat_statements` top queries by total time; fix indexes and N+1 patterns first.
- **Connection pooling**: each Postgres connection is a process with its own memory; thousands of app pods × Hikari pools of 20 overwhelm it. Use PgBouncer (transaction mode) or RDS Proxy, and keep Hikari pools small.
- Cache with explicit TTLs and invalidation strategy; cache-aside for reads, never as the source of truth.

## Step 3: replication

| | Asynchronous | Synchronous / semi-sync |
|---|---|---|
| Commit latency | unaffected | + round trip to replica |
| Data loss on primary failure | last few ms to seconds of commits | none (for acknowledged commits) |
| Typical use | read replicas, cross-region DR | HA standby in the same region |

PostgreSQL ships WAL records over streaming replication; replicas replay them. `synchronous_commit` and `synchronous_standby_names` control durability guarantees. MySQL replicates the binlog (row-based), with optional semi-sync. Managed offerings (Aurora) share a storage layer so replica lag is usually tens of milliseconds.

**Replication lag consequences**

- **Read-your-writes**: user updates a profile, the next GET hits a replica and shows old data. Fixes: route the user to the primary for a short window after a write (session stickiness), or track the WAL position (LSN) of their write and only read from a replica that has replayed it.
- **Monotonic reads**: two requests hit different replicas and data appears to go backwards. Pin a session to one replica.
- **Long queries on replicas** can be cancelled due to conflicts with replay (Postgres `hot_standby_feedback`, `max_standby_streaming_delay` trade bloat for fewer cancellations).

```java
// Routing reads to replicas in Spring: readOnly transactions go to the replica
public class ReplicaRoutingDataSource extends AbstractRoutingDataSource {
    @Override
    protected Object determineCurrentLookupKey() {
        return TransactionSynchronizationManager.isCurrentTransactionReadOnly() ? "replica" : "primary";
    }
}

@Configuration
class DataSourceConfig {
    @Bean
    @Primary
    DataSource dataSource(DataSource primaryDs, DataSource replicaDs) {
        var routing = new ReplicaRoutingDataSource();
        routing.setTargetDataSources(Map.of("primary", primaryDs, "replica", replicaDs));
        routing.setDefaultTargetDataSource(primaryDs);
        routing.afterPropertiesSet();
        // Lazy proxy: the connection is fetched only after the tx read-only flag is set
        return new LazyConnectionDataSourceProxy(routing);
    }
}
```

`@Transactional(readOnly = true)` service methods now go to the replica; anything that must read its own write stays on a read-write transaction.

## Step 4: partitioning (one database, many physical tables)

```sql
CREATE TABLE events (
    id          bigint GENERATED ALWAYS AS IDENTITY,
    tenant_id   bigint NOT NULL,
    created_at  timestamptz NOT NULL,
    payload     jsonb,
    PRIMARY KEY (id, created_at)              -- PK must include the partition key
) PARTITION BY RANGE (created_at);

CREATE TABLE events_2026_12 PARTITION OF events
    FOR VALUES FROM ('2026-12-01') TO ('2027-01-01');

-- Retention: instant, no bloat, no giant DELETE
ALTER TABLE events DETACH PARTITION events_2025_12 CONCURRENTLY;
DROP TABLE events_2025_12;
```

Benefits: **partition pruning** (queries with `created_at` filters touch only relevant partitions), smaller indexes per partition, cheap retention, per-partition vacuum. Costs: unique constraints must include the partition key, queries without the key scan all partitions, and too many partitions (thousands) slow planning. Tools like `pg_partman` automate creation.

## Step 5: vertical and functional split

Move bounded contexts (billing, catalog, analytics) into their own databases owned by their services. Move analytics off OLTP into a warehouse (ClickHouse, BigQuery, Snowflake) via CDC. Often this alone removes the pressure.

## Step 6: sharding

Each shard is an independent database holding a subset of rows. The application (or a proxy) routes by **shard key**.

| Strategy | How | Pros | Cons |
|---|---|---|---|
| Hash (`hash(user_id) % N`) | modulo hash | even spread | resharding moves almost everything; range scans scatter |
| Consistent hashing / virtual shards | many logical shards mapped onto fewer physical nodes | add nodes by moving whole logical shards | more metadata |
| Range | key ranges per shard | range scans, simple | hotspots on newest range |
| Directory / lookup | table maps key to shard | flexible, per-tenant moves | extra lookup, must be highly available |
| Tenant / geo based | each tenant or region on a shard | isolation, data residency | big tenants become hot shards |

**Choosing the key**: it must appear in nearly every query (otherwise scatter-gather), spread writes evenly, and keep data that is transacted together on the same shard (all of one customer's orders, carts and payments). `tenant_id` or `user_id` usually wins; `created_at` almost never does.

```java
// Logical shards (e.g. 1024) mapped to physical databases through a directory;
// rebalancing moves a logical shard, the key->logical mapping never changes.
final class ShardRouter {
    private static final int LOGICAL_SHARDS = 1024;
    private final Map<Integer, DataSource> logicalToPhysical;   // loaded from config/directory

    ShardRouter(Map<Integer, DataSource> logicalToPhysical) {
        this.logicalToPhysical = Map.copyOf(logicalToPhysical);
    }

    DataSource forTenant(long tenantId) {
        int logical = Math.floorMod(Long.hashCode(tenantId) * 0x9E3779B9, LOGICAL_SHARDS);
        return logicalToPhysical.get(logical);
    }
}
```

**What breaks after sharding**

- **Cross-shard joins** → denormalize, or build a global read model (Elasticsearch, warehouse) via CDC.
- **Cross-shard transactions** → sagas with compensations; avoid 2PC in OLTP paths.
- **Global uniqueness** (emails, usernames) → a separate global table/service.
- **IDs** → no auto-increment across shards; use UUIDv7, ULID or Snowflake-style ids (time + node + sequence).
- **Schema migrations** run N times; tooling and orchestration required.
- **Hot shards**: one huge tenant; give it a dedicated shard or split by a secondary key.

## Managed alternatives

| Option | What it gives |
|---|---|
| Vitess (MySQL) | sharding proxy, resharding workflows, used by YouTube, Slack, PlanetScale |
| Citus (Postgres) | distributed tables by key, co-location, parallel queries |
| Aurora / AlloyDB | storage-level replication, fast replicas, larger single-writer ceiling |
| CockroachDB, YugabyteDB, Spanner, TiDB | automatic range sharding, distributed transactions, higher per-transaction latency |

## Production story

A multi-tenant SaaS hit 85% CPU on a single Postgres primary. The team's first instinct was sharding. Analysis showed 40% of load was reporting queries and 25% a polling endpoint. We added a read replica for reporting (`readOnly` routing), replaced polling with a cache plus change notifications, and partitioned the 2 TB `audit_log` table by month, cutting vacuum time from hours to minutes. CPU dropped to 35%. Two years later, tenant growth did require sharding; because every table already had `tenant_id` and every query filtered by it, the move to Citus with `tenant_id` as distribution column took a quarter, not a year.

## Common follow-ups

- **"How do you fail over?"** Patroni or a managed service promotes a replica; clients reconnect via DNS or a proxy. Async replication means acknowledged commits can be lost unless synchronous standby is used.
- **"Multi-primary?"** Conflict resolution is hard; avoid for OLTP unless the data model is partitioned by region.
- **"Partitioning vs sharding?"** Partitioning splits a table within one server; sharding splits data across servers.
- **"How do you reshard online?"** Double-write or CDC-copy the moving shard, verify, switch routing, clean up; Vitess and Citus automate it.

## Pitfalls

- Sharding before exhausting tuning, replicas and partitioning.
- Choosing a shard key absent from most queries.
- Reading from replicas where read-your-writes matters.
- Using modulo-N hashing directly on physical nodes.
- Auto-increment ids across shards.
- Forgetting that every operational task (backups, migrations, monitoring) is multiplied by N.
