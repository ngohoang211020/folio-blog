---
title: How do you run database schema migrations with zero downtime?
topic: devops
kind: concept
difficulty: hard
tags: [flyway, migrations, expand-contract, postgres, mysql, rolling-deploy, ddl-locks]
order: 40
spokenAnswer: >-
  The key fact is that during a rolling deploy the old and new versions of the service run at the same time against the
  same database, and I may need to roll back the code. So every schema change must be compatible with both the current
  and the next version. I use expand and contract. Take renaming a column. First I expand, adding the new column as
  nullable, and the new code writes both columns and reads the new one with a fallback. Then I backfill old rows in small
  batches with pauses, watching replication lag. Once every instance runs the new version, the next release reads and
  writes only the new column, and only in a later release do I contract and drop the old one. The second half is locking.
  In Postgres almost every ALTER TABLE needs an exclusive lock, even if only for milliseconds, and if it waits behind a
  long running transaction, every query queues behind it and the site goes down. So I set a short lock timeout and retry,
  create indexes concurrently, add foreign keys and check constraints as not valid and validate them separately, and
  avoid anything that rewrites the table, like changing a column type. In MySQL I use instant or in place online DDL, or
  gh-ost for big tables. Migrations are versioned with Flyway, reviewed like code, run as a separate step before the
  rollout, and rehearsed on a production-sized copy.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Zero-downtime migrations rest on two rules. **Compatibility**: during a rolling deploy (and a possible rollback) old and new code run concurrently, so each schema version must work with **two** application versions; achieve that with **expand → migrate → contract** spread over several releases. **Lock safety**: DDL takes locks, and on a busy table even a brief exclusive lock can stall all traffic; use `lock_timeout` with retries, concurrent/online operations, `NOT VALID` constraints and batched backfills. Treat migrations as code: versioned (Flyway/Liquibase), reviewed, rehearsed on production-sized data, and run as a separate deployment step.

## Why naive migrations cause downtime

```mermaid
sequenceDiagram
    participant Old as App v1 pods
    participant DB as Database
    participant New as App v2 pods
    Note over DB: Migration V2 renames name to full_name
    DB->>DB: ALTER TABLE customer RENAME COLUMN name TO full_name
    Old->>DB: SELECT name FROM customer
    DB-->>Old: ERROR column "name" does not exist
    New->>DB: SELECT full_name FROM customer
    DB-->>New: OK
    Note over Old,New: Until rollout finishes, v1 pods fail. Rolling back v2 fails too.
```

Two independent failure modes:

1. **Incompatibility**: the schema changes in a way the other running version cannot handle (rename, drop, new `NOT NULL` column without default, changed type or semantics).
2. **Locking**: in PostgreSQL most `ALTER TABLE` forms take an `ACCESS EXCLUSIVE` lock. If a long-running query or transaction holds even a shared lock, the DDL **waits**, and every new query on that table **queues behind the waiting DDL**. A metadata change that would take 5 ms causes a multi-minute outage. MySQL has the same issue with metadata locks.

## Expand and contract: renaming `name` to `full_name`

| Release | Schema change | Application behaviour | Rollback safe? |
|---|---|---|---|
| R1 expand | `ADD COLUMN full_name text` (nullable) | write **both**, read `full_name` falling back to `name` | yes, v0 ignores new column |
| R1 migrate | backfill `full_name = name` in batches | unchanged | yes |
| R2 | optionally enforce `NOT NULL` safely | read and write only `full_name`; stop writing `name` | yes, `name` still exists (but stale; keep dual-write one more release if rollback matters) |
| R3 contract | `DROP COLUMN name` | nothing references `name` | — |

```java
@Entity
@Table(name = "customer")
class Customer {
    @Id Long id;

    @Deprecated                       // R1: still written for old pods and rollback
    @Column(name = "name")
    private String legacyName;

    @Column(name = "full_name")
    private String fullName;

    public String getFullName() {
        return fullName != null ? fullName : legacyName;   // fallback until backfill completes
    }

    public void setFullName(String value) {
        this.fullName = value;
        this.legacyName = value;      // dual write in R1, removed in R2/R3
    }
}
```

The same pattern covers splitting a table, changing a column type (add new typed column, dual write, backfill, switch, drop), and moving data between services.

## Lock-safe DDL in PostgreSQL

```sql
-- Always fail fast instead of queuing traffic behind the DDL; retry from the migration runner
SET lock_timeout = '3s';
SET statement_timeout = '15min';

-- Adding a column: metadata-only, even with a constant default (PG 11+)
ALTER TABLE orders ADD COLUMN channel text DEFAULT 'web';

-- Index without blocking writes (cannot run inside a transaction block)
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_orders_customer ON orders (customer_id);
-- If it fails it leaves an INVALID index: drop it and retry

-- Foreign key: brief lock to add, long validation with a weak lock
ALTER TABLE orders ADD CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customer (id) NOT VALID;
ALTER TABLE orders VALIDATE CONSTRAINT fk_orders_customer;   -- SHARE UPDATE EXCLUSIVE, reads/writes continue

-- NOT NULL without a long exclusive scan (PG 12+ uses the validated CHECK as proof)
ALTER TABLE customer ADD CONSTRAINT full_name_not_null CHECK (full_name IS NOT NULL) NOT VALID;
ALTER TABLE customer VALIDATE CONSTRAINT full_name_not_null;
ALTER TABLE customer ALTER COLUMN full_name SET NOT NULL;     -- quick, no full scan
ALTER TABLE customer DROP CONSTRAINT full_name_not_null;

-- Unique constraint: build the index concurrently, then attach it
CREATE UNIQUE INDEX CONCURRENTLY uq_customer_email ON customer (email);
ALTER TABLE customer ADD CONSTRAINT uq_customer_email UNIQUE USING INDEX uq_customer_email;
```

| Operation | Risk | Safe approach |
|---|---|---|
| `ADD COLUMN` nullable or with constant default | low (PG 11+) | fine, still use `lock_timeout` |
| `ADD COLUMN ... DEFAULT now()` / volatile default | table rewrite | add nullable, backfill, then set default |
| `ALTER COLUMN TYPE` (most changes) | full rewrite under exclusive lock | new column + dual write + backfill |
| `CREATE INDEX` | blocks writes for the build duration | `CONCURRENTLY` |
| `ADD FOREIGN KEY` / `CHECK` | full validation under lock | `NOT VALID` then `VALIDATE` |
| `SET NOT NULL` | full scan under exclusive lock | validated `CHECK` first (PG 12+) |
| `RENAME` / `DROP COLUMN` | breaks old code | expand-contract; drop in a later release |
| Adding enum value | fine in PG 12+ inside a tx, but old code may not handle it | deploy readers first |

**MySQL**: `ALGORITHM=INSTANT` (8.0+) for adding columns and some other metadata changes; `ALGORITHM=INPLACE, LOCK=NONE` for many index operations; for big tables or anything else, **gh-ost** (binlog-based, throttles on replica lag) or **pt-online-schema-change** (trigger-based). Always set `lock_wait_timeout` low for DDL sessions.

## Backfills done safely

```java
@Component
class FullNameBackfill {
    private final JdbcTemplate jdbc;
    FullNameBackfill(JdbcTemplate jdbc) { this.jdbc = jdbc; }

    void run() throws InterruptedException {
        long lastId = 0;
        while (true) {
            // Small batches keyed by PK: short transactions, short row locks, bounded WAL bursts
            Long maxId = jdbc.queryForObject("""
                    WITH batch AS (
                        SELECT id FROM customer
                        WHERE id > ? AND full_name IS NULL
                        ORDER BY id LIMIT 1000
                    ), updated AS (
                        UPDATE customer c SET full_name = c.name
                        FROM batch WHERE c.id = batch.id
                        RETURNING c.id
                    )
                    SELECT max(id) FROM updated
                    """, Long.class, lastId);
            if (maxId == null) break;
            lastId = maxId;
            Thread.sleep(50);   // leave headroom; also check replica lag and back off if high
        }
    }
}
```

Run it as a background job or one-off task, not inside the Flyway migration; it is idempotent (`full_name IS NULL`) and resumable (keyset on `id`). Monitor replication lag, WAL volume and autovacuum while it runs.

## Running migrations in the pipeline

```mermaid
flowchart LR
    A["PR: migration + code reviewed"] --> B["CI: apply to fresh DB, run tests, lint DDL"]
    B --> C["Rehearse on prod-sized snapshot, measure locks and duration"]
    C --> D["Deploy step 1: run Flyway as a Job"]
    D --> E["Deploy step 2: rolling update of pods"]
    E --> F["Later release: contract migration"]
```

- Run Flyway as a **Kubernetes Job or pipeline step** before the rollout, rather than at every pod's startup (`spring.flyway.enabled=false` in the app), so long migrations don't fail readiness probes and only one runner executes. Flyway's own locking prevents concurrent runs, but startup-time migrations still couple deploy health to DDL duration.
- Mark `CONCURRENTLY` migrations non-transactional (Flyway script config `executeInTransaction=false`, Liquibase `runInTransaction="false"`).
- Keep `spring.jpa.hibernate.ddl-auto=validate` (or `none`); never let Hibernate alter production schemas.
- Lint migrations in CI (tools like squawk for Postgres flag unsafe DDL).
- Prefer **forward fixes** over down-migrations; expand-contract keeps the previous app version working, which is what makes code rollback safe.

## Production story

A routine migration added a foreign key on a 400-million-row `order_line` table. In staging it took seconds; in production the `ALTER TABLE` waited behind a 20-minute analytics query on a replica-less primary, and while waiting it held its place in the lock queue, so every insert into `order_line` queued too. Checkout was down for 7 minutes until someone cancelled the analytics query. Afterwards we made `lock_timeout = '3s'` mandatory in every migration (enforced by a CI lint), split constraint additions into `NOT VALID` plus `VALIDATE`, moved analytics to a replica, and added a pre-deploy check that aborts if any transaction older than 5 minutes is running.

## Common follow-ups

- **"How do you roll back a migration?"** Usually you don't; you roll back the code, which works because the schema is backward compatible. Destructive steps happen only in the contract phase, after confidence.
- **"What about blue-green deployments?"** Same rule: both colours share the database, so schema must support both.
- **"Large data migrations between tables?"** Dual write or CDC (Debezium) into the new table, backfill, verify with checksums/counts, switch reads, then stop writes to the old one.
- **"How do you change a primary key type from int to bigint?"** New `bigint` column, trigger or dual write to sync, backfill, build unique index concurrently, swap in a short transaction with `lock_timeout`, update referencing FKs the same way. Plan it long before you hit 2^31.

## Pitfalls

- Renaming or dropping columns in the same release that stops using them.
- DDL without `lock_timeout` on hot tables.
- `CREATE INDEX` without `CONCURRENTLY`, or a failed concurrent build leaving an invalid index.
- Backfilling millions of rows in one transaction (locks, bloat, replica lag).
- Running heavy migrations at application startup behind readiness probes.
- Testing migrations only on small datasets.
