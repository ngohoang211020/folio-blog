---
title: How do you run database schema migrations with zero downtime?
topic: devops
kind: concept
difficulty: hard
tags: [flyway, migrations, expand-contract]
order: 40
spokenAnswer: >-
  During a rolling deploy the old and new versions run at the same time against the same database, so every migration
  must be compatible with both. I use expand and contract. For renaming a column: first expand, add the new column and have
  the new code write to both and read from the new one with fallback; backfill old rows in small batches; once all
  instances run the new version, switch reads fully; and in a later release, contract by dropping the old column. I also
  avoid locking operations on big tables: in Postgres, create indexes concurrently, add columns without volatile defaults,
  and add constraints as NOT VALID and validate later. In MySQL, use online DDL or tools like gh-ost. Migrations are
  versioned with Flyway, reviewed like code, and tested on a production-sized copy.
createdAt: 2026-12-13T00:00:00.000Z
---

## Expand → migrate → contract (rename `name` → `full_name`)

| Release | Schema | Code |
|---|---|---|
| 1 (expand) | `ADD COLUMN full_name` (nullable) | write both, read `full_name` ?? `name` |
| — | backfill in batches | — |
| 2 | (optional) `NOT NULL` via `NOT VALID` + `VALIDATE` | read/write only `full_name` |
| 3 (contract) | `DROP COLUMN name` | — |

## Postgres lock-safe DDL

```sql
CREATE INDEX CONCURRENTLY idx_orders_customer ON orders(customer_id);   -- not inside a tx
ALTER TABLE orders ADD CONSTRAINT fk_cust FOREIGN KEY (customer_id)
  REFERENCES customers(id) NOT VALID;
ALTER TABLE orders VALIDATE CONSTRAINT fk_cust;                          -- weaker lock
SET lock_timeout = '3s';                                                 -- don't queue behind long tx
```

## Rules
- Never rename/drop in the same release that stops using it.
- Backfills in batches with sleeps; watch replication lag.
- `lock_timeout` + retry so DDL doesn't block all traffic behind it.
- MySQL: `ALGORITHM=INPLACE, LOCK=NONE`, or gh-ost / pt-online-schema-change.
