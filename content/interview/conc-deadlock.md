---
title: What causes a deadlock, how do you detect it, and how do you prevent it?
topic: concurrency
kind: concept
difficulty: medium
tags: [deadlock, locks]
order: 40
spokenAnswer: >-
  A deadlock needs four conditions: mutual exclusion, hold and wait, no preemption, and a circular wait. The classic case
  is two threads locking two accounts in opposite order during a transfer. To detect it, a thread dump with jcmd
  Thread.print or jstack prints found one Java-level deadlock with the lock cycle, and ThreadMXBean can detect it
  programmatically. To prevent it, I break circular wait by always acquiring locks in a global order, for example by
  account id, use tryLock with a timeout so threads back off, keep critical sections small and never call external code
  while holding a lock. The same idea applies in databases: update rows in a consistent order and keep transactions short.
createdAt: 2026-12-13T00:00:00.000Z
---

## Coffman conditions
Mutual exclusion · Hold-and-wait · No preemption · **Circular wait** (easiest to break).

```java
void transfer(Account a, Account b, long amount) {
    Account first  = a.id() < b.id() ? a : b;   // global lock ordering
    Account second = first == a ? b : a;
    synchronized (first) {
        synchronized (second) {
            a.debit(amount);
            b.credit(amount);
        }
    }
}
```

## Alternatives
- `lock.tryLock(50, MILLISECONDS)` + back-off with jitter.
- Avoid nested locks; use immutable data / message passing / single-writer.

## Detection
- `jcmd <pid> Thread.print` → *"Found one Java-level deadlock"*.
- `ThreadMXBean.findDeadlockedThreads()` in a health check.
- **DB deadlocks**: engine detects and aborts one tx → retry with idempotency; order updates by PK.

Related: **livelock** (threads keep reacting, no progress) and **starvation** (unfair locks, priority).
