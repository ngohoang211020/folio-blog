---
title: What is CAS (compare-and-swap)? How do Atomic classes and LongAdder work, and what is the ABA problem?
topic: concurrency
kind: concept
difficulty: medium
tags: [cas, atomic, lock-free]
order: 45
spokenAnswer: >-
  Compare-and-swap is a CPU instruction that atomically sets a memory location to a new value only if it still holds the
  expected value. Atomic classes like AtomicInteger build lock-free operations on it: read the value, compute the new one,
  and CAS in a loop until it succeeds. No thread ever blocks, but under heavy contention many CAS attempts fail and spin,
  burning CPU. LongAdder solves that for counters by spreading updates across several cells and summing them on read, so
  it scales much better for write-heavy metrics, at the cost of a slightly stale sum. The ABA problem is when a value
  changes from A to B and back to A, so CAS succeeds even though the state changed in between; it matters for lock-free
  data structures, and AtomicStampedReference fixes it by pairing the value with a version.
createdAt: 2026-12-13T00:00:00.000Z
---

```java
// What incrementAndGet does conceptually
int prev, next;
do {
    prev = value.get();
    next = prev + 1;
} while (!value.compareAndSet(prev, next));   // retry on contention
```

| Class | Use |
|---|---|
| `AtomicInteger/Long` | counters, sequence ids (low–medium contention) |
| `LongAdder` / `LongAccumulator` | hot counters/metrics (high contention) |
| `AtomicReference` | swap immutable snapshots (config reload) |
| `AtomicStampedReference` | CAS + version → avoids ABA |
| `VarHandle` | low-level CAS/fences on fields (JDK 9+) |

## Lock-free ≠ wait-free
Lock-free: *some* thread always progresses. Under extreme contention individual threads can still retry many times.

```java
private final AtomicReference<Config> config = new AtomicReference<>(Config.load());
void reload() { config.set(Config.load()); }          // readers always see a full snapshot
Config current() { return config.get(); }
```
