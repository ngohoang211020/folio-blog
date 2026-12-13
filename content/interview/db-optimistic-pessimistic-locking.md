---
title: Optimistic vs pessimistic locking — when do you use each? (e.g. preventing overselling)
topic: database
kind: concept
difficulty: medium
tags: [locking, concurrency, inventory]
order: 50
spokenAnswer: >-
  Optimistic locking assumes conflicts are rare: I read a row with its version, and the update includes where version
  equals the old version. If zero rows are updated, someone else changed it, so I retry or return a conflict. It has no
  locks held, so it scales well for low contention, and JPA supports it with the Version annotation. Pessimistic locking
  uses SELECT FOR UPDATE to lock the row for the rest of the transaction, which is better when contention is high and
  retries would be wasteful, but it reduces throughput and risks deadlocks. For inventory, the simplest robust approach is
  a conditional atomic update: update stock set quantity equals quantity minus one where id equals x and quantity
  greater than zero, and check the affected row count. For extreme hot items like flash sales, I'd move the counter to
  Redis with an atomic decrement or a Lua script, and reconcile with the database asynchronously.
createdAt: 2026-12-13T00:00:00.000Z
---

| | Optimistic | Pessimistic |
|---|---|---|
| Mechanism | `version` column, check on write | `SELECT … FOR UPDATE` |
| Contention | low | high |
| Failure mode | retries / 409 Conflict | waiting, deadlocks, lock timeouts |
| Holds locks | no | for tx duration |

```sql
-- Overselling guard: atomic conditional update
UPDATE inventory SET qty = qty - :n
WHERE sku = :sku AND qty >= :n;      -- affected rows = 0 → out of stock
```

```java
@Entity class Product { @Version private long version; }

@Retryable(retryFor = ObjectOptimisticLockingFailureException.class, maxAttempts = 3,
           backoff = @Backoff(delay = 50, multiplier = 2, random = true))
@Transactional
public void reserve(String sku, int n) { ... }
```

**Flash sale scale:** Redis `DECRBY` / Lua script as gate → async order creation via queue → DB as source of truth with reconciliation.
