---
title: Explain transaction isolation levels and the anomalies each prevents.
topic: database
kind: concept
difficulty: hard
tags: [transactions, isolation, mvcc, anomalies, write-skew, postgres, mysql]
order: 20
spokenAnswer: >-
  The SQL standard defines four levels by which anomalies they allow. Read uncommitted allows dirty reads, seeing data
  another transaction has not committed. Read committed, the Postgres and Oracle default, only shows committed data, but
  each statement takes a fresh snapshot, so reading the same row twice can give different values, a non-repeatable read,
  and a re-run query can return new rows, a phantom. Repeatable read, the InnoDB default, keeps one snapshot for the whole
  transaction. In Postgres that is real snapshot isolation, which also prevents phantoms and turns a concurrent update of
  the same row into a serialization error. In InnoDB, plain selects read the snapshot but locking reads and updates see
  the latest version and take gap locks. What snapshot isolation still allows is write skew. The classic example is two
  doctors who each check that someone else is on call and both go off call. Serializable prevents everything; Postgres
  implements it with serializable snapshot isolation, which detects dangerous patterns and aborts one transaction with
  SQL state 40001, so the application must retry the whole transaction. In practice the anomaly I hit most is the lost
  update from read, modify, write in application code, and I fix it with an atomic update statement, SELECT FOR UPDATE or
  a version column, rather than raising the isolation level globally.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Isolation defines **what a transaction can observe of other concurrent transactions**. The four ANSI levels (Read Uncommitted, Read Committed, Repeatable Read, Serializable) are defined by which **anomalies** they forbid, but real databases implement them with **MVCC snapshots and locks**, so the same name behaves differently in PostgreSQL, MySQL and Oracle. Know the anomalies, know your database's default, and fix specific races (lost update, write skew) with targeted techniques instead of cranking the global level.

## The anomalies

| Anomaly | What happens | Example |
|---|---|---|
| Dirty read | read another tx's uncommitted write | see a balance that is later rolled back |
| Non-repeatable read | same row read twice gives different values | price changes between validation and charge |
| Phantom | same predicate query returns different rows | `count(*) where room=7` changes mid-tx |
| Read skew | see parts of two different states | transfer half-applied across two reads |
| Lost update | two read-modify-write cycles, one overwrites the other | two clerks both add 10 to stock, result +10 |
| Write skew | two txs read overlapping data, write disjoint rows, invariant broken | both doctors go off call |

## Standard definition vs real behaviour

| Level | Dirty read | Non-repeatable | Phantom | Lost update | Write skew |
|---|---|---|---|---|---|
| Read Uncommitted (standard) | possible | possible | possible | possible | possible |
| Read Committed | prevented | possible | possible | possible | possible |
| Repeatable Read (standard) | prevented | prevented | possible | prevented | possible |
| PostgreSQL Repeatable Read (snapshot isolation) | prevented | prevented | prevented | prevented (error) | **possible** |
| InnoDB Repeatable Read | prevented | prevented for plain reads | prevented for plain reads; locking reads use next-key locks | **possible** | possible |
| Serializable | prevented | prevented | prevented | prevented | prevented |

Notes on real engines:

- **PostgreSQL** has three distinct behaviours: Read Uncommitted is treated as Read Committed. Repeatable Read is snapshot isolation: if you try to update a row that a concurrent transaction changed and committed after your snapshot, you get `ERROR: could not serialize access due to concurrent update` (SQLSTATE `40001`). Serializable is **SSI** (serializable snapshot isolation, since 9.1): it tracks read/write dependencies and aborts one transaction when a dangerous cycle could form.
- **MySQL InnoDB** Repeatable Read (the default): plain `SELECT`s read a consistent snapshot created at the first read. But `UPDATE`, `DELETE` and `SELECT ... FOR UPDATE` operate on the **latest committed** version and take **next-key locks** (row + gap) to block phantom inserts. So a transaction can `SELECT` a value from its snapshot, then `UPDATE ... SET x = x + 1` based on the current value, and lost updates via application read-modify-write are not detected. InnoDB Serializable implicitly turns plain selects into shared-locking reads when autocommit is off.
- **Oracle** offers Read Committed (default) and "Serializable", which is actually snapshot isolation and permits write skew.
- **SQL Server** defaults to locking Read Committed; `READ_COMMITTED_SNAPSHOT` switches it to MVCC, and `SNAPSHOT` is snapshot isolation.

## How MVCC makes this cheap

```mermaid
sequenceDiagram
    participant T1 as Tx 1 (REPEATABLE READ)
    participant DB as Row id=1 versions
    participant T2 as Tx 2
    T1->>DB: BEGIN, first read takes snapshot S1
    T1->>DB: SELECT balance -> 100 (version v1)
    T2->>DB: UPDATE balance=70, creates v2
    T2->>DB: COMMIT
    T1->>DB: SELECT balance -> 100 (still v1, per S1)
    T1->>DB: UPDATE balance = balance - 10
    DB-->>T1: Postgres ERROR 40001 (row changed after snapshot)
    Note over T1,DB: InnoDB instead updates v2 to 60 without error
```

- **PostgreSQL** stores row versions in the heap with `xmin`/`xmax` transaction ids; a snapshot is the set of transactions visible to you. `VACUUM` removes dead versions later, which is why long-running transactions cause **bloat**: they keep old versions alive.
- **InnoDB** updates in place and keeps old versions in **undo logs**; snapshot reads reconstruct older versions. Long transactions grow the history list and slow purge.
- In both, **readers don't block writers and writers don't block readers**. Writers still block writers on the same row.

## Fixing the races you actually meet

### Lost update (read-modify-write)

```java
// BROKEN at Read Committed (and at InnoDB Repeatable Read)
@Transactional
public void addStock(long id, int n) {
    Product p = repo.findById(id).orElseThrow();   // reads 10
    p.setStock(p.getStock() + n);                   // concurrent tx also read 10
}                                                    // both write 10 + n
```

Fixes, roughly in order of preference:

```sql
-- 1. Let the database do the arithmetic atomically
UPDATE product SET stock = stock + :n WHERE id = :id;

-- 2. Pessimistic: lock the row for the rest of the transaction
SELECT stock FROM product WHERE id = :id FOR UPDATE;
```

```java
// 3. Optimistic: version check, retry on conflict
@Entity
class Product {
    @Id Long id;
    int stock;
    @Version long version;   // UPDATE ... SET stock=?, version=version+1 WHERE id=? AND version=?
}
```

### Write skew

```sql
-- Invariant: at least one doctor on call for shift 42
-- Tx A and Tx B run concurrently at REPEATABLE READ (snapshot isolation)
SELECT count(*) FROM on_call WHERE shift_id = 42 AND on_call = true;  -- both see 2
UPDATE on_call SET on_call = false WHERE shift_id = 42 AND doctor_id = :me;
COMMIT;  -- both succeed, nobody is on call
```

No row was written by both, so snapshot isolation sees no conflict. Fixes:

1. Run this transaction at **SERIALIZABLE** (Postgres SSI aborts one with `40001`), with a retry loop.
2. **Materialize the conflict**: lock a common parent row, `SELECT ... FROM shift WHERE id = 42 FOR UPDATE`, so both transactions serialize on it.
3. Enforce the invariant with a **constraint** where possible (unique partial index, exclusion constraint for overlapping bookings).

### Retrying serialization failures in Spring

```java
@Component
class Retrying {
    private final TransactionTemplate tx;

    Retrying(PlatformTransactionManager tm) {
        this.tx = new TransactionTemplate(tm);
        this.tx.setIsolationLevel(TransactionDefinition.ISOLATION_SERIALIZABLE);
    }

    <T> T run(Supplier<T> work) {
        for (int attempt = 1; ; attempt++) {
            try {
                return tx.execute(status -> work.get());     // whole tx re-executed
            } catch (ConcurrencyFailureException e) {   // Spring maps 40001 and 40P01 to subclasses of this
                if (attempt == 5) throw e;
                sleepWithJitter(attempt);
            }
        }
    }

    private static void sleepWithJitter(int attempt) {
        try {
            Thread.sleep(ThreadLocalRandom.current().nextLong(5, 20L << attempt));
        } catch (InterruptedException ie) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException(ie);
        }
    }
}
```

The retry must wrap the **whole** transaction (outside the `@Transactional` boundary) and the work must be safe to repeat.

## Choosing a level

| Situation | Choice |
|---|---|
| Typical OLTP service | database default (Read Committed on PG) + atomic updates / locks / versions where needed |
| Report needing a consistent view across many queries | Repeatable Read, read-only transaction |
| Complex invariants across rows, low-moderate contention | Serializable + retries |
| High contention hot rows | don't raise the level; redesign (atomic update, queue, single writer) |

Higher levels mean more aborts or more locking; under SSI the abort rate rises with contention, and long transactions make everything worse.

## Production story

A booking system allowed double-booking a meeting room roughly once a week. The code checked `select count(*) from booking where room = ? and overlaps(...)` and then inserted, at Read Committed. Two requests within a few milliseconds both saw zero. Raising the whole app to Serializable was proposed, but we used a PostgreSQL **exclusion constraint** (`EXCLUDE USING gist (room_id WITH =, period WITH &&)`), which makes the database reject the overlapping insert regardless of isolation, and mapped the violation to a 409. Double bookings went to zero with no throughput cost.

## Common follow-ups

- **"What's Spring's default isolation?"** `Isolation.DEFAULT`, meaning the database/driver default.
- **"Does Repeatable Read prevent phantoms?"** Per the standard, no. In Postgres, yes (snapshot). In InnoDB, yes for snapshot reads and for locking reads via gap locks.
- **"Why are long transactions bad under MVCC?"** They pin old row versions (bloat, slower vacuum or purge), hold locks, and raise conflict rates.
- **"Read Committed and `UPDATE ... WHERE`?"** In Postgres, if the row changed concurrently, the update waits and then re-evaluates the `WHERE` against the new version, which is why atomic conditional updates are safe at Read Committed.
- **"Isolation in distributed systems?"** Across services there is no shared isolation; use sagas, idempotency and compensations.

## Pitfalls

- Assuming "Repeatable Read" means the same thing on every database.
- Read-modify-write in Java with no lock, version or atomic statement.
- Using Serializable without a retry loop around the whole transaction.
- Retrying only the failing statement instead of the transaction.
- Long transactions (or idle-in-transaction connections) holding snapshots for minutes.
- Raising isolation globally to fix one race.
