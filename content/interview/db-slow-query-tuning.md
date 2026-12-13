---
title: An endpoint became slow because of a query. How do you diagnose and fix it?
topic: database
kind: concept
difficulty: medium
tags: [explain, tuning, postgres, pg-stat-statements, observability, pagination]
order: 60
spokenAnswer: >-
  I start by proving it is the query and finding which one. The trace from our APM or OpenTelemetry shows the database
  span inside the slow request, and pg stat statements sorted by total execution time tells me what costs the most
  overall, because a five millisecond query called a million times can matter more than one slow report. I also ask what
  changed, a deploy, data growth, a new tenant or a plan change. Then I take the real query with realistic parameters,
  ideally the slow values from the logs, and run EXPLAIN with ANALYZE and BUFFERS on a production-like copy. In the plan
  I look for sequential scans on large tables with a selective filter, estimated rows far away from actual rows, which
  points to stale or missing statistics, sorts or hashes spilling to disk, nested loops executed thousands of times, and
  many buffers read from disk. If the plan looks fine but latency is not, I look for lock waits in pg stat activity, pool
  exhaustion in Hikari metrics, or N plus one from the application. Fixes in my order of preference are the right
  composite index, a query rewrite like keyset pagination instead of a large offset, fetching fewer columns and rows,
  refreshing statistics, and only then configuration like work mem. Afterwards I compare before and after, and add a
  guard such as a query count test or a latency alert so it does not regress silently.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Work like a detective, not a guesser: **confirm** the database is the bottleneck (traces), **find** the query that matters (`pg_stat_statements` by total time), **understand** why (`EXPLAIN (ANALYZE, BUFFERS)` with real parameters on realistic data), **fix** with the least invasive change (index → rewrite → statistics → config → schema), then **verify** and **guard** against regression. Half of "slow query" incidents are actually lock waits, pool exhaustion or N+1 patterns, so check those before touching the SQL.

## The workflow

```mermaid
flowchart TD
    A["Alert: p99 of GET /orders up from 80ms to 2s"] --> B{"Trace: where is time spent?"}
    B -->|DB span large| C["Identify statement (pg_stat_statements, slow log)"]
    B -->|waiting for connection| P["Pool exhaustion: Hikari pending, long transactions"]
    B -->|many small DB spans| N["N+1 in application"]
    C --> D["EXPLAIN (ANALYZE, BUFFERS) with real params"]
    D --> E{"Plan smell?"}
    E -->|bad estimates| S["ANALYZE, extended stats"]
    E -->|seq scan, sort, many loops| I["Index or rewrite"]
    E -->|plan fine, still slow| L["Locks, IO saturation, bloat, CPU"]
    I --> V["Verify before/after, add regression guard"]
    S --> V
    L --> V
```

## Step 1: find the right query

```sql
-- Requires shared_preload_libraries = 'pg_stat_statements'
SELECT queryid,
       calls,
       round(total_exec_time)            AS total_ms,
       round(mean_exec_time, 2)          AS mean_ms,
       round(stddev_exec_time, 2)        AS stddev_ms,
       rows,
       shared_blks_read                  AS disk_blocks,
       left(query, 120)                  AS query
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT 15;
```

- **Total time** shows what burns the database; **mean** shows what hurts a single user; high **stddev** hints at parameter-dependent plans or lock waits.
- `log_min_duration_statement = '500ms'` plus **`auto_explain`** (`auto_explain.log_min_duration`, `log_analyze`) captures the actual plan of slow executions in production, which is invaluable when the slowness only happens for specific parameters.
- MySQL equivalents: the slow query log, `performance_schema.events_statements_summary_by_digest`, `EXPLAIN ANALYZE` (8.0.18+).
- Ask **what changed**: deploy (new query or ORM change), data volume crossing a threshold, a big tenant onboarding, autovacuum falling behind, a plan flip after `ANALYZE`.

## Step 2: read the plan

```sql
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, SETTINGS)
SELECT o.id, o.total, c.name
FROM orders o JOIN customers c ON c.id = o.customer_id
WHERE o.status = 'PAID' AND o.created_at >= now() - interval '7 days'
ORDER BY o.created_at DESC
LIMIT 50;
```

```text
Limit  (actual time=1843.2..1843.3 rows=50 loops=1)
  ->  Sort  (actual time=1843.2..1843.2 rows=50 loops=1)
        Sort Key: o.created_at DESC
        Sort Method: top-N heapsort  Memory: 39kB
        ->  Hash Join  (actual time=12.1..1790.5 rows=412000 loops=1)
              ->  Seq Scan on orders o  (cost=... rows=3100 width=24)
                                        (actual time=0.02..1610.4 rows=412000 loops=1)
                    Filter: ((status = 'PAID') AND (created_at >= ...))
                    Rows Removed by Filter: 29588000
                    Buffers: shared hit=1200 read=402300
```

How to read it: each node shows **estimated** (`cost`, `rows`) and **actual** (`time`, `rows`, `loops`). Time is per loop, so multiply by `loops`. Work bottom-up and find the node where time jumps.

| Plan smell | Meaning | Typical fix |
|---|---|---|
| `Seq Scan` with `Rows Removed by Filter` in the millions | no usable index | composite index matching filter + sort |
| estimated `rows=3100`, actual `412000` | stale or missing statistics, correlated columns | `ANALYZE`, `CREATE STATISTICS`, higher stats target |
| `Sort Method: external merge Disk: 800MB` | sort spilled | index providing order, smaller result, or `work_mem` for that query |
| `Nested Loop` with inner `loops=200000` | wrong join strategy from bad estimates | fix estimates, index on join key |
| `Buffers: shared read` huge | data not cached, reading too many pages | fewer rows/columns, covering index, partitioning |
| `Heap Fetches` high on index-only scan | visibility map stale | vacuum more aggressively |
| `Index Scan` but still slow | index matches only a prefix, filters the rest | reorder index columns |

Here the fix is an index on `(status, created_at DESC)` with `INCLUDE (total, customer_id)`: the planner walks the newest PAID rows in order and stops after 50, so the plan becomes a few milliseconds.

## Step 3: classic rewrites

### Keyset pagination instead of OFFSET

```sql
-- OFFSET 100000 reads and discards 100k rows: cost grows with page number
SELECT id, created_at, total FROM orders ORDER BY created_at DESC, id DESC LIMIT 50 OFFSET 100000;

-- Keyset (seek): constant cost for any page; needs index on (created_at DESC, id DESC)
SELECT id, created_at, total FROM orders
WHERE (created_at, id) < (:lastCreatedAt, :lastId)
ORDER BY created_at DESC, id DESC
LIMIT 50;
```

```java
public record OrderCursor(Instant createdAt, long id) {}

@Query("""
       select new com.acme.OrderRow(o.id, o.createdAt, o.total) from Order o
       where o.createdAt < :#{#c.createdAt} or (o.createdAt = :#{#c.createdAt} and o.id < :#{#c.id})
       order by o.createdAt desc, o.id desc
       """)
List<OrderRow> nextPage(@Param("c") OrderCursor c, Limit limit);   // Spring Data 3.2+ Limit
```

### Other high-yield rewrites

- **Select only needed columns**; avoid `SELECT *` (wide rows, TOAST fetches, no index-only scans).
- **Make predicates sargable**: `created_at >= :day AND created_at < :day + 1` instead of `date(created_at) = :day`.
- **`EXISTS` instead of `IN (subquery)` or `DISTINCT` over joins** when you only need existence.
- **`count(*)` on huge tables** for UI badges: use estimates or cached counters.
- **Batch writes** (`reWriteBatchedInserts=true` for pgJDBC, `hibernate.jdbc.batch_size`) instead of row-by-row inserts.
- **Split `OR` across columns** into `UNION ALL` so each branch uses its index.

## Step 4: when the plan is fine but the endpoint is slow

```sql
-- Who is waiting on whom right now?
SELECT a.pid, a.state, a.wait_event_type, a.wait_event,
       now() - a.xact_start AS tx_age, left(a.query, 80) AS query,
       pg_blocking_pids(a.pid) AS blocked_by
FROM pg_stat_activity a
WHERE a.state <> 'idle'
ORDER BY tx_age DESC;
```

- **Lock waits**: a migration or long transaction holding a lock; `wait_event_type = 'Lock'`.
- **Idle in transaction** sessions holding locks and snapshots (set `idle_in_transaction_session_timeout`).
- **Pool exhaustion**: Hikari metrics `hikari_connections_pending` > 0 and `connections_acquire` latency up; time is spent *waiting for* a connection, not in SQL.
- **Bloat** after mass updates/deletes: tables and indexes many times their live size; check autovacuum lag (`n_dead_tup`, `last_autovacuum`).
- **Resource saturation**: IOPS limits on cloud disks, CPU, checkpoints.
- **Parameter-sensitive plans**: prepared statements switch to a generic plan after 5 executions; a skewed value gets a terrible plan. Consider `plan_cache_mode = force_custom_plan` for that query.

## Step 5: verify and guard

- Compare plans and timings before and after on the same data; watch `pg_stat_statements` mean time drop after deploy (reset stats or compare deltas).
- Create indexes with `CREATE INDEX CONCURRENTLY` and check write latency afterwards.
- Add a regression guard: query-count assertions in integration tests, an SLO alert on endpoint p99, and a dashboard of top queries.

## Production story

An orders list endpoint degraded from 80 ms to 4 s over a month with no deploy. `pg_stat_statements` showed its query's mean time climbing with table size. The plan used an index on `created_at` alone and filtered `tenant_id` afterwards, discarding millions of rows from other tenants, and the UI requested `OFFSET` up to 20,000 for "jump to page". We added `(tenant_id, created_at DESC, id DESC)` concurrently, switched the API to cursor-based pagination (keeping page numbers for the first 10 pages only), and selected 6 columns instead of 40. p99 fell to 25 ms. We added `auto_explain` for queries over 1 s so next time the plan is captured automatically.

## Common follow-ups

- **"`EXPLAIN` vs `EXPLAIN ANALYZE`?"** `EXPLAIN` shows estimates only; `ANALYZE` executes the query (wrap writes in `BEGIN ... ROLLBACK`).
- **"Should I raise `work_mem` globally?"** Carefully: it is per sort/hash node per connection, so 64 MB × 4 nodes × 200 connections can exhaust RAM. Set it per role or per transaction instead.
- **"Can I force an index?"** Not natively in Postgres (`pg_hint_plan` extension exists); fix the cause (stats, index shape) instead. MySQL has `FORCE INDEX`, which ages badly.
- **"How do you test on production-like data safely?"** A masked snapshot or a replica; plans depend heavily on data distribution.

## Pitfalls

- Optimizing the slowest single query while a cheap high-frequency query burns most CPU.
- Testing with literals that don't match production's skew.
- Adding indexes without checking write cost or existing redundant indexes.
- Raising `work_mem` or `shared_buffers` before fixing the query.
- Ignoring locks, pool waits and N+1 because "the query is fast in psql".
- Not capturing the plan when the problem happens (enable `auto_explain`).
