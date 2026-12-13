---
title: Compare Java locking mechanisms — synchronized, ReentrantLock, ReadWriteLock, StampedLock.
topic: concurrency
kind: concept
difficulty: hard
tags: [locks, synchronized, reentrantlock, stampedlock, readwritelock, aqs]
order: 35
spokenAnswer: >-
  Synchronized is the built-in monitor lock. It is reentrant, it is released automatically even on exceptions, and the
  JIT optimizes it with lock elision and coarsening, so the uncontended case is just a CAS on the object header. Its
  limits are that I can't time out, can't be interrupted while waiting and only get one condition via wait and notify.
  ReentrantLock, built on AbstractQueuedSynchronizer, has the same memory semantics but adds tryLock with a timeout,
  lockInterruptibly, optional fairness and multiple Condition objects, with the cost that I must unlock in a finally
  block. ReentrantReadWriteLock lets many readers in or one writer, which helps only when reads are long and far more
  common than writes; it can't upgrade a read lock to a write lock, and writers can starve. StampedLock adds optimistic
  reads: I read fields without locking, then validate the stamp and retry under a real read lock if a writer slipped in.
  It's the fastest for tiny read-mostly state, but it's not reentrant and has no conditions. My default is synchronized
  or a concurrent data structure, I pick ReentrantLock when I need timeouts or conditions, and I remember that any JVM
  lock only protects one process, so across instances I need a database or distributed lock.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

All four give **mutual exclusion plus visibility** (unlock happens-before the next lock of the same lock). They differ in **features** (timeouts, interruptibility, conditions, fairness), in **read sharing**, and in **how easy they are to misuse**. Default to `synchronized` or, better, a design that needs no lock (`ConcurrentHashMap`, atomics, immutability). Reach for explicit locks when you need a capability `synchronized` lacks, and measure before picking read-write or stamped locks for performance.

| Mechanism | Reentrant | tryLock / timeout | Interruptible wait | Fairness | Conditions | Read sharing |
|---|---|---|---|---|---|---|
| `synchronized` | yes | no | no | no | 1 (`wait`/`notify`) | no |
| `ReentrantLock` | yes | yes | yes | optional | many | no |
| `ReentrantReadWriteLock` | yes | yes | yes | optional | write lock only | yes |
| `StampedLock` | **no** | yes | yes | no | none | yes, plus **optimistic read** |
| `Semaphore` | n/a | yes | yes | optional | none | N permits |

## How `synchronized` works under the hood

Every object has a header word (the mark word). HotSpot's strategy:

1. **Uncontended**: a lightweight lock, essentially a CAS on the header (or, in newer JDKs, a per-thread lock stack). No OS involvement.
2. **Contended**: the lock **inflates** to an `ObjectMonitor`, which has an entry list of waiting threads and a wait set for `wait()`. Waiting threads spin briefly (adaptive spinning) and then park.
3. **Biased locking** used to make the single-thread case even cheaper, but it was deprecated in JDK 15 and removed in JDK 18; modern CAS is cheap enough.

The JIT also applies **lock elision** (escape analysis proves the object never leaves the thread, so the lock disappears) and **lock coarsening** (merges adjacent lock/unlock pairs on the same object).

Virtual threads matter here: on JDK 21-23, blocking inside `synchronized` **pins** the carrier thread. JDK 24 (JEP 491) reimplemented monitors so virtual threads can unmount while holding or waiting for one. If you still run on 21, prefer `ReentrantLock` around blocking IO in hot paths.

## `ReentrantLock` and AQS

`ReentrantLock`, `ReentrantReadWriteLock`, `Semaphore` and `CountDownLatch` are all built on **`AbstractQueuedSynchronizer`**: a `volatile int state` modified by CAS plus a FIFO queue (a CLH variant) of parked threads.

```mermaid
stateDiagram-v2
    [*] --> TryAcquire
    TryAcquire --> Owner: CAS state 0 to 1 succeeds
    TryAcquire --> Owner: already owner, state plus 1 (reentry)
    TryAcquire --> Queued: CAS fails
    Queued --> Parked: LockSupport.park
    Parked --> TryAcquire: unparked by releasing thread
    Parked --> Cancelled: timeout or interrupt
    Owner --> Released: unlock, state minus 1 reaches 0
    Released --> [*]: unpark next queued thread
```

- **Non-fair (default)**: a newly arriving thread may "barge" and grab the lock before queued threads. Much higher throughput, small risk of starvation.
- **Fair**: strictly FIFO by queue. Noticeably lower throughput because every handoff requires a context switch. Use only when starvation is a proven problem.

```java
private final ReentrantLock lock = new ReentrantLock();
private final Condition notEmpty = lock.newCondition();
private final Condition notFull  = lock.newCondition();
private final Deque<Job> buffer = new ArrayDeque<>();
private static final int CAPACITY = 1_000;

public boolean offer(Job job, Duration timeout) throws InterruptedException {
    long nanos = timeout.toNanos();
    if (!lock.tryLock(nanos, TimeUnit.NANOSECONDS)) return false;   // bounded wait for the lock
    try {
        while (buffer.size() == CAPACITY) {                           // always loop: spurious wakeups
            if (nanos <= 0) return false;
            nanos = notFull.awaitNanos(nanos);
        }
        buffer.addLast(job);
        notEmpty.signal();                                            // wake only consumers
        return true;
    } finally {
        lock.unlock();                                                // never forget this
    }
}
```

Two separate `Condition`s let producers wake only consumers and vice versa, something `notifyAll` on a single monitor cannot do without waking everyone.

## `ReentrantReadWriteLock`

Many readers **or** one writer. Rules worth knowing:

- **Downgrade is allowed**: hold write, acquire read, release write.
- **Upgrade is not**: holding a read lock and calling `writeLock().lock()` deadlocks the thread (it waits for all readers, including itself).
- Reader count lives in the upper 16 bits of `state`, so the maximum is 65,535 holds.
- It is only faster than a plain lock when read sections are **long enough** and reads **dominate**. For a quick map lookup, the bookkeeping often costs more than it saves; benchmark first.

```java
private final ReentrantReadWriteLock rw = new ReentrantReadWriteLock();
private Map<String, Rule> rules = Map.of();

Rule find(String key) {
    rw.readLock().lock();
    try { return rules.get(key); } finally { rw.readLock().unlock(); }
}

void reload(Map<String, Rule> fresh) {
    rw.writeLock().lock();
    try { rules = Map.copyOf(fresh); } finally { rw.writeLock().unlock(); }
}
```

For this specific "replace the whole map" pattern, a `volatile Map` reference to an immutable map is simpler and faster than any lock. That is often the right senior answer.

## `StampedLock` (Java 8)

Three modes: write, read, and **optimistic read**. An optimistic read takes no lock; it returns a stamp, you copy fields into locals, then `validate(stamp)` checks whether a writer acquired the lock in between.

```java
final class Point {
    private final StampedLock sl = new StampedLock();
    private double x, y;

    void move(double dx, double dy) {
        long stamp = sl.writeLock();
        try { x += dx; y += dy; } finally { sl.unlockWrite(stamp); }
    }

    double distanceFromOrigin() {
        long stamp = sl.tryOptimisticRead();     // no lock, just a version number
        double cx = x, cy = y;                   // copy into locals first
        if (!sl.validate(stamp)) {               // a writer slipped in
            stamp = sl.readLock();               // fall back to a real read lock
            try { cx = x; cy = y; } finally { sl.unlockRead(stamp); }
        }
        return Math.hypot(cx, cy);               // compute only on validated locals
    }
}
```

Sharp edges: not reentrant (a thread taking the write lock twice deadlocks itself), no `Condition`s, reads in optimistic mode may see inconsistent values so you must never act on them before validation, and stamps are not tied to an owner thread. `tryConvertToWriteLock` gives a safe upgrade path that `ReentrantReadWriteLock` lacks.

## Choosing

```mermaid
flowchart TD
    A["Need to protect shared mutable state"] --> B{"Can you avoid sharing? immutable, confined, concurrent collection, atomics"}
    B -->|yes| Z["Do that, no lock"]
    B -->|no| C{"Need timeout, interruptible wait or several conditions?"}
    C -->|yes| R["ReentrantLock"]
    C -->|no| D{"Reads dominate and read sections are non-trivial?"}
    D -->|no| S["synchronized"]
    D -->|yes| E{"Tiny state, hot path, no reentrancy needed?"}
    E -->|yes| SL["StampedLock optimistic read"]
    E -->|no| RW["ReentrantReadWriteLock"]
```

## Beyond one JVM

A JVM lock protects a single process. With three pods behind a load balancer you need:

- **Database row locks**: `SELECT ... FOR UPDATE` (JPA `PESSIMISTIC_WRITE`), or optimistic locking with a `@Version` column.
- **PostgreSQL advisory locks**: `pg_try_advisory_xact_lock(key)` for "only one instance runs this job".
- **Distributed locks** (Redis, ZooKeeper, ShedLock for scheduled jobs) with a lease, and **fencing tokens** so a paused process holding an expired lease cannot corrupt data.

## Production story

A pricing service cached rules behind a `ReentrantReadWriteLock` because "reads are 99%". Profiling under load showed most CPU time in lock bookkeeping: every read did two CAS operations on a shared `state` word, and that cache line bounced between 32 cores. Read sections were a single `HashMap.get`. The team replaced the lock with a `volatile` reference to an immutable `Map.copyOf(...)` that the reload job swaps atomically. p99 latency dropped by roughly a third and the code got shorter. Lesson: a read-write lock reduces blocking, not contention on the lock itself.

## Common follow-ups

- **Is `ReentrantLock` faster than `synchronized`?** Not in general on modern JVMs. Pick by features, not speed.
- **Why must `unlock()` be in `finally`?** Otherwise an exception leaks the lock forever, which looks like a deadlock in a thread dump.
- **What does reentrancy mean?** The owner can acquire again; a hold count tracks it, and the lock is free only when the count reaches zero.
- **Why `while` around `await()`?** Spurious wakeups exist, and another thread may have consumed the condition between signal and reacquire.
- **`lock()` vs `lockInterruptibly()`?** The first ignores interrupts while waiting; the second throws `InterruptedException`, which makes cancellation and shutdown work.
- **What do thread dumps show?** `synchronized` waiters are `BLOCKED`; `ReentrantLock` waiters are `WAITING (parking)` with the owning synchronizer listed when you use `jcmd Thread.print -l`.

## Pitfalls

- Locking on a publicly reachable object, a `String` literal, or a boxed `Integer` (shared across the JVM).
- Calling `lock()` inside the `try` block; if it throws, `finally` unlocks a lock you never held.
- Read-to-write upgrade with `ReentrantReadWriteLock`, which self-deadlocks.
- Using `StampedLock` recursively or acting on unvalidated optimistic reads.
- Fair locks by default "to be safe", paying a large throughput cost.
- IO, remote calls or logging to slow appenders while holding any lock.
- Believing a JVM lock coordinates multiple service instances.
