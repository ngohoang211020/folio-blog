---
title: Explain transaction isolation levels and the anomalies each prevents.
topic: database
kind: concept
difficulty: hard
tags: [transactions, isolation, mvcc, anomalies, write-skew, postgres, mysql]
order: 20
spokenAnswer: >-
  The SQL standard defines four levels, based on which anomalies they allow. Read uncommitted allows dirty reads. That
  means seeing data another transaction has not committed yet. Read committed is the Postgres and Oracle default. It
  only shows committed data. But each statement takes a fresh snapshot. So reading the same row twice can give two
  values, which is a non-repeatable read. And running a query again can return new rows, which is a phantom.
  Repeatable read is the InnoDB default. It keeps one snapshot for the whole transaction. In Postgres, that is real
  snapshot isolation. It also prevents phantoms, and it turns a concurrent update of the same row into a serialization
  error. In InnoDB, plain selects read the snapshot. But locking reads and updates see the latest version and take gap
  locks. What snapshot isolation still allows is write skew. The classic example is two doctors. Each one checks that
  someone else is on call, and both go off call. Serializable prevents everything. Postgres builds it with serializable
  snapshot isolation. It detects dangerous patterns and aborts one transaction with SQL state 40001. So the app must
  retry the whole transaction. In practice, the anomaly I hit most is the lost update, from read, modify, write in app
  code. I fix it with an atomic update statement, select for update, or a version column. I do not raise the isolation
  level for everything.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Isolation defines **what a transaction can see of other transactions running at the same time**. The four ANSI levels are Read Uncommitted, Read Committed, Repeatable Read, and Serializable. Each is defined by which **anomalies** it forbids. But real databases build them with **MVCC snapshots and locks**. So the same name behaves differently in PostgreSQL, MySQL, and Oracle. Know the anomalies. Know your database's default. And fix specific races (lost update, write skew) with targeted techniques, instead of turning up the global level.

## The anomalies

| Anomaly | What happens | Example |
|---|---|---|
| Dirty read | you read another tx's uncommitted write | you see a balance that is later rolled back |
| Non-repeatable read | the same row, read twice, gives different values | the price changes between validation and charge |
| Phantom | the same predicate query returns different rows | `count(*) where room=7` changes in the middle of the tx |
| Read skew | you see parts of two different states | a transfer looks half-applied across two reads |
| Lost update | two read-modify-write cycles, one overwrites the other | two clerks both add 10 to stock, the result is +10 |
| Write skew | two txs read overlapping data, write different rows, and break an invariant | both doctors go off call |

## Standard definition vs real behavior

| Level | Dirty read | Non-repeatable | Phantom | Lost update | Write skew |
|---|---|---|---|---|---|
| Read Uncommitted (standard) | possible | possible | possible | possible | possible |
| Read Committed | prevented | possible | possible | possible | possible |
| Repeatable Read (standard) | prevented | prevented | possible | prevented | possible |
| PostgreSQL Repeatable Read (snapshot isolation) | prevented | prevented | prevented | prevented (error) | **possible** |
| InnoDB Repeatable Read | prevented | prevented for plain reads | prevented for plain reads; locking reads use next-key locks | **possible** | possible |
| Serializable | prevented | prevented | prevented | prevented | prevented |

Notes on real engines:

- **PostgreSQL** has three distinct behaviors. Read Uncommitted is treated as Read Committed. Repeatable Read is snapshot isolation. Say you try to update a row that another transaction changed and committed after your snapshot. You get `ERROR: could not serialize access due to concurrent update` (SQLSTATE `40001`). Serializable is **SSI** (serializable snapshot isolation, since 9.1). It tracks read/write dependencies and aborts one transaction when a dangerous cycle could form.
- **MySQL InnoDB** Repeatable Read (the default): plain `SELECT`s read a consistent snapshot, created at the first read. But `UPDATE`, `DELETE`, and `SELECT ... FOR UPDATE` work on the **latest committed** version. They take **next-key locks** (row + gap) to block phantom inserts. So a transaction can `SELECT` a value from its snapshot, then run `UPDATE ... SET x = x + 1` on the current value. This means lost updates from application read-modify-write are not detected. InnoDB Serializable quietly turns plain selects into shared-locking reads when autocommit is off.
- **Oracle** offers Read Committed (the default) and "Serializable". But that "Serializable" is really snapshot isolation, and it allows write skew.
- **SQL Server** defaults to locking Read Committed. `READ_COMMITTED_SNAPSHOT` switches it to MVCC, and `SNAPSHOT` is snapshot isolation.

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

- **PostgreSQL** stores row versions in the heap, with `xmin`/`xmax` transaction ids. A snapshot is the set of transactions you can see. `VACUUM` removes dead versions later. That is why long-running transactions cause **bloat**: they keep old versions alive.
- **InnoDB** updates rows in place and keeps old versions in **undo logs**. Snapshot reads rebuild older versions from them. Long transactions grow the history list and slow down purge.
- In both, **readers don't block writers, and writers don't block readers**. Writers still block other writers on the same row.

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

Here are the fixes, roughly in order of preference:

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

Neither transaction wrote a row the other wrote. So snapshot isolation sees no conflict. The fixes:

1. Run this transaction at **SERIALIZABLE**, with a retry loop. Postgres SSI aborts one of them with `40001`.
2. **Materialize the conflict**: lock a common parent row with `SELECT ... FROM shift WHERE id = 42 FOR UPDATE`. Now both transactions line up on that row.
3. Enforce the invariant with a **constraint** where you can (a unique partial index, or an exclusion constraint for overlapping bookings).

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

The retry must wrap the **whole** transaction (outside the `@Transactional` boundary). And the work must be safe to repeat.

## Choosing a level

| Situation | Choice |
|---|---|
| Typical OLTP service | the database default (Read Committed on PG) + atomic updates / locks / versions where needed |
| A report that needs a consistent view across many queries | Repeatable Read, read-only transaction |
| Complex invariants across rows, low to moderate contention | Serializable + retries |
| Hot rows with high contention | don't raise the level; redesign (atomic update, queue, single writer) |

Higher levels mean more aborts or more locking. Under SSI, the abort rate rises with contention. And long transactions make everything worse.

## Production story

A booking system let people double-book a meeting room about once a week. At Read Committed, the code ran `select count(*) from booking where room = ? and overlaps(...)` and then inserted. Two requests a few milliseconds apart both saw zero. Someone proposed moving the whole app to Serializable. Instead, we used a PostgreSQL **exclusion constraint** (`EXCLUDE USING gist (room_id WITH =, period WITH &&)`). With it, the database rejects the overlapping insert at any isolation level. We mapped the violation to a 409. Double bookings went to zero, with no throughput cost.

## Common follow-ups

- **"What's Spring's default isolation?"** `Isolation.DEFAULT`, which means the database or driver default.
- **"Does Repeatable Read prevent phantoms?"** Per the standard, no. In Postgres, yes (snapshot). In InnoDB, yes for snapshot reads, and for locking reads through gap locks.
- **"Why are long transactions bad under MVCC?"** They pin old row versions (bloat, slower vacuum or purge). They hold locks. And they raise conflict rates.
- **"Read Committed and `UPDATE ... WHERE`?"** In Postgres, if the row changed at the same time, the update waits. Then it checks the `WHERE` again against the new version. That is why atomic conditional updates are safe at Read Committed.
- **"Isolation in distributed systems?"** There is no shared isolation across services. Use sagas, idempotency, and compensations.

## Pitfalls

- Assuming "Repeatable Read" means the same thing on every database.
- Read-modify-write in Java with no lock, version, or atomic statement.
- Using Serializable without a retry loop around the whole transaction.
- Retrying only the failing statement instead of the whole transaction.
- Long transactions (or idle-in-transaction connections) that hold snapshots for minutes.
- Raising isolation for everything to fix one race.
