---
title: How do B-tree indexes work, and how do you design composite indexes?
topic: database
kind: concept
difficulty: medium
tags: [indexes, sql, performance, btree, postgres, mysql, explain]
order: 10
spokenAnswer: >-
  A B-tree index, really a B plus tree in Postgres and InnoDB, keeps keys sorted in fixed-size pages. That is eight
  kilobytes in Postgres and sixteen in InnoDB. Each page holds hundreds of keys, so the tree is very flat. It has three
  or four levels for hundreds of millions of rows. A lookup costs a few page reads, and most are cached. The leaf pages
  are linked. So once I find the start of a range, I just walk sideways. That is why one index serves equality,
  ranges, ORDER BY, and LIMIT. In InnoDB, the table itself is the primary key tree, and secondary indexes store the
  primary key. So a lookup is two tree walks. In Postgres, the table is a heap, and the index stores a tuple pointer.
  For composite indexes, column order is everything. The index is sorted by the first column, then the second. That
  gives us the leftmost prefix rule. My rule is equality columns first, then the column for range or sort. Then,
  optionally, included columns, so the query becomes index only. Indexes are not free. Every insert and update must
  maintain them. And they are ignored if I wrap the column in a function or compare with a different type. I never
  guess. I check the plan with EXPLAIN ANALYZE, and I check index usage statistics to drop dead indexes.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A B+tree is a **sorted, balanced tree of disk pages with high fan-out**. Its leaves are linked in order. This one structure answers equality lookups, range scans, `ORDER BY`, and `LIMIT`. The cost is O(log n) page reads plus the rows returned. A composite index is sorted lexicographically by its columns. So it helps only queries that filter on a **leftmost prefix**. The design rule: **equality columns first, then one range or sort column, then optional covering columns**. Then check it with `EXPLAIN (ANALYZE, BUFFERS)`.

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

- **Pages**: 8 KB in PostgreSQL, 16 KB in InnoDB. With a 16-byte key plus pointer, a page holds several hundred entries. A fan-out of ~300 means 3 levels can address ~27 million leaf entries, and 4 levels ~8 billion. Root and internal pages are almost always cached. So a point lookup usually costs **one or two physical reads**.
- **B+ (not plain B) tree**: only the leaves hold data pointers. Internal pages hold separator keys, which gives the highest fan-out. Leaves are doubly linked, so you can scan ranges forward and backward. That means `ORDER BY x DESC` can use an ascending index.
- **Writes**: an insert goes into the correct leaf. When a page is full, it **splits** in two and pushes a separator key up. Random keys (UUIDv4) split pages all over the index and bloat it. Sequential keys (bigint identity, UUIDv7, ULID) append at the right edge. This is why random UUID primary keys hurt InnoDB in particular.

### PostgreSQL vs InnoDB storage

| | PostgreSQL | MySQL InnoDB |
|---|---|---|
| Table storage | heap (unordered), with separate indexes | **clustered** by primary key (the table is the PK B+tree) |
| Secondary index leaf stores | a TID (page, offset) into the heap | the primary key value |
| Secondary lookup cost | index + heap fetch | secondary tree + PK tree walk |
| Covering reads | index-only scan if the visibility map says the page is all-visible | covering if all columns are in the secondary index (+ PK) |
| Extra columns | `INCLUDE (...)` (PG 11+) | add them to the key (no INCLUDE) |
| Update cost | new tuple version; HOT updates skip index changes if no indexed column changed | in place, with an undo log |

## Composite index design

The index `(customer_id, status, created_at)` is sorted like a phone book. First by `customer_id`, then by `status` inside it, then by `created_at`.

| Query predicate | How does it use the index? |
|---|---|
| `customer_id = ?` | seek to the prefix, scan |
| `customer_id = ? AND status = ?` | seek to the prefix, scan |
| `customer_id = ? AND status = ? AND created_at >= ?` | seek, then a range on the 3rd column |
| `customer_id = ? AND created_at >= ?` | seek on `customer_id`, filter `created_at` while scanning (status is skipped) |
| `status = ?` alone | no prefix: full index scan, or skip scan (MySQL 8.0.13+, PostgreSQL 18+) if `customer_id` has few distinct values |
| `customer_id = ? ORDER BY created_at` | **can't** avoid a sort, unless `status` is also fixed by equality |

The rules of thumb:

1. **Equality predicates first.** Their order among themselves matters little for lookups. Put the one that most queries share first, so other queries can reuse the index.
2. **Then one range or sort column.** After the first range condition, later columns can no longer help the seek. They can only filter.
3. **Match the `ORDER BY` direction and order.** Then the planner can stream rows and stop at `LIMIT`, with no sort at all.
4. **Cover hot queries** with `INCLUDE` (Postgres) or trailing columns (MySQL). This skips heap or PK lookups.
5. **Selectivity matters less than people think** for column order. *Usage patterns* matter more. A low-cardinality column that is always filtered by equality is a fine leading column.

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

The plan you want to see:

```text
Limit (actual time=0.041..0.067 rows=20 loops=1)
  -> Index Only Scan using idx_orders_cust_status_created on orders
       Index Cond: ((customer_id = 42) AND (status = 'PAID') AND (created_at >= ...))
       Heap Fetches: 0
       Buffers: shared hit=5
```

`Heap Fetches: 0` and a few buffers: that is what a good index-backed query looks like. There is no `Sort` node, because the index order matches the `ORDER BY`.

## Why an index is not used

- **A function or expression on the column**: `WHERE date(created_at) = ...`, `lower(email) = ...`. Rewrite it as a range (`created_at >= d AND created_at < d + 1`), or create an expression index.
- **Implicit type conversion**: in MySQL, comparing a `varchar` column with a number casts the column and disables the index. In JPA, binding the wrong parameter type does the same.
- **Leading wildcard**: `LIKE '%abc'`. Use trigram indexes (`pg_trgm` GIN) or full-text search.
- **Low selectivity**: if the predicate matches ~10% or more of a table, a sequential scan is often cheaper. It reads pages in order instead of doing random index lookups. The planner is usually right here.
- **Stale or poor statistics**: the estimated rows are far from the actual rows. Run `ANALYZE`, raise the statistics target, or create extended statistics on correlated columns.
- **`OR` across different columns**: Postgres may combine them with a BitmapOr. If not, rewrite it as `UNION ALL`.
- **Generic plans for prepared statements** on skewed data: the plan picked for an average value is wrong for a hot one.

## The cost side

Every index slows down `INSERT`/`UPDATE`/`DELETE`. It adds WAL/redo volume (and replication traffic). It uses memory that could cache data instead. And in Postgres, it can disable HOT updates when an indexed column changes. A table with 15 indexes can have several times lower write throughput than with 4. Here is how to find dead weight:

```sql
SELECT relname, indexrelname, idx_scan, pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes
WHERE idx_scan = 0
ORDER BY pg_relation_size(indexrelid) DESC;
```

Check the replicas too before you drop anything, because stats are per server. Also look for **redundant** indexes. `(a)` is redundant if `(a, b)` exists. The exception is when `(a)` is unique, or much smaller and hot.

## Production story

An admin search on a 300-million-row `events` table took 12 seconds. The query filtered on `tenant_id = ? AND type = ? AND created_at BETWEEN ...`, ordered by `created_at DESC LIMIT 50`. The existing index was on `(created_at, tenant_id)`. That forced a scan of the whole time range across all tenants, followed by a filter. We created `(tenant_id, type, created_at DESC)` concurrently. It took about 40 minutes and blocked nothing. The query dropped to 3 ms, with `Buffers: shared hit=7`. Next, we confirmed `idx_scan = 0` on the primary and replicas for 30 days. Then we dropped the old index plus two unused ones. That cut write latency on the ingestion path by roughly 20%.

## Common follow-ups

- **"B-tree vs hash index?"** Hash supports equality only. No ranges and no ordering. Postgres hash indexes are WAL-logged since v10, but they are rarely worth it.
- **"Other index types?"** GIN for arrays, JSONB, and full text. GiST/SP-GiST for geometry and ranges. BRIN for huge append-only tables whose data follows the physical order (tiny and cheap).
- **"Why not index every column?"** Write amplification and memory. Also, the planner can combine only a few single-column indexes well. One good composite beats five single ones.
- **"Does a unique constraint create an index?"** Yes, in both Postgres and MySQL. InnoDB indexes foreign keys automatically, but Postgres does **not**. So index FK columns in Postgres, or deletes on the parent will scan the child table.
- **"How do you add an index on a busy table?"** Use `CREATE INDEX CONCURRENTLY` in Postgres. It cannot run in a transaction, and on failure it can leave an `INVALID` index. In MySQL, use online DDL.

## Pitfalls

- Putting the range column before the equality columns.
- Random UUIDv4 primary keys on InnoDB, which cause page splits and a bloated, cache-unfriendly index.
- Wrapping indexed columns in functions, or mismatching types.
- Forgetting to index foreign keys in PostgreSQL.
- Adding indexes without removing unused ones.
- Trusting `EXPLAIN` without `ANALYZE`, or testing on a tiny dataset that gets a different plan.
