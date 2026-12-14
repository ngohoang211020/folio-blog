---
title: What is CAS (compare-and-swap)? How do Atomic classes and LongAdder work, and what is the ABA problem?
topic: concurrency
kind: concept
difficulty: medium
tags: [cas, atomic, lock-free, longadder, aba]
order: 45
spokenAnswer: >-
  Compare-and-swap is a single CPU instruction. On x86 it is lock cmpxchg. It says, atomically: if this memory location
  still holds the value I expect, replace it with a new value. Otherwise, tell me I failed. Atomic classes like
  AtomicInteger and AtomicReference build lock-free algorithms on top of it. You read the current value, compute the new
  one, and try CAS. If another thread won, you loop. No thread is ever blocked or descheduled. That is great at low and
  moderate contention. But under heavy contention, many threads keep failing and retrying on the same cache line, so
  throughput collapses. LongAdder solves that for counters with striping. Each thread mostly updates its own padded
  cell, and sum adds up the cells. So writes scale, but reads are not an exact snapshot. The ABA problem is when a value
  goes from A to B and back to A. A CAS then succeeds, even though the state changed in between. It matters for
  lock-free stacks and pointer reuse. AtomicStampedReference fixes it by doing CAS on a value together with a version.
  In business code, the same idea is optimistic locking with a version column.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**CAS** means "set `x` to `new` only if `x` is still `expected`". The hardware does it atomically. It is the base of every lock-free structure in `java.util.concurrent` (`AtomicXxx`, `ConcurrentHashMap` bin insertion, `AbstractQueuedSynchronizer` state, `ConcurrentLinkedQueue`, `ForkJoinPool` work-stealing). It is **optimistic**. You assume there is no conflict. If there was one, you detect it and retry.

## Under the hood

```java
// Conceptually (performed atomically by the CPU):
boolean compareAndSet(Location loc, int expected, int newValue) {
    if (loc.value == expected) { loc.value = newValue; return true; }
    return false;
}
```

- **x86**: `LOCK CMPXCHG`. The `LOCK` prefix makes the cache line exclusive (MESI "M" state) while it runs. It also acts as a full memory fence.
- **ARMv8.1+**: `CAS`/`CASAL` (LSE atomics). Older ARM uses an `LDXR/STXR` loop (load-linked / store-conditional).
- **Java**: `AtomicInteger.compareAndSet` → `VarHandle.compareAndSet` (or `Unsafe.compareAndSetInt` inside) → a JIT **intrinsic** that emits the instruction above. For the JMM, atomic operations have **volatile semantics**.

### The CAS retry loop

```java
public final int incrementAndGet() {          // how it conceptually works
    for (;;) {
        int current = value;                  // volatile read
        int next = current + 1;
        if (compareAndSet(current, next)) return next;
        // lost the race: another thread changed value — retry with fresh data
    }
}
```

(Modern JDKs actually use `getAndAdd`. On x86 it compiles to a single `LOCK XADD`, with no loop at all. You write the loop pattern for any other kind of update.)

For any other state, use the functional API. But keep the function **pure and cheap**, because it may run several times:

```java
AtomicReference<Limits> ref = new AtomicReference<>(Limits.initial());
ref.updateAndGet(l -> l.withQuota(l.quota() - 1));   // may be called more than once!
```

## Why CAS doesn't scale under heavy contention

Every CAS on the same variable needs exclusive ownership of the **same 64-byte cache line**. Say 32 cores all hit one `AtomicLong`. The line bounces between cores, and most CAS attempts fail and retry. Throughput can fall *below* that of a single thread.

```mermaid
flowchart LR
    subgraph AtomicLong
        C1[Core 1] --> L[(one cache line)]
        C2[Core 2] --> L
        C3[Core 3] --> L
        C4[Core N] --> L
    end
    subgraph LongAdder
        D1[Core 1] --> S1[(Cell 1)]
        D2[Core 2] --> S2[(Cell 2)]
        D3[Core 3] --> S3[(Cell 3)]
        D4[Core N] --> B[(base)]
    end
```

## LongAdder / LongAccumulator

`LongAdder` (Java 8, built on `Striped64`) works like this:

1. It tries CAS on a single `base` field. With no contention, it is done (as cheap as `AtomicLong`).
2. If the CAS fails, it lazily creates a `Cell[]` array. Each thread hashes to a cell (using a per-thread probe) and does CAS on that cell instead.
3. Cells are marked `@Contended`. They are padded so two cells never share a cache line. This avoids **false sharing**.
4. The array doubles when there is contention, up to the number of CPUs.
5. `sum()` = `base + Σ cells`. It is **not atomic**. Updates that happen during the sum may or may not be counted.

| | `AtomicLong` | `LongAdder` |
|---|---|---|
| Write under contention | gets much worse | scales about linearly |
| Read | exact, O(1) | approximate snapshot, O(cells) |
| Memory | 8 bytes + header | grows to ~cores × 128 bytes |
| Use for | sequence numbers, IDs, values you `compareAndSet` | metrics, hit counters, statistics |

Micrometer counters and `ConcurrentHashMap.size()` (`CounterCell`s) use the same striping idea.

`LongAccumulator` extends this to any associative, commutative function. For example, `new LongAccumulator(Long::max, Long.MIN_VALUE)` gives you a concurrent maximum (like peak latency).

## The ABA problem

CAS compares **values**, not **history**.

```mermaid
sequenceDiagram
    participant T1
    participant Top as stack.top
    participant T2
    T1->>Top: read top = A (next = B)
    Note over T1: preempted
    T2->>Top: pop A, pop B, push A (reused node, next = C)
    T1->>Top: CAS(top, A, B) ✔ succeeds!
    Note over Top: top = B — but B was already removed → corruption
```

Take a lock-free stack (a Treiber stack) that reuses or pools its nodes. T1's CAS succeeds because `top` is "A" again. But the structure under it has changed. Java is partly protected here. The GC won't reuse an object's address while T1 still holds a reference to it. So in Java, ABA usually shows up with **object pools**, **integer indices or handles**, or **values that can really repeat** (a balance going 100 → 50 → 100).

Fixes:

- `AtomicStampedReference<V>`: CAS on a (reference, int stamp) pair. Bump the stamp on every write.
- `AtomicMarkableReference<V>`: a (reference, boolean) pair. It is used for logical deletion in lock-free lists.
- Don't reuse nodes. Allocate new immutable ones.

```java
AtomicStampedReference<Node> top = new AtomicStampedReference<>(null, 0);

void push(Node n) {
    int[] stampHolder = new int[1];
    for (;;) {
        Node cur = top.get(stampHolder);
        n.next = cur;
        if (top.compareAndSet(cur, n, stampHolder[0], stampHolder[0] + 1)) return;
    }
}
```

## The same idea at the business level

CAS is **optimistic concurrency**. You use it every day in another form:

```sql
UPDATE product SET stock = stock - 1, version = version + 1
WHERE id = :id AND version = :expectedVersion;   -- 0 rows updated => someone else won, retry/reload
```

JPA `@Version`, DynamoDB `ConditionExpression`, Redis `WATCH/MULTI`, etcd `txn` with `mod_revision`, and S3 `If-Match` ETags are all CAS. And the version column is exactly the "stamp" that solves ABA.

## When to use what

| Need | Choose |
|---|---|
| One counter, low contention, you need the exact value | `AtomicLong` |
| A hot metric counter used by many threads | `LongAdder` |
| Swap an immutable snapshot | `AtomicReference` / `volatile` |
| Update one field inside many objects without wrapping each one | `AtomicLongFieldUpdater` / `VarHandle` (saves memory) |
| Several variables must change together | a lock, or one immutable object behind `AtomicReference` |
| Long critical section / I/O | a lock (a spinning CAS wastes CPU) |

## Production example

A gateway counted requests per route with `ConcurrentHashMap<String, AtomicLong>`. On a 64-vCPU node, the counting alone took ~8% CPU in profiles. `AtomicLong.incrementAndGet` was hot because of cache-line contention. The team switched to `ConcurrentHashMap<String, LongAdder>` with `map.computeIfAbsent(route, r -> new LongAdder()).increment()`. That removed it from the flame graph. Reads happened once per scrape (every 15s), so approximate sums were perfectly fine.

## Common follow-ups

- **"Is lock-free always faster than locks?"** No. Under high contention, a lock that parks waiters can beat a spinning CAS loop. Lock-free guarantees *system-wide progress*, not speed.
- **"Lock-free vs wait-free?"** Lock-free means some thread always makes progress (others may retry forever). Wait-free means *every* thread finishes in a bounded number of steps (for example, `getAndAdd` via `XADD`).
- **"What is false sharing?"** Two unrelated hot variables sit on the same cache line. They cause coherence traffic as if they were shared. Fix it with padding or `@Contended` (outside the JDK, this needs `-XX:-RestrictContended`).
- **"weakCompareAndSet?"** It may fail for no reason and has weaker ordering. It is fine inside a retry loop on ARM/LL-SC, where it avoids an extra loop.

## Pitfalls

- Side effects (logging, I/O, `id++` somewhere else) inside `updateAndGet` lambdas. They may run more than once.
- Using `LongAdder.sum()` for something that must be exact (rate-limit decisions, IDs).
- Two separate atomics that must stay consistent (`count` and `total`). Each one is atomic, but the pair is not.
