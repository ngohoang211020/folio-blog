---
title: Explain the Java Memory Model, happens-before and volatile.
topic: concurrency
kind: concept
difficulty: hard
tags: [jmm, volatile, visibility]
order: 10
spokenAnswer: >-
  The Java Memory Model defines when a write by one thread is guaranteed to be visible to another. Without
  synchronization, the compiler and CPU can reorder operations and cache values, so a thread might never see an update.
  Happens-before is the rule set that gives guarantees: unlocking a monitor happens-before a later lock of the same
  monitor, a volatile write happens-before every later read of that variable, thread start and join, and final fields
  after construction. Volatile gives visibility and ordering but not atomicity, so count plus plus on a volatile is still
  a race; for that I use AtomicInteger or LongAdder. A classic use of volatile is a stop flag, or the instance field in
  double-checked locking.
createdAt: 2026-12-13T00:00:00.000Z
---

## Three problems
- **Visibility** — another thread may never see your write (register/cache).
- **Ordering** — reordering by compiler/CPU.
- **Atomicity** — read-modify-write races.

## Happens-before edges
- Program order within a thread.
- Monitor unlock → subsequent lock of the same monitor.
- `volatile` write → subsequent read of the same variable.
- `Thread.start()` → actions in the started thread; thread actions → `join()` returns.
- Final-field freeze at end of constructor (if `this` doesn't escape).
- `java.util.concurrent` handoffs (e.g. `BlockingQueue.put` → `take`, `Future.get`).

```java
class Singleton {
    private static volatile Singleton instance;      // volatile prevents seeing a half-built object
    static Singleton get() {
        var local = instance;
        if (local == null) {
            synchronized (Singleton.class) {
                local = instance;
                if (local == null) instance = local = new Singleton();
            }
        }
        return local;
    }
}
// Simpler: holder idiom or enum singleton.
```

| Need | Tool |
|---|---|
| Visibility of a flag | `volatile boolean` |
| Atomic counter (high contention) | `LongAdder` |
| CAS on a reference | `AtomicReference.compareAndSet` |
| Compound invariants | `synchronized` / `ReentrantLock` |
