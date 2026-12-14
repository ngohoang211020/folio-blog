---
title: Optimistic vs pessimistic locking — when do you use each? (e.g. preventing overselling)
topic: database
kind: concept
difficulty: medium
tags: [locking, concurrency, inventory, jpa, version, select-for-update, redis]
order: 50
spokenAnswer: >-
  Both protect a read, modify, write cycle from changes made at the same time. They just bet differently on
  contention. Optimistic locking assumes conflicts are rare. I read the row with a version number. The update says
  where id equals x and version equals the old version, and it increments the version. If zero rows change, someone
  else won. So I retry, or I return a 409 to the client. Nothing is locked while the user thinks or while my code runs.
  So it scales well, and it even works across requests. In JPA, it is just a Version field. Pessimistic locking
  assumes conflicts are likely. Select for update locks the row until commit. So others wait instead of failing. That
  is better when contention is high and a retry would redo expensive work. But it costs throughput. It needs short
  transactions and lock timeouts. And it can deadlock if rows are locked in different orders. For inventory and
  overselling, I usually skip both. I use a conditional atomic update. Update stock, set quantity to quantity minus n,
  where sku equals x and quantity is at least n. Then I check the affected row count. It is one round trip, and stock
  can never go negative. Now take a flash sale, where one SKU gets thousands of hits per second. The row itself becomes
  the bottleneck. So I gate with an atomic decrement in Redis or a Lua script. I create orders asynchronously through
  a queue. And I reconcile with the database as the source of truth.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Both techniques prevent **lost updates** in read-modify-write flows. **Optimistic** means no lock. You detect conflicts at write time with a version check, then retry or return 409. It is best for low contention and long "think time" (forms, APIs). **Pessimistic** means you lock the row up front (`SELECT ... FOR UPDATE`), and others wait. It is best for short, high-contention critical sections where retries are expensive. For counters like inventory, the best answer is often **neither**. Use a single **atomic conditional `UPDATE`**, which the database serializes on the row. For extreme hot spots, put a Redis gate in front.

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

JPA does this for you with `@Version` (numeric or timestamp; prefer numeric). Hibernate adds `AND version = ?` to every update and delete of the entity. On conflict, it throws `OptimisticLockException`. Spring translates that into `ObjectOptimisticLockingFailureException`.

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

**Across HTTP requests**: send the version to the client as an `ETag`. The client sends `If-Match` on update. On a mismatch, you return **412 Precondition Failed** (or 409). This stops two users who edit the same document from quietly overwriting each other. Pessimistic locks cannot do this, because you can't hold a DB lock while a human edits a form.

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

| Clause | Behavior | Use |
|---|---|---|
| `FOR UPDATE` | exclusive row lock, others wait | the classic critical section |
| `FOR UPDATE NOWAIT` | fails right away if the row is locked | interactive paths, fail fast |
| `FOR UPDATE SKIP LOCKED` | skips locked rows | **job queues**: many workers claim different rows |
| `FOR SHARE` | shared lock, blocks writers | protect a parent row while you insert children |
| `FOR NO KEY UPDATE` (Postgres) | weaker lock, doesn't block FK checks | updates that don't touch keys |

The rules: keep the transaction tiny. Set a lock timeout (`lock_timeout` in Postgres). In MySQL, `innodb_lock_wait_timeout` defaults to 50 s, which is far too long for web requests. Lock multiple rows in a consistent order (sort by id) to avoid deadlocks. And never make remote calls while you hold the lock.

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

Why does it work? The database takes the row lock for the update. A concurrent update waits. Then it **checks the `WHERE` again** against the new committed value. Postgres Read Committed and InnoDB both behave this way for updates. Add `CHECK (qty >= 0)` as a final safety net. You get one round trip, no retry loop, and no version column.

## Comparison

| | Optimistic | Pessimistic | Atomic conditional update |
|---|---|---|---|
| Mechanism | version column check | row lock until commit | a single `UPDATE ... WHERE` |
| Best contention level | low | medium to high | any, until one row is the bottleneck |
| Failure mode | conflict exceptions, retries, 409 | waiting, lock timeouts, deadlocks | 0 rows affected |
| Holds locks across user think time | no (works across requests) | no, impossible | no |
| Complex business rules in Java | yes | yes | limited to what SQL can express |
| Throughput on a hot row | collapses (retry storms) | serialized | serialized, but the shortest lock time |

## Flash sales: when one row is the bottleneck

Even with atomic updates, a single row can handle only so many serialized updates per second. Each one waits for the previous commit and its WAL flush. That is low thousands per second at best. So what about a drop of 10,000 requests per second on one SKU?

1. **Gate in Redis**: use `DECRBY stock:sku n`, or a Lua script that checks and decrements atomically. Reject when the result is negative (and `INCRBY` it back).
2. Winners get a reservation token. **Order creation goes through a queue** (Kafka), at a pace the database can handle.
3. The database stays the source of truth, with the atomic update and the constraint. A **reconciliation** job fixes drift (Redis failover, timeouts, abandoned reservations with a TTL).
4. Another option: **shard the counter**. Split the stock into N rows (buckets), and decrement a random bucket.

## Production story

A ticketing service used `@Version` optimistic locking on the `event` row for seat counts. That was fine on normal days. Then a popular concert went on sale. 90% of transactions failed with optimistic lock exceptions. Retries tripled the load. The database hit 100% CPU and sold tickets slower than before. We replaced it with the atomic conditional update, which needs no retries. We moved the counter for "hot" events into Redis, with a Lua check-and-decrement gate. And we pushed confirmed reservations through Kafka. Overselling stayed at zero. The on-sale finished in minutes instead of timing out. The version column stayed for low-contention admin edits, where it belongs.

## Common follow-ups

- **"Which isolation level do these need?"** All of them work at Read Committed. Optimistic locking makes Repeatable Read unnecessary for the protected rows.
- **"Does `@Version` work with bulk JPQL updates?"** No, bulk updates skip it. Increment the version yourself in the query.
- **"`OPTIMISTIC_FORCE_INCREMENT`?"** It bumps the version of an aggregate root even if only a child changed. That protects the whole aggregate.
- **"Distributed lock instead?"** Redis or ZooKeeper locks add latency and new failure modes (lease expiry, GC pauses). Prefer the database's own guarantees, or fencing tokens.
- **"How do you avoid retry storms?"** Use few attempts and exponential backoff with jitter. When the conflict rate is high, switch to pessimistic or atomic updates.

## Pitfalls

- Read-modify-write in Java with no locking strategy at all.
- Retrying inside the same transaction (the persistence context is stale, and the tx may be rollback-only).
- `FOR UPDATE` without a lock timeout, or with remote calls inside the transaction.
- Locking rows in a different order in different code paths (deadlocks).
- Using optimistic locking on a hot counter.
- Forgetting that bulk updates don't check `@Version`.
