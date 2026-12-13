---
title: How do you implement a distributed lock, and why are Redis locks risky without fencing tokens?
topic: microservices
kind: concept
difficulty: hard
tags: [distributed-lock, redis, fencing-token, zookeeper, etcd, redlock, shedlock, leader-election]
order: 140
spokenAnswer: >-
  The simple version is Redis SET with NX and an expiry, plus a random value so only the owner can release it, using a
  small Lua script that deletes the key only if the value still matches. The danger is that a lock with a timeout is not
  safe on its own. If the holder pauses, for a long GC, a container CPU throttle or a network stall, the lease expires,
  another process acquires the lock, and now two processes believe they own it and both write. The holder cannot detect
  this reliably, because the pause can happen between checking the lock and doing the write. The fix is fencing tokens.
  The lock service hands out a monotonically increasing number with every acquisition, the client sends it with each
  write, and the protected resource rejects any write carrying a token older than one it has already seen. Redlock
  improves availability across several Redis nodes but still gives no fencing token and depends on timing assumptions.
  So first I decide whether the lock is for efficiency, avoiding duplicate work, where Redis is fine, or for
  correctness, where I use etcd or ZooKeeper with fencing. Even better, I avoid the distributed lock entirely and let
  the database enforce it with a unique constraint, a conditional update, or SELECT FOR UPDATE SKIP LOCKED.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A distributed lock is really a **lease**: "you own this until time T". Leases are necessary because a crashed client must not hold the lock forever, but they create a fundamental problem: the holder can lose the lease **without knowing it**. So the senior answer has three parts:

1. **Classify the lock.** Efficiency lock (occasional double work is acceptable) vs correctness lock (double execution corrupts data).
2. **For correctness, add fencing.** The resource itself must reject stale holders using a monotonically increasing token.
3. **Prefer not having one.** If the protected thing is a database row, let the database's own concurrency control do the work.

## The basic Redis lock

```text
SET lock:order:42 <random-uuid> NX PX 30000     # acquire only if absent, 30s TTL
```

Release must be **compare-and-delete**, atomically, otherwise you may delete someone else's lock after yours expired:

```lua
-- KEYS[1] = lock key, ARGV[1] = my token
if redis.call("GET", KEYS[1]) == ARGV[1] then
  return redis.call("DEL", KEYS[1])
else
  return 0
end
```

In Java you would usually use Redisson, which adds reentrancy and a **watchdog** that extends the TTL (default lease 30 s, renewed every ~10 s) while the JVM holding it is alive:

```java
RLock lock = redisson.getLock("lock:report:" + tenantId);
// wait up to 2s to acquire; no explicit lease => watchdog keeps extending it
if (lock.tryLock(2, TimeUnit.SECONDS)) {
    try {
        generateReport(tenantId);
    } finally {
        if (lock.isHeldByCurrentThread()) lock.unlock();
    }
}
```

The watchdog reduces the chance of expiry during long work, but a stop-the-world pause also stops the watchdog thread, so it does not remove the core problem.

## Why TTL locks break

```mermaid
sequenceDiagram
    participant C1 as Client 1
    participant L as Lock service
    participant C2 as Client 2
    participant DB as Storage
    C1->>L: acquire, gets token 33
    Note over C1: GC pause / CPU throttle 40s
    L-->>L: lease expires after 30s
    C2->>L: acquire, gets token 34
    C2->>DB: write with token 34, accepted
    C1->>DB: write with token 33, rejected (33 < 34)
```

Without the token check in the last step, Client 1 wakes up, believes it still holds the lock (it never observed the expiry), and overwrites Client 2's work. Sources of such pauses are mundane:

- Full GC or a long safepoint (rare on ZGC/Shenandoah, still possible)
- Kubernetes CPU throttling when a pod hits its CFS quota
- Page faults on a swapped or memory-pressured node
- A slow network write that sits in a TCP buffer, then arrives late
- A VM live migration

Checking "do I still hold the lock?" right before writing does not help; the pause can occur between the check and the write.

## Fencing tokens

The lock service returns a number that strictly increases with every grant. The storage layer remembers the highest token seen per resource and refuses lower ones.

```sql
-- the protected resource enforces the fence
UPDATE invoice_batch
   SET status = 'GENERATED', fence = :token, payload = :payload
 WHERE id = :id AND fence < :token;     -- 0 rows => stale holder, abort
```

Where do tokens come from?

| Lock service | Natural fencing token |
|---|---|
| ZooKeeper | `zxid` or the sequential znode number of the lock node |
| etcd | The key's `mod_revision` / lease revision (globally increasing) |
| PostgreSQL | A sequence, or the row version you update |
| Redis single node | `INCR` on a counter key at acquisition (works, but not durable across failover) |
| Redlock | None built in |

Fencing requires the **resource** to cooperate. If the protected thing is a third-party API that cannot check tokens, pass an idempotency key instead so a duplicate call has no extra effect.

## Redlock, briefly

Redlock acquires the same key on N independent Redis masters (typically 5) and treats the lock as held if a majority granted it within a time budget. It survives the loss of a minority of nodes. Criticisms (the well-known Kleppmann vs antirez debate):

- It still relies on **bounded clock drift and pause times**; it is a timing-based lease, not a consensus protocol.
- It does not produce fencing tokens.
- A Redis master restarting without fsync can "forget" a granted lock.

Practical take: Redlock is fine for efficiency locks with higher availability; for correctness use a consensus system plus fencing, or the database.

## Alternatives that avoid a lock service

```java
// 1) Unique constraint as a lock: only one process can create the job run
try {
    jdbc.update("INSERT INTO job_run(job, period) VALUES (?, ?)", "monthly-invoices", "2026-12");
    runJob();
} catch (DuplicateKeyException e) {
    log.info("already running or done for this period");
}
```

```sql
-- 2) Work queue in the DB: many workers, no double processing, no blocking
SELECT id, payload FROM task
 WHERE status = 'READY'
 ORDER BY created_at
 LIMIT 50
 FOR UPDATE SKIP LOCKED;
```

```sql
-- 3) Session-level advisory lock in PostgreSQL (released when the connection dies)
SELECT pg_try_advisory_lock(hashtext('rebuild-search-index'));
```

Advisory locks are tied to the database session, so connection-pool behaviour matters: with transaction-mode PgBouncer, session locks do not work; use `pg_try_advisory_xact_lock` inside a transaction.

For scheduled jobs across replicas, **ShedLock** is the common Spring solution: a row per job with `lock_until`, `locked_at`, `locked_by`, and `@SchedulerLock(name = "x", lockAtMostFor = "PT10M", lockAtLeastFor = "PT30S")`. It is an efficiency lock; make the job idempotent.

## Choosing

| Option | Correctness | Availability | Use when |
|---|---|---|---|
| DB unique constraint / conditional `UPDATE` | Strong (resource enforces) | As the DB | Protected resource is the DB, which is most of the time |
| `SELECT ... FOR UPDATE SKIP LOCKED` | Strong | As the DB | Job and task queues in the DB |
| PostgreSQL advisory lock | Strong while session lives | As the DB | Singleton maintenance tasks |
| Redis `SET NX PX` / Redisson | Weak (lease only) | High | Avoid duplicate work, cache stampede protection |
| Redlock | Weak, timing-based | Higher | Efficiency locks needing Redis HA |
| ZooKeeper / etcd + fencing | Strong with fencing | Quorum-based | Leader election, cross-system coordination |
| Kubernetes Lease object | Lease, leader election | As the API server | Controllers, single active replica |

## Production story

A payout service ran a nightly settlement job on three replicas guarded by a Redis lock with a 60-second TTL. One night a replica was CPU-throttled to a crawl on a noisy node; its job ran past the TTL, a second replica acquired the lock and started the same batch. Both submitted payout files to the bank, and about 1,800 merchants received double payouts, which took a week to claw back. The fix: a `settlement_run(period)` row with a unique constraint as the real guard, a fencing `run_id` stamped on every payout row (`WHERE run_id IS NULL OR run_id = :mine`), and idempotency keys on the bank API. The Redis lock stayed only to avoid wasted work.

## Common follow-ups

- **"How do you choose the TTL?"** Longer than the p99.9 of the critical section plus a margin, or short with a renewal watchdog. Either way, the TTL is not a correctness mechanism.
- **"What about leader election?"** Same problem: a deposed leader may not know it. Use a consensus store and fence writes with the leader's term or epoch, as Raft does.
- **"Is `synchronized` enough with one replica?"** Only until you scale to two pods or run a rolling deploy with old and new pods overlapping.
- **"Redis Cluster with replicas?"** Replication is async; a failover can lose a just-acquired lock, so two clients can hold it.

## Pitfalls

- Releasing with a plain `DEL` (deletes another client's lock after your lease expired).
- Using a lock for correctness without fencing or idempotency.
- Holding a distributed lock while making slow remote calls with no timeout.
- Locks keyed too coarsely (`lock:orders`) that serialize all traffic.
- Session advisory locks behind transaction-pooled PgBouncer.
- Forgetting that `lockAtMostFor` in ShedLock must exceed the job's real worst-case duration.
