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
> **TL;DR:** Never guess why a SQL query is slow. Run `EXPLAIN (ANALYZE, BUFFERS)`. Compare the estimated row counts with the actual ones. Look for `Seq Scan`s you did not expect. And replace `OFFSET 100000` with **keyset (cursor) pagination**.

## Reading `EXPLAIN (ANALYZE, BUFFERS)`

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, status, total_cents
FROM orders
WHERE customer_id = 'a4f1...'
ORDER BY created_at DESC
LIMIT 20;
```

Here is what senior engineers check first:
1. **Estimated vs Actual Rows**: Are the `rows=` estimates far off? That usually means table statistics are stale (run `ANALYZE orders;`). Or some columns are correlated, and you need extended statistics with `CREATE STATISTICS`.
2. **Buffers (`shared hit` vs `read`)**: `hit` means the data came from RAM (shared buffers). `read` means it came from cold disk I/O.
3. **Scan & Join Operators**:
   - From fastest to slowest: **Index Only Scan** > **Index Scan** > **Bitmap Index Scan** > **Seq Scan**. A Seq Scan is only good on tiny tables, or when you read more than 15 to 20% of the rows.
   - **Nested Loop** wins when the outer input is small and the inner side has an index for lookups. **Hash Join** wins for large joins on unsorted data. **Merge Join** wins when both sides are already sorted.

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

- **Non-Sargable Bug**: A filter like `WHERE DATE(created_at) = '2026-12-04'` turns off your B-Tree index! The function wraps the column, so Postgres can't use the index. Rewrite it as a range: `WHERE created_at >= '2026-12-04' AND created_at < '2026-12-05'`.
- **Keyset Pagination ($O(\log n)$)**: With `OFFSET 50000`, Postgres must read and throw away 50,000 rows on every call. Use a tuple cursor instead:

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
