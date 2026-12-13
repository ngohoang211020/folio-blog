---
title: Explain transaction isolation levels and the anomalies each prevents.
topic: database
kind: concept
difficulty: hard
tags: [transactions, isolation, mvcc]
order: 20
spokenAnswer: >-
  There are four standard levels. Read uncommitted allows dirty reads. Read committed, the Postgres default, prevents
  dirty reads but allows non-repeatable reads, where the same row changes between two reads. Repeatable read, the MySQL
  InnoDB default, gives a stable snapshot, and in practice with MVCC also prevents most phantoms, but still allows write
  skew, for example two doctors both going off call because each saw the other on call. Serializable prevents all of
  these, in Postgres with serializable snapshot isolation which aborts conflicting transactions, so the app must retry.
  The anomaly I see most in real systems is lost update from read-modify-write, which I fix with an atomic update
  statement, SELECT FOR UPDATE, or optimistic locking with a version column.
createdAt: 2026-12-13T00:00:00.000Z
---

| Level | Dirty read | Non-repeatable read | Phantom | Write skew |
|---|---|---|---|---|
| Read Uncommitted | ✗ possible | possible | possible | possible |
| Read Committed (PG default) | ✓ prevented | possible | possible | possible |
| Repeatable Read (MySQL default) | ✓ | ✓ | ✓* (MVCC snapshot; InnoDB gap locks for locking reads) | possible |
| Serializable | ✓ | ✓ | ✓ | ✓ |

## Lost update — the practical one

```sql
-- ❌ read in app, write back → lost update under concurrency
-- ✅ atomic
UPDATE account SET balance = balance - :amt WHERE id = :id AND balance >= :amt;
-- ✅ pessimistic
SELECT * FROM account WHERE id = :id FOR UPDATE;
```

```java
@Entity class Account { @Version long version; }   // ✅ optimistic → OptimisticLockException → retry
```

## MVCC
Readers don't block writers: each tx sees a snapshot (Postgres: xmin/xmax tuples + VACUUM; InnoDB: undo logs). Serializable in Postgres = SSI → `could not serialize access` → **retry with backoff**.
