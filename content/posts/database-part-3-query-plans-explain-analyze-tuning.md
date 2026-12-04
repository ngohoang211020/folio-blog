---
title: "Database Engineering Fundamentals (Part 3): Query Plans, EXPLAIN ANALYZE & SQL Tuning"
excerpt: "Decoding PostgreSQL EXPLAIN (ANALYZE, BUFFERS), spotting bad row estimates, Nested Loop vs Hash Joins, and replacing slow OFFSET pagination."
category: "database"
tags:
  - postgresql
  - query-optimization
  - explain-analyze
  - pagination
status: "published"
series: "Database Engineering Fundamentals"
part: 3
createdAt: "2026-12-03T07:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Never guess why SQL is slow—run `EXPLAIN (ANALYZE, BUFFERS)` to compare estimated vs actual row counts, spot unexpected `Seq Scan`s, and replace `OFFSET 100000` with **keyset (cursor) pagination**.

## Reading `EXPLAIN (ANALYZE, BUFFERS)`

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, status, total_cents
FROM orders
WHERE customer_id = 'a4f1...'
ORDER BY created_at DESC
LIMIT 20;
```

What senior engineers inspect immediately:
1. **Estimated vs Actual Rows**: Wildly inaccurate `rows=` estimates point to stale table statistics (`ANALYZE orders;`) or correlated columns needing extended `CREATE STATISTICS`.
2. **Buffers (`shared hit` vs `read`)**: `hit` = served from RAM/shared buffers; `read` = cold disk I/O.
3. **Scan & Join Operators**:
   - **Index Only Scan** (fastest) > **Index Scan** > **Bitmap Index Scan** > **Seq Scan** (good only on tiny tables or reading >15–20% of rows).
   - **Nested Loop** wins for small outer inputs + indexed inner lookups; **Hash Join** wins for large unsorted joins; **Merge Join** wins when both sides are pre-sorted.

```mermaid
flowchart LR
    SlowSQL["Slow SQL Query"] --> Explain["Run EXPLAIN (ANALYZE, BUFFERS)"]
    Explain --> BadEst{"Rows Estimate Off > 10x?"}
    BadEst -- Yes --> Analyze["Run ANALYZE / Fix Non-Sargable Predicate"]
    BadEst -- No --> SeqScan{"Unexpected Seq Scan?"}
    SeqScan -- Yes --> Index["Add Composite / Covering Index"]
    SeqScan -- No --> Keyset["Replace Deep OFFSET with Keyset Cursor"]
```

## Avoid Non-Sargable Predicates & Deep `OFFSET`

- **Non-Sargable Bug**: `WHERE DATE(created_at) = '2026-12-04'` disables your B-Tree index! Rewrite as a range: `WHERE created_at >= '2026-12-04' AND created_at < '2026-12-05'`.
- **Keyset Pagination ($O(\log n)$)**: `OFFSET 50000` forces Postgres to read and discard 50,000 rows every call. Use a tuple cursor instead:

```sql
SELECT id, created_at, total_cents
FROM orders
WHERE tenant_id = $1
  AND (created_at, id) < ($2, $3)
ORDER BY created_at DESC, id DESC
LIMIT 20;
```

## Recommended Sources

- [PostgreSQL Official Docs — Using EXPLAIN](https://www.postgresql.org/docs/current/using-explain.html)
- [CMU 15-445 — Query Execution & Join Algorithms](https://15445.courses.cs.cmu.edu/)
