---
title: Compare Java locking mechanisms — synchronized, ReentrantLock, ReadWriteLock, StampedLock.
topic: concurrency
kind: concept
difficulty: hard
tags: [locks, synchronized, reentrantlock, stampedlock, readwritelock, aqs]
order: 35
spokenAnswer: >-
  Synchronized is the built-in monitor lock. It is reentrant. It is released automatically, even on exceptions. And
  the JIT optimizes it with lock elision and coarsening, so the uncontended case is just a CAS on the object header. Its
  limits are these. I can't time out. I can't be interrupted while I wait. And I only get one condition, through wait
  and notify. ReentrantLock is built on AbstractQueuedSynchronizer. It has the same memory semantics. But it adds
  tryLock with a timeout, lockInterruptibly, optional fairness, and many Condition objects. The cost is that I must
  unlock in a finally block. ReentrantReadWriteLock lets in many readers or one writer. That helps only when reads are
  long and much more common than writes. It can't upgrade a read lock to a write lock, and writers can starve.
  StampedLock adds optimistic reads. I read fields without locking. Then I validate the stamp, and I retry under a real
  read lock if a writer slipped in. It is the fastest for tiny, read-mostly state. But it is not reentrant and has no
  conditions. My default is synchronized or a concurrent data structure. I pick ReentrantLock when I need timeouts or
  conditions. And I remember that any JVM lock only protects one process. Across instances, I need a database or a
  distributed lock.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

All four give you **mutual exclusion plus visibility** (an unlock happens-before the next lock of the same lock). They differ in **features** (timeouts, interruptible waits, conditions, fairness), in **read sharing**, and in **how easy they are to misuse**. Start with `synchronized`, or better, a design that needs no lock (`ConcurrentHashMap`, atomics, immutability). Use explicit locks when you need something `synchronized` can't do. And measure before you pick read-write or stamped locks for performance.

| Mechanism | Reentrant | tryLock / timeout | Interruptible wait | Fairness | Conditions | Read sharing |
|---|---|---|---|---|---|---|
| `synchronized` | yes | no | no | no | 1 (`wait`/`notify`) | no |
| `ReentrantLock` | yes | yes | yes | optional | many | no |
| `ReentrantReadWriteLock` | yes | yes | yes | optional | write lock only | yes |
| `StampedLock` | **no** | yes | yes | no | none | yes, plus **optimistic read** |
| `Semaphore` | n/a | yes | yes | optional | none | N permits |

## How `synchronized` works under the hood

Every object has a header word (the mark word). HotSpot works like this:

1. **Uncontended**: a lightweight lock. It is basically a CAS on the header (or, in newer JDKs, a per-thread lock stack). The OS is not involved.
2. **Contended**: the lock **inflates** to an `ObjectMonitor`. It has an entry list of waiting threads and a wait set for `wait()`. Waiting threads spin for a short time (adaptive spinning) and then park.
3. **Biased locking** used to make the single-thread case even cheaper. But it was deprecated in JDK 15 and removed in JDK 18. Modern CAS is cheap enough.

The JIT also applies **lock elision**: if escape analysis proves the object never leaves the thread, the lock disappears. It also applies **lock coarsening**: it merges nearby lock/unlock pairs on the same object.

Virtual threads matter here. On JDK 21-23, blocking inside `synchronized` **pins** the carrier thread. JDK 24 (JEP 491) rebuilt monitors, so virtual threads can unmount while they hold or wait for one. If you still run on 21, prefer `ReentrantLock` around blocking IO in hot paths.

## `ReentrantLock` and AQS

`ReentrantLock`, `ReentrantReadWriteLock`, `Semaphore` and `CountDownLatch` are all built on **`AbstractQueuedSynchronizer`**. It has a `volatile int state` changed by CAS, plus a FIFO queue (a CLH variant) of parked threads.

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

- **Non-fair (the default)**: a thread that just arrived may "barge" in and grab the lock before queued threads. You get much higher throughput, with a small risk of starvation.
- **Fair**: strictly FIFO by queue. Throughput is clearly lower, because every handoff needs a context switch. Use it only when starvation is a proven problem.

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

With two separate `Condition`s, producers wake only consumers, and the other way around. `notifyAll` on a single monitor can't do that without waking everyone.

## `ReentrantReadWriteLock`

It allows many readers **or** one writer. Some rules worth knowing:

- **Downgrade is allowed**: hold the write lock, take the read lock, then release the write lock.
- **Upgrade is not allowed**: if you hold a read lock and call `writeLock().lock()`, the thread deadlocks. It waits for all readers, including itself.
- The reader count lives in the upper 16 bits of `state`. So the maximum is 65,535 holds.
- It is only faster than a plain lock when read sections are **long enough** and reads **dominate**. For a quick map lookup, the bookkeeping often costs more than it saves. Benchmark first.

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

For this exact "replace the whole map" pattern, there is a simpler option. A `volatile Map` reference to an immutable map is simpler and faster than any lock. That is often the right senior answer.

## `StampedLock` (Java 8)

It has three modes: write, read, and **optimistic read**. An optimistic read takes no lock. It returns a stamp. You copy the fields into locals. Then `validate(stamp)` checks if a writer took the lock in between.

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

Watch out for its sharp edges. It is not reentrant (a thread that takes the write lock twice deadlocks itself). It has no `Condition`s. Reads in optimistic mode may see inconsistent values, so never act on them before validation. And stamps are not tied to an owner thread. On the plus side, `tryConvertToWriteLock` gives a safe upgrade path, which `ReentrantReadWriteLock` lacks.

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

A JVM lock protects a single process. With three pods behind a load balancer, you need something else:

- **Database row locks**: `SELECT ... FOR UPDATE` (JPA `PESSIMISTIC_WRITE`), or optimistic locking with a `@Version` column.
- **PostgreSQL advisory locks**: `pg_try_advisory_xact_lock(key)` for "only one instance runs this job".
- **Distributed locks** (Redis, ZooKeeper, ShedLock for scheduled jobs) with a lease. Add **fencing tokens**, so a paused process that holds an expired lease cannot corrupt data.

## Production story

A pricing service cached rules behind a `ReentrantReadWriteLock`, because "reads are 99%". Profiling under load showed most CPU time went to lock bookkeeping. Every read did two CAS operations on a shared `state` word. That cache line bounced between 32 cores. And each read section was a single `HashMap.get`. The team replaced the lock with a `volatile` reference to an immutable `Map.copyOf(...)`. The reload job swaps it atomically. p99 latency dropped by about a third, and the code got shorter. The lesson: a read-write lock reduces blocking, not contention on the lock itself.

## Common follow-ups

- **Is `ReentrantLock` faster than `synchronized`?** Not in general on modern JVMs. Choose by features, not speed.
- **Why must `unlock()` be in `finally`?** Otherwise an exception leaks the lock forever. In a thread dump, that looks like a deadlock.
- **What does reentrancy mean?** The owner can take the lock again. A hold count tracks it. The lock is free only when the count reaches zero.
- **Why `while` around `await()`?** Spurious wakeups exist. Also, another thread may have used up the condition between the signal and getting the lock back.
- **`lock()` vs `lockInterruptibly()`?** The first ignores interrupts while it waits. The second throws `InterruptedException`, which makes cancellation and shutdown work.
- **What do thread dumps show?** `synchronized` waiters are `BLOCKED`. `ReentrantLock` waiters are `WAITING (parking)`, and the owning synchronizer is listed when you use `jcmd Thread.print -l`.

## Pitfalls

- Locking on a publicly reachable object, a `String` literal, or a boxed `Integer` (these are shared across the JVM).
- Calling `lock()` inside the `try` block. If it throws, `finally` unlocks a lock you never held.
- A read-to-write upgrade with `ReentrantReadWriteLock`. The thread deadlocks itself.
- Using `StampedLock` recursively, or acting on optimistic reads you haven't validated.
- Using fair locks by default "to be safe", and paying a large throughput cost.
- IO, remote calls, or logging to slow appenders while you hold any lock.
- Believing a JVM lock coordinates several service instances.
