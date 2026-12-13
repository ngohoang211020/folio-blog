---
title: How do B-tree indexes work, and how do you design composite indexes?
topic: database
kind: concept
difficulty: medium
tags: [indexes, sql, performance]
order: 10
spokenAnswer: >-
  A B-plus tree index keeps keys sorted in a balanced tree with leaf pages linked together, so equality lookups and range
  scans are O of log n page reads. For composite indexes the column order matters because of the leftmost prefix rule:
  an index on customer id and created at helps queries filtering on customer id, or customer id plus a range on created
  at, but not created at alone. My rule of thumb is equality columns first, then the range or sort column. A covering
  index that includes all selected columns avoids going back to the table. Indexes cost write performance and storage,
  and they're useless if I wrap the column in a function or have an implicit type cast. I always verify with EXPLAIN
  ANALYZE instead of guessing.
createdAt: 2026-12-13T00:00:00.000Z
---

## B+tree essentials
- Balanced, high fan-out (hundreds of keys/page) → 3–4 levels for millions of rows.
- Leaves linked → efficient range scans and `ORDER BY`.
- InnoDB: clustered by PK (secondary index stores PK → double lookup). Postgres: heap + separate indexes (index-only scans with visibility map).

## Composite index design

```sql
-- Query
SELECT id, total FROM orders
WHERE customer_id = ? AND status = 'PAID' AND created_at >= ?
ORDER BY created_at DESC LIMIT 20;

-- Index: equality → equality → range/sort, covering extra column
CREATE INDEX idx_orders_cust_status_created
  ON orders (customer_id, status, created_at DESC) INCLUDE (total);   -- INCLUDE: Postgres
```

## Why an index isn't used
- Function on column: `WHERE lower(email) = ?` → use expression index.
- Implicit cast (`varchar` vs number), leading wildcard `LIKE '%abc'`.
- Low selectivity (planner prefers seq scan), stale statistics → `ANALYZE`.
- `OR` across different columns → union or separate indexes.

**Costs:** slower writes, more WAL/redo, bloat. Remove unused indexes (`pg_stat_user_indexes.idx_scan = 0`).
