---
title: How do B-tree indexes work, and how do you design composite indexes?
topic: database
kind: concept
difficulty: medium
tags: [indexes, sql, performance, btree, postgres, mysql, explain]
order: 10
spokenAnswer: >-
  A B-tree index, really a B-plus tree in Postgres and InnoDB, keeps keys sorted in fixed-size pages, eight kilobytes in
  Postgres and sixteen in InnoDB. Each page holds hundreds of keys, so the tree is very flat, three or four levels for
  hundreds of millions of rows, and a lookup costs a handful of page reads, mostly cached. The leaf pages are linked, so
  once I find the start of a range I just walk sideways, which is why one index serves equality, ranges, ORDER BY and
  LIMIT. In InnoDB the table itself is the primary key tree and secondary indexes store the primary key, so a lookup is
  two tree walks. In Postgres the table is a heap and the index stores a tuple pointer. For composite indexes the column
  order is everything because the index is sorted by the first column, then the second. That gives the leftmost prefix
  rule. My rule is equality columns first, then the column used for range or sort, and optionally included columns so
  the query becomes index only. Indexes are not free, every insert and update maintains them, and they are ignored if I
  wrap the column in a function or compare with a different type. I never guess, I check the plan with EXPLAIN ANALYZE
  and check index usage statistics to drop dead indexes.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A B+tree is a **sorted, balanced, high-fan-out tree of disk pages** whose leaves are linked in order. That single structure answers equality lookups, range scans, `ORDER BY` and `LIMIT` in O(log n) page reads plus the rows returned. A composite index is sorted lexicographically by its columns, so it helps only queries that constrain a **leftmost prefix**. Design rule: **equality columns first, then one range or sort column, then optional covering columns**, and validate with `EXPLAIN (ANALYZE, BUFFERS)`.

## Structure under the hood

```mermaid
flowchart TD
    R["Root page: keys 100, 500"] --> I1["Internal: 20, 60"]
    R --> I2["Internal: 200, 350"]
    R --> I3["Internal: 700, 900"]
    I1 --> L1["Leaf: 1..19"]
    I1 --> L2["Leaf: 20..59"]
    I2 --> L3["Leaf: 200..349"]
    L1 -.next.-> L2
    L2 -.next.-> L3
```

- **Pages**: 8 KB in PostgreSQL, 16 KB in InnoDB. With a 16-byte key plus pointer, a page holds several hundred entries. Fan-out of ~300 means 3 levels address ~27 million leaf entries and 4 levels ~8 billion. Root and internal pages are almost always cached, so a point lookup typically costs **one or two physical reads**.
- **B+ (not plain B) tree**: only leaves hold the data pointers; internal pages hold separator keys, maximizing fan-out. Leaves are doubly linked, enabling forward and backward range scans (so `ORDER BY x DESC` can use an ascending index).
- **Writes**: inserts go into the correct leaf; a full page **splits** in two and pushes a separator up. Random keys (UUIDv4) split pages all over the index and bloat it; sequential keys (bigint identity, UUIDv7, ULID) append at the right edge. This is why random UUID primary keys hurt InnoDB especially.

### PostgreSQL vs InnoDB storage

| | PostgreSQL | MySQL InnoDB |
|---|---|---|
| Table storage | heap (unordered), separate indexes | **clustered** by primary key (table is the PK B+tree) |
| Secondary index leaf stores | TID (page, offset) into the heap | primary key value |
| Secondary lookup cost | index + heap fetch | secondary tree + PK tree walk |
| Covering reads | index-only scan if the visibility map says the page is all-visible | covering if all columns in the secondary index (+ PK) |
| Extra columns | `INCLUDE (...)` (PG 11+) | add to the key (no INCLUDE) |
| Update cost | new tuple version; HOT updates skip index changes if no indexed column changed | in-place with undo log |

## Composite index design

The index `(customer_id, status, created_at)` is sorted like a phone book: by `customer_id`, then `status` within it, then `created_at`.

| Query predicate | Uses the index how? |
|---|---|
| `customer_id = ?` | seek to prefix, scan |
| `customer_id = ? AND status = ?` | seek to prefix, scan |
| `customer_id = ? AND status = ? AND created_at >= ?` | seek, then range on the 3rd column |
| `customer_id = ? AND created_at >= ?` | seek on `customer_id`, `created_at` filtered while scanning (status skipped) |
| `status = ?` alone | no prefix: full index scan, or skip scan (MySQL 8.0.13+, PostgreSQL 18+) if `customer_id` has few distinct values |
| `customer_id = ? ORDER BY created_at` | **can't** avoid a sort unless `status` is also fixed by equality |

The heuristics:

1. **Equality predicates first** (order among them matters little for lookups; put the one shared by most queries first so the index is reusable).
2. **Then one range or sort column.** After the first range condition, later columns can no longer be used for seeking, only for filtering.
3. **Match `ORDER BY` direction and order** so the planner can stream rows and stop at `LIMIT`, avoiding a sort entirely.
4. **Cover hot queries** with `INCLUDE` (Postgres) or trailing columns (MySQL) to skip heap or PK lookups.
5. **Selectivity matters less than people think** for column order; *usage patterns* matter more. A low-cardinality column that is always filtered by equality is a fine leading column.

```sql
-- Hot query: a customer's recent paid orders, newest first, first page
SELECT id, total, created_at
FROM orders
WHERE customer_id = $1 AND status = 'PAID' AND created_at >= now() - interval '90 days'
ORDER BY created_at DESC
LIMIT 20;

-- Equality, equality, range/sort; covering column for an index-only scan
CREATE INDEX CONCURRENTLY idx_orders_cust_status_created
    ON orders (customer_id, status, created_at DESC)
    INCLUDE (total);

-- Partial index: if 95% of orders are PAID and queries only ever want OPEN ones
CREATE INDEX CONCURRENTLY idx_orders_open ON orders (created_at) WHERE status = 'OPEN';

-- Expression index for case-insensitive lookup
CREATE UNIQUE INDEX CONCURRENTLY idx_users_email_lower ON users (lower(email));
```

Expected plan:

```text
Limit (actual time=0.041..0.067 rows=20 loops=1)
  -> Index Only Scan using idx_orders_cust_status_created on orders
       Index Cond: ((customer_id = 42) AND (status = 'PAID') AND (created_at >= ...))
       Heap Fetches: 0
       Buffers: shared hit=5
```

`Heap Fetches: 0` and a handful of buffers is what a good index-backed query looks like. No `Sort` node because the index order matches `ORDER BY`.

## Why an index is not used

- **Function or expression on the column**: `WHERE date(created_at) = ...`, `lower(email) = ...`. Rewrite as a range (`created_at >= d AND created_at < d + 1`) or create an expression index.
- **Implicit type conversion**: comparing a `varchar` column with a number in MySQL casts the column and disables the index; in JPA, binding the wrong parameter type does the same.
- **Leading wildcard**: `LIKE '%abc'`. Use trigram indexes (`pg_trgm` GIN) or full-text search.
- **Low selectivity**: if the predicate matches ~10% or more of a table, a sequential scan reading pages in order is often cheaper than random index lookups. The planner is usually right.
- **Stale or poor statistics**: estimated rows far from actual; run `ANALYZE`, raise the statistics target, or create extended statistics on correlated columns.
- **`OR` across different columns**: Postgres may combine with a BitmapOr; otherwise rewrite as `UNION ALL`.
- **Generic plans for prepared statements** in skewed data: the plan chosen for an average value is wrong for a hot one.

## The cost side

Every index slows `INSERT`/`UPDATE`/`DELETE`, adds WAL/redo volume (and replication traffic), uses memory that would otherwise cache data, and in Postgres can disable HOT updates when an indexed column changes. A table with 15 indexes can have write throughput several times lower than with 4. Find dead weight:

```sql
SELECT relname, indexrelname, idx_scan, pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes
WHERE idx_scan = 0
ORDER BY pg_relation_size(indexrelid) DESC;
```

Check replicas too before dropping, since stats are per server. Also look for **redundant** indexes: `(a)` is redundant if `(a, b)` exists (unless `(a)` is unique or much smaller and hot).

## Production story

An admin search on a 300-million-row `events` table took 12 seconds. The query filtered `tenant_id = ? AND type = ? AND created_at BETWEEN ...` ordered by `created_at DESC LIMIT 50`. There was an index on `(created_at, tenant_id)`, which forced a scan of the whole time range across all tenants, then a filter. We created `(tenant_id, type, created_at DESC)` concurrently (about 40 minutes, no blocking), and the query dropped to 3 ms with `Buffers: shared hit=7`. We then dropped the old index plus two unused ones after confirming `idx_scan = 0` on primary and replicas for 30 days, which cut write latency on the ingestion path by roughly 20%.

## Common follow-ups

- **"B-tree vs hash index?"** Hash supports equality only, no ranges or ordering. Postgres hash indexes are WAL-logged since v10 but rarely worth it.
- **"Other index types?"** GIN for arrays, JSONB and full text; GiST/SP-GiST for geometry and ranges; BRIN for huge append-only tables correlated with physical order (tiny and cheap).
- **"Why not index every column?"** Write amplification, memory, and the planner can combine only a few single-column indexes efficiently; one good composite beats five singles.
- **"Does a unique constraint create an index?"** Yes, in both Postgres and MySQL. Foreign keys are indexed automatically in InnoDB but **not** in Postgres; index FK columns there or deletes on the parent scan the child table.
- **"How do you add an index on a busy table?"** `CREATE INDEX CONCURRENTLY` in Postgres (not in a transaction, can leave an `INVALID` index on failure), online DDL in MySQL.

## Pitfalls

- Putting the range column before equality columns.
- Random UUIDv4 primary keys on InnoDB causing page splits and a bloated, cache-unfriendly index.
- Wrapping indexed columns in functions or mismatching types.
- Forgetting to index foreign keys in PostgreSQL.
- Adding indexes without removing unused ones.
- Trusting `EXPLAIN` without `ANALYZE` or testing on a tiny dataset with a different plan.
