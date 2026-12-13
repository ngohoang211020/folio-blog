---
title: Optimistic vs pessimistic locking — when do you use each? (e.g. preventing overselling)
topic: database
kind: concept
difficulty: medium
tags: [locking, concurrency, inventory, jpa, version, select-for-update, redis]
order: 50
spokenAnswer: >-
  Both protect a read, modify, write cycle from concurrent changes, they just bet differently on contention. Optimistic
  locking assumes conflicts are rare. I read the row with a version number, and the update says where id equals x and
  version equals the old version, incrementing it. If zero rows are affected, someone else won, so I retry or return a
  409 to the client. Nothing is locked while the user thinks or while my code runs, so it scales well and works even
  across requests, and in JPA it is just a Version field. Pessimistic locking assumes conflicts are likely. SELECT FOR
  UPDATE locks the row until commit, so others wait instead of failing. That is better when contention is high and a
  retry would redo expensive work, but it costs throughput, needs short transactions and lock timeouts, and can deadlock
  if rows are locked in different orders. For inventory and overselling I usually skip both and use a conditional
  atomic update, update stock set quantity equals quantity minus n where sku equals x and quantity is at least n, then
  check the affected row count. It is one round trip and it can never go negative. For a flash sale where a single SKU
  gets thousands of hits per second, the row itself becomes the bottleneck, so I gate with an atomic decrement in Redis
  or a Lua script, create orders asynchronously through a queue, and reconcile with the database as the source of truth.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Both techniques prevent **lost updates** in read-modify-write flows. **Optimistic** = no lock, detect conflicts at write time with a version check, retry or return 409; best for low contention and long "think time" (forms, APIs). **Pessimistic** = lock the row up front (`SELECT ... FOR UPDATE`), others wait; best for short, high-contention critical sections where retries are expensive. For counters like inventory, the best answer is often **neither**: a single **atomic conditional `UPDATE`** that the database serializes on the row, with a Redis gate in front for extreme hot spots.

## The problem both solve

```mermaid
sequenceDiagram
    participant A as Request A
    participant DB as inventory(sku=X, qty=1)
    participant B as Request B
    A->>DB: SELECT qty -> 1
    B->>DB: SELECT qty -> 1
    A->>DB: UPDATE qty = 0, create order
    B->>DB: UPDATE qty = 0, create order
    Note over A,B: 2 orders, 1 item: oversold
```

## Optimistic locking

```sql
-- read
SELECT id, qty, version FROM inventory WHERE sku = 'X';          -- qty=1, version=7
-- write, only if nobody changed it
UPDATE inventory SET qty = 0, version = 8 WHERE sku = 'X' AND version = 7;
-- affected rows: 1 = success, 0 = conflict
```

JPA does this automatically with `@Version` (numeric or timestamp; prefer numeric). Hibernate adds `AND version = ?` to every update and delete of the entity and throws `OptimisticLockException`, which Spring translates into `ObjectOptimisticLockingFailureException`.

```java
@Entity
class Inventory {
    @Id String sku;
    int qty;
    @Version long version;

    void reserve(int n) {
        if (qty < n) throw new OutOfStockException(sku);
        qty -= n;
    }
}

@Service
class ReservationService {
    private final InventoryRepository repo;
    ReservationService(InventoryRepository repo) { this.repo = repo; }

    // Retry must wrap the whole transaction, so keep it on a separate bean:
    // ReservationFacade (@Retryable) -> ReservationService (@Transactional)
    @Transactional
    public void reserve(String sku, int n) {
        repo.findById(sku).orElseThrow().reserve(n);   // version checked at flush/commit
    }
}

@Component
class ReservationFacade {
    private final ReservationService service;
    ReservationFacade(ReservationService service) { this.service = service; }

    @Retryable(retryFor = ObjectOptimisticLockingFailureException.class,
               maxAttempts = 3, backoff = @Backoff(delay = 20, multiplier = 2, random = true))
    public void reserve(String sku, int n) {
        service.reserve(sku, n);                        // new transaction per attempt
    }
}
```

**Across HTTP requests**: send the version to the client as an `ETag`; the client sends `If-Match` on update; mismatch returns **412 Precondition Failed** (or 409). This prevents two users editing the same document from silently overwriting each other, something pessimistic locks cannot do because you can't hold a DB lock while a human edits a form.

## Pessimistic locking

```sql
BEGIN;
SELECT qty FROM inventory WHERE sku = 'X' FOR UPDATE;    -- others block here
UPDATE inventory SET qty = qty - 1 WHERE sku = 'X';
INSERT INTO orders ...;
COMMIT;                                                  -- lock released
```

```java
interface InventoryRepository extends JpaRepository<Inventory, String> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @QueryHints(@QueryHint(name = "jakarta.persistence.lock.timeout", value = "2000"))  // ms
    @Query("select i from Inventory i where i.sku = :sku")
    Optional<Inventory> lockBySku(@Param("sku") String sku);
}
```

Variants worth knowing:

| Clause | Behaviour | Use |
|---|---|---|
| `FOR UPDATE` | exclusive row lock, others wait | classic critical section |
| `FOR UPDATE NOWAIT` | fail immediately if locked | interactive paths, fail fast |
| `FOR UPDATE SKIP LOCKED` | skip locked rows | **job queues**: many workers claim different rows |
| `FOR SHARE` | shared lock, blocks writers | protect a parent row while inserting children |
| `FOR NO KEY UPDATE` (Postgres) | weaker lock, doesn't block FK checks | updates not touching keys |

Rules: keep the transaction tiny, set a lock timeout (`lock_timeout` in Postgres, `innodb_lock_wait_timeout` default 50 s in MySQL is far too long for web requests), lock multiple rows in a consistent order (sort by id) to avoid deadlocks, and never do remote calls while holding the lock.

## Atomic conditional update: the inventory answer

```sql
UPDATE inventory
SET qty = qty - :n
WHERE sku = :sku AND qty >= :n;     -- 1 row = reserved, 0 rows = out of stock
```

```java
interface InventoryRepository extends JpaRepository<Inventory, String> {
    @Modifying
    @Query("update Inventory i set i.qty = i.qty - :n where i.sku = :sku and i.qty >= :n")
    int tryReserve(@Param("sku") String sku, @Param("n") int n);
}

@Transactional
public OrderId placeOrder(PlaceOrder cmd) {
    if (inventory.tryReserve(cmd.sku(), cmd.qty()) == 0) {
        throw new OutOfStockException(cmd.sku());
    }
    return orders.save(Order.from(cmd)).getId();   // same tx: both or neither
}
```

Why it works: the database takes the row lock for the update; a concurrent update waits, then **re-evaluates the `WHERE`** against the committed new value (Postgres Read Committed and InnoDB both behave this way for updates). Add `CHECK (qty >= 0)` as a final safety net. One round trip, no retry loop, no version column needed.

## Comparison

| | Optimistic | Pessimistic | Atomic conditional update |
|---|---|---|---|
| Mechanism | version column check | row lock until commit | single `UPDATE ... WHERE` |
| Best contention level | low | medium-high | any, until one row is the bottleneck |
| Failure mode | conflict exceptions, retries, 409 | waiting, lock timeouts, deadlocks | 0 rows affected |
| Holds locks across user think time | no (works across requests) | no, impossible | no |
| Complex business rules in Java | yes | yes | limited to what SQL can express |
| Throughput on a hot row | collapses (retry storms) | serialized | serialized but shortest lock time |

## Flash sales: when one row is the bottleneck

Even with atomic updates, a single row can sustain only so many serialized updates per second (each waits for the previous commit and its WAL flush; low thousands per second at best). For a 10,000-requests-per-second drop on one SKU:

1. **Gate in Redis**: `DECRBY stock:sku n`, or a Lua script that checks and decrements atomically; reject when negative (and `INCRBY` back).
2. Winners get a reservation token; **order creation goes through a queue** (Kafka) at a pace the database handles.
3. The database remains the source of truth with the atomic update and constraint; a **reconciliation** job fixes drift (Redis failover, timeouts, abandoned reservations with TTL).
4. Alternatively, **shard the counter**: split stock into N rows (buckets) and decrement a random bucket.

## Production story

A ticketing service used `@Version` optimistic locking on the `event` row for seat counts. Fine for normal days; on a popular concert on-sale, 90% of transactions failed with optimistic lock exceptions, retries tripled load, and the database hit 100% CPU while selling slower than before. We replaced it with the atomic conditional update (no retries needed), moved the counter for "hot" events into Redis with a Lua check-and-decrement gate, and pushed confirmed reservations through Kafka. Overselling remained zero, the on-sale completed in minutes instead of timing out, and the version column stayed for the low-contention admin edits where it belongs.

## Common follow-ups

- **"Which isolation level do these need?"** All work at Read Committed. Optimistic locking makes Repeatable Read unnecessary for the protected rows.
- **"Does `@Version` work with bulk JPQL updates?"** No, bulk updates bypass it; increment the version manually in the query.
- **"`OPTIMISTIC_FORCE_INCREMENT`?"** Bumps the version of an aggregate root even if only a child changed, protecting the whole aggregate.
- **"Distributed lock instead?"** Redis/ZooKeeper locks add latency and failure modes (lease expiry, GC pauses). Prefer the database's own guarantees or fencing tokens.
- **"How do you avoid retry storms?"** Few attempts, exponential backoff with jitter, and switch to pessimistic or atomic updates when the conflict rate is high.

## Pitfalls

- Read-modify-write in Java without any locking strategy.
- Retrying inside the same transaction (the persistence context is stale and the tx may be rollback-only).
- `FOR UPDATE` without a lock timeout, or with remote calls inside the transaction.
- Locking rows in inconsistent order across code paths (deadlocks).
- Using optimistic locking on a hot counter.
- Forgetting that bulk updates don't check `@Version`.
