---
title: How do you implement a distributed lock, and why are Redis locks risky without fencing tokens?
topic: microservices
kind: concept
difficulty: hard
tags: [distributed-lock, redis, fencing-token, zookeeper, etcd, redlock, shedlock, leader-election]
order: 140
spokenAnswer: >-
  The simple version is Redis SET with NX and an expiry. I store a random value, so only the owner can release the
  lock. To release it, a small Lua script deletes the key only if the value still matches. The danger is that a lock
  with a timeout is not safe on its own. The holder can pause, for example for a long GC, a container CPU throttle, or a
  network stall. Then the lease expires and another process takes the lock. Now two processes believe they own it, and
  both write. The holder cannot detect this reliably, because the pause can happen between checking the lock and doing
  the write. The fix is fencing tokens. The lock service hands out a number that goes up with every grant. The client
  sends it with each write. The protected resource rejects any write with a token older than one it has already seen.
  Redlock improves availability across several Redis nodes. But it still gives no fencing token, and it depends on
  timing assumptions. So first I decide what the lock is for. If it is for efficiency, to avoid duplicate work, Redis is
  fine. If it is for correctness, I use etcd or ZooKeeper with fencing. Even better, I avoid the distributed lock
  completely. I let the database enforce it with a unique constraint, a conditional update, or select for update skip
  locked.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A distributed lock is really a **lease**. It means "you own this until time T". You need leases, because a crashed client must not hold the lock forever. But leases create a basic problem. The holder can lose the lease **without knowing it**. So the senior answer has three parts:

1. **Classify the lock.** Is it an efficiency lock (some double work now and then is fine)? Or is it a correctness lock (running twice corrupts data)?
2. **For correctness, add fencing.** The resource itself must reject old holders. It does this with a token that only ever goes up (monotonically increasing).
3. **Prefer not having one.** If you protect a database row, let the database's own concurrency control do the work.

## The basic Redis lock

```text
SET lock:order:42 <random-uuid> NX PX 30000     # acquire only if absent, 30s TTL
```

Release must be an atomic **compare-and-delete**. If it is not, you may delete someone else's lock after yours has expired:

```lua
-- KEYS[1] = lock key, ARGV[1] = my token
if redis.call("GET", KEYS[1]) == ARGV[1] then
  return redis.call("DEL", KEYS[1])
else
  return 0
end
```

In Java, you would usually use Redisson. It adds reentrancy and a **watchdog**. The watchdog extends the TTL while the JVM that holds the lock is alive (default lease 30 s, renewed about every 10 s):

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

The watchdog lowers the chance that the lock expires during long work. But a stop-the-world pause also stops the watchdog thread. So it does not remove the core problem.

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

Now remove the token check in the last step. Client 1 wakes up and believes it still holds the lock, because it never saw the expiry. Then it overwrites Client 2's work. The causes of such pauses are quite ordinary:

- A full GC or a long safepoint (rare on ZGC/Shenandoah, but still possible).
- Kubernetes CPU throttling when a pod hits its CFS quota.
- Page faults on a node that swaps or is short on memory.
- A slow network write that sits in a TCP buffer and then arrives late.
- A VM live migration.

Checking "do I still hold the lock?" right before the write does not help. The pause can happen between the check and the write.

## Fencing tokens

The lock service returns a number that strictly goes up with every grant. The storage layer remembers the highest token it has seen for each resource. It refuses any lower token.

```sql
-- the protected resource enforces the fence
UPDATE invoice_batch
   SET status = 'GENERATED', fence = :token, payload = :payload
 WHERE id = :id AND fence < :token;     -- 0 rows => stale holder, abort
```

So where do tokens come from?

| Lock service | Natural fencing token |
|---|---|
| ZooKeeper | The `zxid`, or the sequential znode number of the lock node |
| etcd | The key's `mod_revision` / lease revision (goes up globally) |
| PostgreSQL | A sequence, or the row version you update |
| Redis single node | `INCR` on a counter key when you acquire (works, but is not durable across failover) |
| Redlock | None built in |

Fencing needs the **resource** to cooperate. Say the protected thing is a third-party API that cannot check tokens. Then pass an idempotency key instead, so a duplicate call has no extra effect.

## Redlock, briefly

Redlock takes the same key on N independent Redis masters (usually 5). It treats the lock as held if a majority granted it within a time budget. It survives the loss of a minority of nodes. There are known criticisms (the famous Kleppmann vs antirez debate):

- It still depends on **bounded clock drift and pause times**. It is a timing-based lease, not a consensus protocol.
- It does not produce fencing tokens.
- A Redis master that restarts without fsync can "forget" a lock it granted.

The practical take: Redlock is fine for efficiency locks that need higher availability. For correctness, use a consensus system plus fencing, or use the database.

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

Advisory locks belong to the database session. So the way your connection pool behaves matters. With PgBouncer in transaction mode, session locks do not work. Use `pg_try_advisory_xact_lock` inside a transaction instead.

For scheduled jobs across replicas, **ShedLock** is the common Spring solution. It keeps one row per job with `lock_until`, `locked_at`, and `locked_by`. You add `@SchedulerLock(name = "x", lockAtMostFor = "PT10M", lockAtLeastFor = "PT30S")`. It is an efficiency lock, so make the job idempotent.

## Choosing

| Option | Correctness | Availability | Use when |
|---|---|---|---|
| DB unique constraint / conditional `UPDATE` | Strong (the resource enforces it) | Same as the DB | The protected resource is the DB, which is true most of the time |
| `SELECT ... FOR UPDATE SKIP LOCKED` | Strong | Same as the DB | Job and task queues in the DB |
| PostgreSQL advisory lock | Strong while the session lives | Same as the DB | Singleton maintenance tasks |
| Redis `SET NX PX` / Redisson | Weak (lease only) | High | Avoiding duplicate work, protecting against cache stampedes |
| Redlock | Weak, timing-based | Higher | Efficiency locks that need Redis HA |
| ZooKeeper / etcd + fencing | Strong with fencing | Quorum-based | Leader election, coordination across systems |
| Kubernetes Lease object | Lease, leader election | Same as the API server | Controllers, a single active replica |

## Production story

A payout service ran a nightly settlement job on three replicas. A Redis lock with a 60-second TTL guarded it. One night, a noisy node CPU-throttled one replica until it barely moved. Its job ran past the TTL. A second replica took the lock and started the same batch. Both sent payout files to the bank. About 1,800 merchants got double payouts, and it took a week to get the money back. The fix had three parts. First, a `settlement_run(period)` row with a unique constraint became the real guard. Second, a fencing `run_id` was stamped on every payout row (`WHERE run_id IS NULL OR run_id = :mine`). Third, the bank API calls got idempotency keys. The Redis lock stayed, but only to avoid wasted work.

## Common follow-ups

- **"How do you choose the TTL?"** Make it longer than the p99.9 of the critical section, plus a margin. Or make it short and use a renewal watchdog. Either way, the TTL is not a correctness mechanism.
- **"What about leader election?"** It has the same problem. A leader that was replaced may not know it. Use a consensus store, and fence writes with the leader's term or epoch, like Raft does.
- **"Is `synchronized` enough with one replica?"** Only until you scale to two pods. Or until a rolling deploy runs old and new pods at the same time.
- **"Redis Cluster with replicas?"** Replication is async. A failover can lose a lock that was just acquired, so two clients can hold it.

## Pitfalls

- Releasing with a plain `DEL`. It deletes another client's lock after your lease has expired.
- Using a lock for correctness without fencing or idempotency.
- Holding a distributed lock while you make slow remote calls with no timeout.
- Locks keyed too broadly (`lock:orders`), which force all traffic to go one at a time.
- Session advisory locks behind a PgBouncer that pools by transaction.
- Forgetting that `lockAtMostFor` in ShedLock must be longer than the job's real worst-case duration.
