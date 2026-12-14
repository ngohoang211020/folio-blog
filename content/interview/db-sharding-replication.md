---
title: How do you scale a relational database — replication, partitioning, sharding?
topic: database
kind: concept
difficulty: hard
tags: [scaling, sharding, replication, partitioning, read-replicas, consistent-hashing]
order: 30
spokenAnswer: >-
  I treat it as a ladder, and I climb only as far as the numbers force me. First, I make sure the database is not just
  used badly. I look at the top queries, indexes, N plus one patterns, and connection pooling. That fixes most problems.
  Then I cache hot reads. Next come read replicas. Postgres streams the write ahead log to replicas, usually
  asynchronously. So replicas lag by milliseconds normally, and by seconds under load. That means any read that must see
  the user's own write goes to the primary, or I track the commit position. Then comes partitioning inside one server,
  for example orders by month. That gives partition pruning. And I can drop old data instantly instead of running huge
  deletes. I might also split by bounded context, so different services own different databases. And I can scale
  vertically, which is cheaper than people think. Sharding comes last, because it changes the application. I pick a
  shard key that matches the main access pattern and spreads the load, usually tenant or user id. I route through a
  directory, or consistent hashing with many virtual shards, so rebalancing is possible. And I accept that cross-shard
  joins and transactions become expensive. So I use sagas and a separate read model for global queries. If I can, I
  would rather use Vitess, Citus, or a distributed SQL database than build sharding by hand.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Scale a relational database **step by step**, starting with the cheapest and least invasive move. Tune queries and indexes. Then pool connections. Then cache. Then add **read replicas** (they scale reads, but you accept lag). Then **partitioning** (it manages big tables on one node). Then vertical scale and a **functional split**. Last comes **sharding**: it scales writes and storage across nodes, but at a big complexity cost. What interviewers look for: you know the trade-offs of each step, especially what replication lag means and how to pick a shard key. And you prefer managed solutions (Vitess, Citus, Aurora, distributed SQL) over homemade sharding.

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

One modern PostgreSQL or MySQL node (64+ cores, NVMe, hundreds of GB of RAM) handles tens of thousands of transactions per second and several terabytes. Many teams shard years before they need to.

## Step 1-2: tuning, pooling, caching

- Use `pg_stat_statements` to find the top queries by total time. Fix indexes and N+1 patterns first.
- **Connection pooling**: each Postgres connection is a process with its own memory. Thousands of app pods × Hikari pools of 20 will overwhelm it. Use PgBouncer (transaction mode) or RDS Proxy, and keep Hikari pools small.
- Cache with explicit TTLs and a clear invalidation strategy. Use cache-aside for reads. Never make the cache the source of truth.

## Step 3: replication

| | Asynchronous | Synchronous / semi-sync |
|---|---|---|
| Commit latency | not affected | + a round trip to the replica |
| Data loss on primary failure | the last few ms to seconds of commits | none (for acknowledged commits) |
| Typical use | read replicas, cross-region DR | HA standby in the same region |

PostgreSQL ships WAL records over streaming replication, and the replicas replay them. `synchronous_commit` and `synchronous_standby_names` control the durability guarantees. MySQL replicates the binlog (row-based), with optional semi-sync. Managed offerings (Aurora) share a storage layer, so replica lag is usually tens of milliseconds.

**What replication lag causes**

- **Read-your-writes**: a user updates a profile. The next GET hits a replica and shows the old data. The fixes: send the user to the primary for a short window after a write (session stickiness). Or track the WAL position (LSN) of their write, and only read from a replica that has replayed it.
- **Monotonic reads**: two requests hit different replicas, and the data seems to go backwards in time. Pin a session to one replica.
- **Long queries on replicas** can get cancelled because they conflict with replay. In Postgres, `hot_standby_feedback` and `max_standby_streaming_delay` trade bloat for fewer cancellations.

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

Now `@Transactional(readOnly = true)` service methods go to the replica. Anything that must read its own write stays on a read-write transaction.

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

The benefits: **partition pruning** (queries with `created_at` filters touch only the partitions they need), smaller indexes per partition, cheap retention, and vacuum per partition. The costs: unique constraints must include the partition key. Queries without the key scan every partition. And too many partitions (thousands) slow down planning. Tools like `pg_partman` create partitions for you.

## Step 5: vertical and functional split

Move bounded contexts (billing, catalog, analytics) into their own databases, owned by their services. Move analytics off OLTP and into a warehouse (ClickHouse, BigQuery, Snowflake) via CDC. Often this alone takes the pressure off.

## Step 6: sharding

Each shard is an independent database that holds a subset of the rows. The application (or a proxy) routes each query by **shard key**.

| Strategy | How | Pros | Cons |
|---|---|---|---|
| Hash (`hash(user_id) % N`) | modulo hash | even spread | resharding moves almost everything; range scans scatter |
| Consistent hashing / virtual shards | many logical shards mapped onto fewer physical nodes | add nodes by moving whole logical shards | more metadata |
| Range | key ranges per shard | range scans, simple | hotspots on the newest range |
| Directory / lookup | a table maps each key to a shard | flexible, you can move one tenant | an extra lookup, which must be highly available |
| Tenant / geo based | each tenant or region on its own shard | isolation, data residency | big tenants become hot shards |

**Choosing the key**: it must appear in nearly every query (otherwise you get scatter-gather). It must spread writes evenly. And it must keep data that is used together in one transaction on the same shard (for example, all of one customer's orders, carts, and payments). `tenant_id` or `user_id` usually wins. `created_at` almost never does.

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

- **Cross-shard joins**: denormalize, or build a global read model (Elasticsearch, a warehouse) via CDC.
- **Cross-shard transactions**: use sagas with compensations. Avoid 2PC in OLTP paths.
- **Global uniqueness** (emails, usernames): you need a separate global table or service.
- **IDs**: auto-increment does not work across shards. Use UUIDv7, ULID, or Snowflake-style ids (time + node + sequence).
- **Schema migrations** run N times. You need tooling and orchestration.
- **Hot shards**: one huge tenant can overload a shard. Give it a dedicated shard, or split it by a secondary key.

## Managed alternatives

| Option | What it gives you |
|---|---|
| Vitess (MySQL) | a sharding proxy and resharding workflows; used by YouTube, Slack, PlanetScale |
| Citus (Postgres) | tables distributed by key, co-location, parallel queries |
| Aurora / AlloyDB | storage-level replication, fast replicas, a higher single-writer ceiling |
| CockroachDB, YugabyteDB, Spanner, TiDB | automatic range sharding, distributed transactions, higher latency per transaction |

## Production story

A multi-tenant SaaS hit 85% CPU on a single Postgres primary. The team's first instinct was to shard. But the analysis showed that 40% of the load was reporting queries, and 25% was one polling endpoint. We added a read replica for reporting (with `readOnly` routing). We replaced polling with a cache plus change notifications. And we partitioned the 2 TB `audit_log` table by month, which cut vacuum time from hours to minutes. CPU dropped to 35%. Two years later, tenant growth did require sharding. Every table already had `tenant_id`, and every query filtered by it. So the move to Citus, with `tenant_id` as the distribution column, took a quarter, not a year.

## Common follow-ups

- **"How do you fail over?"** Patroni or a managed service promotes a replica. Clients reconnect via DNS or a proxy. With async replication, you can lose acknowledged commits unless you use a synchronous standby.
- **"Multi-primary?"** Conflict resolution is hard. Avoid it for OLTP, unless the data model is partitioned by region.
- **"Partitioning vs sharding?"** Partitioning splits a table within one server. Sharding splits data across servers.
- **"How do you reshard online?"** Double-write or CDC-copy the shard you are moving. Verify it, switch the routing, then clean up. Vitess and Citus automate this.

## Pitfalls

- Sharding before you have tried tuning, replicas, and partitioning.
- Choosing a shard key that most queries don't use.
- Reading from replicas where read-your-writes matters.
- Using modulo-N hashing directly on physical nodes.
- Auto-increment ids across shards.
- Forgetting that every operational task (backups, migrations, monitoring) is multiplied by N.
