---
title: What is CAS (compare-and-swap)? How do Atomic classes and LongAdder work, and what is the ABA problem?
topic: concurrency
kind: concept
difficulty: medium
tags: [cas, atomic, lock-free, longadder, aba]
order: 45
spokenAnswer: >-
  Compare-and-swap is a single CPU instruction, lock cmpxchg on x86, that atomically says: if this memory location
  still holds the value I expect, replace it with a new value, otherwise tell me I failed. Atomic classes like
  AtomicInteger and AtomicReference build lock-free algorithms on it: read the current value, compute the new one, try
  CAS, and loop if another thread won. No thread is ever blocked or descheduled, which is great at low and moderate
  contention, but under heavy contention many threads keep failing and retrying on the same cache line, so throughput
  collapses. LongAdder solves that for counters by striping: each thread mostly updates its own padded Cell, and sum()
  adds the cells, so writes scale but reads are not an exact snapshot. The ABA problem is when a value goes from A to B
  and back to A, so a CAS succeeds even though the state changed in between; it matters for lock-free stacks and pointer
  reuse, and AtomicStampedReference fixes it by CASing a value together with a version. In business code the same idea
  is optimistic locking with a version column.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**CAS** = "set `x` to `new` only if `x` is still `expected`", done atomically by hardware. It is the foundation of every lock-free structure in `java.util.concurrent` (`AtomicXxx`, `ConcurrentHashMap` bin insertion, `AbstractQueuedSynchronizer` state, `ConcurrentLinkedQueue`, `ForkJoinPool` work-stealing). It is **optimistic**: assume no conflict, detect and retry if there was one.

## Under the hood

```java
// Conceptually (performed atomically by the CPU):
boolean compareAndSet(Location loc, int expected, int newValue) {
    if (loc.value == expected) { loc.value = newValue; return true; }
    return false;
}
```

- **x86**: `LOCK CMPXCHG` — the `LOCK` prefix makes the cache line exclusive (MESI "M" state) for the duration; it also acts as a full memory fence.
- **ARMv8.1+**: `CAS`/`CASAL` (LSE atomics); older ARM uses an `LDXR/STXR` (load-linked / store-conditional) loop.
- **Java**: `AtomicInteger.compareAndSet` → `VarHandle.compareAndSet` (or `Unsafe.compareAndSetInt` internally) → a JIT **intrinsic** emitting the instruction above. Atomic operations have **volatile semantics** for the JMM.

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

(Modern JDKs actually use `getAndAdd`, which compiles to a single `LOCK XADD` on x86 — no loop at all. The loop pattern is what you write for arbitrary updates.)

For arbitrary state, use the functional API — but keep the function **pure and cheap**, because it may run several times:

```java
AtomicReference<Limits> ref = new AtomicReference<>(Limits.initial());
ref.updateAndGet(l -> l.withQuota(l.quota() - 1));   // may be called more than once!
```

## Why CAS doesn't scale under heavy contention

Every CAS on the same variable needs exclusive ownership of the **same 64-byte cache line**. With 32 cores hammering one `AtomicLong`, the line ping-pongs between cores; most CAS attempts fail and retry. Throughput can fall *below* a single thread.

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

`LongAdder` (Java 8, from `Striped64`):

1. Try CAS on a single `base` field. No contention → done (as cheap as `AtomicLong`).
2. On CAS failure, lazily create a `Cell[]` array; each thread hashes (via a per-thread probe) to a cell and CASes that cell instead.
3. Cells are annotated `@Contended` — padded so two cells never share a cache line (avoids **false sharing**).
4. The array doubles on contention, up to the number of CPUs.
5. `sum()` = `base + Σ cells` — **not atomic**: concurrent updates during summation may or may not be included.

| | `AtomicLong` | `LongAdder` |
|---|---|---|
| Write under contention | degrades badly | scales ~linearly |
| Read | exact, O(1) | approximate snapshot, O(cells) |
| Memory | 8 bytes + header | grows to ~cores × 128 bytes |
| Use for | sequence numbers, IDs, values you `compareAndSet` | metrics, hit counters, statistics |

Micrometer counters and `ConcurrentHashMap.size()` (`CounterCell`s) use the same striping idea.

`LongAccumulator` generalizes it to any associative, commutative function: `new LongAccumulator(Long::max, Long.MIN_VALUE)` for a concurrent maximum (e.g. peak latency).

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

In a lock-free stack (Treiber stack) with node reuse/pooling, T1's CAS succeeds because `top` is "A" again, yet the structure underneath changed. Java is partly protected because the GC won't reuse an object's address while T1 still holds a reference to it — ABA in Java usually appears with **object pools**, **integer indices/handles**, or **values that legitimately repeat** (a balance going 100 → 50 → 100).

Fixes:

- `AtomicStampedReference<V>`: CAS on (reference, int stamp) pair; bump the stamp every write.
- `AtomicMarkableReference<V>`: (reference, boolean) — used for logical deletion in lock-free lists.
- Don't reuse nodes; allocate new immutable ones.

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

JPA `@Version`, DynamoDB `ConditionExpression`, Redis `WATCH/MULTI`, etcd `txn` with `mod_revision`, S3 `If-Match` ETags — all are CAS. And the version column is exactly the "stamp" that solves ABA.

## When to use what

| Need | Choose |
|---|---|
| Single counter, low contention, need exact value | `AtomicLong` |
| Hot metric counter across many threads | `LongAdder` |
| Swap an immutable snapshot | `AtomicReference` / `volatile` |
| Update one field inside many objects without wrapping each | `AtomicLongFieldUpdater` / `VarHandle` (saves memory) |
| Multiple variables must change together | a lock, or one immutable object behind `AtomicReference` |
| Long critical section / I/O | a lock (spinning CAS wastes CPU) |

## Production example

A gateway counted requests per route with `ConcurrentHashMap<String, AtomicLong>`. On a 64-vCPU node the counting alone took ~8% CPU in profiles (`AtomicLong.incrementAndGet` hot, cache-line contention). Switching to `ConcurrentHashMap<String, LongAdder>` with `map.computeIfAbsent(route, r -> new LongAdder()).increment()` removed it from the flame graph. Reads happened once per scrape (every 15s), so approximate sums were perfectly fine.

## Common follow-ups

- **"Is lock-free always faster than locks?"** No. Under high contention, a lock that parks waiters can beat a spinning CAS loop; lock-free guarantees *system-wide progress*, not speed.
- **"Lock-free vs wait-free?"** Lock-free: some thread always makes progress (others may retry forever). Wait-free: *every* thread finishes in a bounded number of steps (e.g. `getAndAdd` via `XADD`).
- **"What is false sharing?"** Two independent hot variables on the same cache line cause coherence traffic as if they were shared; fix with padding / `@Contended` (needs `-XX:-RestrictContended` outside the JDK).
- **"weakCompareAndSet?"** May fail spuriously and has weaker ordering; fine inside a retry loop on ARM/LL-SC, where it avoids an extra loop.

## Pitfalls

- Side effects (logging, I/O, `id++` elsewhere) inside `updateAndGet` lambdas — they may run multiple times.
- Using `LongAdder.sum()` for something that must be exact (rate-limit decisions, IDs).
- Two separate atomics that must stay consistent (`count` and `total`) — each is atomic, the pair is not.
