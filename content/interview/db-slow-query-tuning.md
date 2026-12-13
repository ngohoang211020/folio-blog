---
title: An endpoint became slow because of a query. How do you diagnose and fix it?
topic: database
kind: concept
difficulty: medium
tags: [explain, tuning, postgres]
order: 60
spokenAnswer: >-
  I first find the actual query, via APM traces or pg stat statements sorted by total time, so I focus on what costs the
  most overall, not just the slowest single call. Then I run EXPLAIN ANALYZE with BUFFERS on realistic parameters and look
  for sequential scans on big tables, big gaps between estimated and actual rows, which point to stale statistics, sorts
  spilling to disk, and nested loops over many rows. Fixes in order of preference: add or adjust an index, rewrite the
  query, for example keyset pagination instead of large offsets, select fewer columns, update statistics, and only then
  change config like work mem. I also check the application side: N plus one patterns, missing connection pool limits,
  and lock waits. After the fix I compare before and after and add a regression check.
createdAt: 2026-12-13T00:00:00.000Z
---

```sql
-- 1. Find top offenders
SELECT query, calls, total_exec_time, mean_exec_time, rows
FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 10;

-- 2. Inspect plan with real execution
EXPLAIN (ANALYZE, BUFFERS) SELECT ...;
```

## What to look for

| Plan smell | Action |
|---|---|
| `Seq Scan` on large table with selective filter | index |
| `rows=10` estimated vs `rows=500000` actual | `ANALYZE`, extended statistics |
| `Sort Method: external merge Disk` | index for ORDER BY, or `work_mem` |
| Nested Loop with huge outer side | join order/indexes, hash join |
| High `Buffers: shared read` | cold cache / too much data read |

## Classic rewrite — keyset pagination

```sql
-- ❌ OFFSET 100000 scans and discards 100k rows
SELECT * FROM events ORDER BY id LIMIT 50 OFFSET 100000;
-- ✅
SELECT * FROM events WHERE id > :lastSeenId ORDER BY id LIMIT 50;
```

Also check: lock waits (`pg_locks`, `pg_stat_activity`), pool exhaustion (Hikari `pending` threads), autovacuum lag/bloat.
