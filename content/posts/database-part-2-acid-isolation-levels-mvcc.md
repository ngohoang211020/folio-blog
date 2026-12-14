---
title: "Database Engineering Fundamentals (Part 2): ACID, Isolation Levels & PostgreSQL MVCC"
excerpt: "How SQL isolation levels prevent dirty, non-repeatable, and phantom reads, and how PostgreSQL MVCC (xmin/xmax + VACUUM) runs non-blocking reads."
category: "database"
tags:
  - acid
  - mvcc
  - postgresql
  - transactions
  - cmu-15-445
status: "published"
series: "Database Engineering Fundamentals"
part: 2
createdAt: "2026-12-03T07:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** In PostgreSQL, readers never block writers, and writers never block readers. This works thanks to **MVCC** snapshots (row versions tracked with `xmin`/`xmax`). Your job is to pick the isolation level (`Read Committed`, `Repeatable Read`, `Serializable`) that protects your business rules.

## SQL Isolation Levels & Read Anomalies

| Isolation Level | Dirty Read | Non-Repeatable Read | Phantom Read | PostgreSQL Behavior |
| :--- | :--- | :--- | :--- | :--- |
| **Read Committed** (Postgres default) | Prevented | Possible | Possible | Takes a fresh snapshot for each **SQL statement** |
| **Repeatable Read** | Prevented | Prevented | Prevented (in Postgres!) | Uses one snapshot for the whole **transaction**; fails on concurrent write conflicts (`40001`) |
| **Serializable** | Prevented | Prevented | Prevented | Uses Serializable Snapshot Isolation (SSI); you must retry on a serialization error |

```mermaid
flowchart LR
    Tx1["TX 100: UPDATE balance = 500"] --> Old["Tuple v1 (xmin=80, xmax=100 -> Dead after commit)"]
    Tx1 --> New["Tuple v2 (xmin=100, xmax=NULL -> Visible to new TX)"]
    Old -->|Reclaimed later| Vacuum["Autovacuum Cleans Dead Tuples"]
```

## Inside PostgreSQL MVCC & `VACUUM`

PostgreSQL does not overwrite rows in place. Instead, it stamps each physical row version (a tuple) with two IDs. `xmin` is the ID of the transaction that created it. `xmax` is the ID of the transaction that deleted or updated it. So an `UPDATE` does two things. It marks the old tuple with `xmax = current_txid`, and it writes a brand-new tuple!

- **Why `VACUUM` matters**: Without **Autovacuum**, dead tuple versions pile up. We call this "table bloat". It slows down sequential scans. It also puts you at risk of transaction ID wraparound.
- **Avoid Lost Updates in `Read Committed`**: Never read `balance` in Java, add `$10`, and then run `UPDATE SET balance = :newVal`. Two transactions can do this at the same time, and one update gets lost. Use atomic SQL (`SET balance = balance + 10`) or `SELECT ... FOR UPDATE` instead!

```sql
BEGIN;
SELECT balance_cents FROM accounts WHERE account_id = $1 FOR UPDATE;
-- Safe row-level exclusive lock until COMMIT
UPDATE accounts SET balance_cents = balance_cents - 5000
WHERE account_id = $1 AND balance_cents >= 5000;
COMMIT;
```

## Recommended Sources

- [PostgreSQL Official Docs — Concurrency Control (MVCC)](https://www.postgresql.org/docs/current/mvcc.html)
- [CMU 15-445/645 — Database Systems (Andy Pavlo)](https://15445.courses.cs.cmu.edu/)
