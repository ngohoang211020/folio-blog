---
title: How do you run database schema migrations with zero downtime?
topic: devops
kind: concept
difficulty: hard
tags: [flyway, migrations, expand-contract, postgres, mysql, rolling-deploy, ddl-locks]
order: 40
spokenAnswer: >-
  The key fact is this. During a rolling deploy, the old and new versions of the service run at the same time against
  the same database. And I may need to roll back the code. So every schema change must work with both the current and
  the next version. I use expand and contract. Take renaming a column. First I expand. I add the new column as nullable.
  The new code writes both columns, and reads the new one with a fallback. Then I backfill old rows in small batches
  with pauses, and I watch replication lag. Once every instance runs the new version, the next release reads and writes
  only the new column. Only in a later release do I contract and drop the old one. The second half is locking. In
  Postgres, almost every ALTER TABLE needs an exclusive lock, even if only for milliseconds. If it waits behind a long
  running transaction, every query queues behind it, and the site goes down. So I set a short lock timeout and retry. I
  create indexes concurrently. I add foreign keys and check constraints as not valid, and validate them separately. And
  I avoid anything that rewrites the table, like changing a column type. In MySQL, I use instant or in place online DDL,
  or gh-ost for big tables. Migrations are versioned with Flyway, reviewed like code, run as a separate step before the
  rollout, and rehearsed on a production sized copy.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Zero-downtime migrations rest on two rules. The first is **compatibility**. During a rolling deploy (and a possible rollback), old and new code run at the same time. So each schema version must work with **two** app versions. You get there with **expand → migrate → contract**, spread over several releases. The second is **lock safety**. DDL takes locks. On a busy table, even a short exclusive lock can stall all traffic. So use `lock_timeout` with retries, concurrent or online operations, `NOT VALID` constraints, and batched backfills. Treat migrations as code. Version them (Flyway/Liquibase), review them, rehearse them on production-sized data, and run them as a separate deployment step.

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

There are two separate ways this goes wrong:

1. **Incompatibility**: the schema changes in a way the other running version can't handle. Examples are a rename, a drop, a new `NOT NULL` column without a default, or a changed type or meaning.
2. **Locking**: in PostgreSQL, most `ALTER TABLE` forms take an `ACCESS EXCLUSIVE` lock. Say a long-running query or transaction holds even a shared lock. The DDL then **waits**. And every new query on that table **queues behind the waiting DDL**. So a metadata change that should take 5 ms causes an outage of several minutes. MySQL has the same problem with metadata locks.

## Expand and contract: renaming `name` to `full_name`

| Release | Schema change | Application behaviour | Rollback safe? |
|---|---|---|---|
| R1 expand | `ADD COLUMN full_name text` (nullable) | write **both**, read `full_name` and fall back to `name` | yes, v0 ignores the new column |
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

The same pattern works for other changes too. You can split a table with it. You can change a column type: add a new typed column, dual write, backfill, switch, then drop. You can also move data between services this way.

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
| `ADD COLUMN` nullable or with constant default | low (PG 11+) | fine, but still use `lock_timeout` |
| `ADD COLUMN ... DEFAULT now()` / volatile default | table rewrite | add nullable, backfill, then set default |
| `ALTER COLUMN TYPE` (most changes) | full rewrite under exclusive lock | new column + dual write + backfill |
| `CREATE INDEX` | blocks writes while the index builds | `CONCURRENTLY` |
| `ADD FOREIGN KEY` / `CHECK` | full validation under lock | `NOT VALID` then `VALIDATE` |
| `SET NOT NULL` | full scan under exclusive lock | validated `CHECK` first (PG 12+) |
| `RENAME` / `DROP COLUMN` | breaks old code | expand-contract; drop in a later release |
| Adding enum value | fine in PG 12+ inside a tx, but old code may not handle it | deploy readers first |

**MySQL**: use `ALGORITHM=INSTANT` (8.0+) to add columns and for some other metadata changes. Use `ALGORITHM=INPLACE, LOCK=NONE` for many index operations. For big tables or anything else, use **gh-ost** (binlog-based, and it slows down when replica lag grows) or **pt-online-schema-change** (trigger-based). Always set a low `lock_wait_timeout` for DDL sessions.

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

Run it as a background job or a one-off task, not inside the Flyway migration. It is idempotent (`full_name IS NULL`), so running it twice is safe. It is also resumable, because it uses a keyset on `id`. While it runs, watch replication lag, WAL volume, and autovacuum.

## Running migrations in the pipeline

```mermaid
flowchart LR
    A["PR: migration + code reviewed"] --> B["CI: apply to fresh DB, run tests, lint DDL"]
    B --> C["Rehearse on prod-sized snapshot, measure locks and duration"]
    C --> D["Deploy step 1: run Flyway as a Job"]
    D --> E["Deploy step 2: rolling update of pods"]
    E --> F["Later release: contract migration"]
```

- Run Flyway as a **Kubernetes Job or pipeline step** before the rollout. Don't run it at every pod's startup (set `spring.flyway.enabled=false` in the app). That way, long migrations don't fail readiness probes, and only one runner executes. Flyway's own locking stops concurrent runs. But startup-time migrations still tie deploy health to how long the DDL takes.
- Mark `CONCURRENTLY` migrations as non-transactional. In Flyway, use the script config `executeInTransaction=false`. In Liquibase, use `runInTransaction="false"`.
- Keep `spring.jpa.hibernate.ddl-auto=validate` (or `none`). Never let Hibernate change production schemas.
- Lint migrations in CI. Tools like squawk for Postgres flag unsafe DDL.
- Prefer **forward fixes** over down-migrations. Expand-contract keeps the previous app version working, and that is what makes a code rollback safe.

## Production story

A routine migration added a foreign key on a `order_line` table with 400 million rows. In staging, it took seconds. In production, the `ALTER TABLE` waited behind a 20-minute analytics query, on a primary with no replica. While it waited, it held its place in the lock queue. So every insert into `order_line` queued too. Checkout was down for 7 minutes, until someone cancelled the analytics query. After that, we made `lock_timeout = '3s'` required in every migration, and a CI lint enforced it. We split constraint additions into `NOT VALID` plus `VALIDATE`. We moved analytics to a replica. And we added a pre-deploy check that stops the deploy if any transaction older than 5 minutes is running.

## Common follow-ups

- **"How do you roll back a migration?"** Usually you don't. You roll back the code, and that works because the schema is backward compatible. Destructive steps only happen in the contract phase, once you are confident.
- **"What about blue-green deployments?"** Same rule. Both colors share the database, so the schema must support both.
- **"Large data migrations between tables?"** Dual write or use CDC (Debezium) into the new table. Backfill. Verify with checksums or counts. Switch reads. Then stop writing to the old one.
- **"How do you change a primary key type from int to bigint?"** Add a new `bigint` column. Use a trigger or dual write to keep it in sync. Backfill. Build a unique index concurrently. Swap in a short transaction with `lock_timeout`. Update the referencing FKs the same way. Plan it long before you hit 2^31.

## Pitfalls

- Renaming or dropping columns in the same release that stops using them.
- DDL without `lock_timeout` on hot tables.
- `CREATE INDEX` without `CONCURRENTLY`, or a failed concurrent build that leaves an invalid index.
- Backfilling millions of rows in one transaction (locks, bloat, replica lag).
- Running heavy migrations at app startup, behind readiness probes.
- Testing migrations only on small datasets.
