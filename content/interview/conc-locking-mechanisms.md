---
title: Compare Java locking mechanisms — synchronized, ReentrantLock, ReadWriteLock, StampedLock.
topic: concurrency
kind: concept
difficulty: hard
tags: [locks, synchronized, reentrantlock, stampedlock]
order: 35
spokenAnswer: >-
  Synchronized is the built-in monitor lock: simple, reentrant, released automatically, and the JVM optimizes it with
  lock elision and coarsening. ReentrantLock gives the same semantics but adds tryLock with timeout, interruptible
  locking, optional fairness and multiple conditions, at the cost of having to unlock in a finally block.
  ReentrantReadWriteLock allows many readers or one writer, which helps for read-heavy data, but writers can starve and it
  has overhead. StampedLock adds optimistic reads: you read without locking, then validate the stamp, and only fall back
  to a read lock if a write happened; it's fast but not reentrant and easy to misuse. My default is synchronized or a
  concurrent collection; I reach for explicit locks only when I need timeouts, conditions or read-heavy optimization, and
  above all I minimize what happens inside any lock.
createdAt: 2026-12-13T00:00:00.000Z
---

| Mechanism | Reentrant | tryLock / timeout | Fairness | Read sharing | Notes |
|---|---|---|---|---|---|
| `synchronized` | ✓ | ✗ | ✗ | ✗ | simplest; auto-release; `wait/notify` |
| `ReentrantLock` | ✓ | ✓ | optional | ✗ | `lockInterruptibly`, multiple `Condition`s |
| `ReentrantReadWriteLock` | ✓ | ✓ | optional | ✓ | read-heavy; writer starvation possible |
| `StampedLock` | ✗ | ✓ | ✗ | ✓ + **optimistic read** | fastest reads; no conditions |
| `Semaphore` | n/a | ✓ | optional | permits | limit concurrency (bulkhead) |

```java
private final StampedLock sl = new StampedLock();
private double x, y;

double distanceFromOrigin() {
    long stamp = sl.tryOptimisticRead();
    double cx = x, cy = y;
    if (!sl.validate(stamp)) {             // a writer slipped in → take real read lock
        stamp = sl.readLock();
        try { cx = x; cy = y; } finally { sl.unlockRead(stamp); }
    }
    return Math.hypot(cx, cy);
}
```

```java
if (lock.tryLock(100, TimeUnit.MILLISECONDS)) {
    try { /* critical section */ } finally { lock.unlock(); }
} else {
    throw new BusyException();            // back off instead of blocking forever
}
```

**Beyond the JVM:** for multiple instances you need DB locks (`SELECT … FOR UPDATE`, advisory locks) or a distributed lock with fencing tokens — a JVM lock only protects one process.
