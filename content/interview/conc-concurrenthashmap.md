---
title: How is ConcurrentHashMap thread-safe, and how do you do atomic updates with it?
topic: concurrency
kind: concept
difficulty: medium
tags: [concurrenthashmap, collections, atomic, cas, longadder]
order: 60
spokenAnswer: >-
  Since Java 8, ConcurrentHashMap no longer uses the old sixteen segments. It is an array of bins like HashMap. To insert
  into an empty bin it uses a CAS, and for a non-empty bin it synchronizes only on the first node of that bin, so writers
  to different bins never block each other. Reads take no lock at all; they rely on volatile reads of the table and of
  each node's value and next pointer, which gives a happens-before edge with the write that published them. Resizing is
  cooperative: threads that hit a forwarding node help move bins to the new table. The size is kept in striped counter
  cells, the same idea as LongAdder, so size is only an estimate while writes are in flight. The trap is check-then-act
  code like if not containsKey then put; each call is atomic but the pair is not. So I use the atomic methods,
  putIfAbsent, computeIfAbsent, compute and merge. Counting words is just merge word, one, Integer sum. The caveats are
  that the remapping function runs while holding the bin lock, so it must be short, must not do IO and must never touch
  the same map, and null keys and values are not allowed.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`ConcurrentHashMap` (CHM) gives you thread safety with **fine-grained locking per bin**, **lock-free reads**, and **atomic compound operations** (`compute`, `merge`, `computeIfAbsent`, `putIfAbsent`). Individual operations are atomic; sequences of operations are not. The senior part of the answer is knowing which operation fits each update pattern, what runs under the lock, and what "weakly consistent" iteration and an approximate `size()` mean for your code.

## Internals (Java 8 and later)

The Java 7 design used 16 `Segment`s by default, each a small `ReentrantLock`-protected hash table, so at most 16 writers could proceed concurrently. Java 8 rewrote it:

- **Table**: `volatile Node<K,V>[] table`, power-of-two length, default capacity 16, resize threshold at 0.75 of capacity (the constructor's load factor only influences initial sizing).
- **Hash spreading**: `(h ^ (h >>> 16)) & HASH_BITS`, so high bits influence the bucket index and the sign bit stays free for special node types.
- **Insert into an empty bin**: a single CAS on the table slot. No lock.
- **Insert into a non-empty bin**: `synchronized (firstNodeOfBin)`. Only threads hitting the same bin contend.
- **Reads (`get`)**: no locks. `Node.val` and `Node.next` are `volatile`, and table slots are read with volatile semantics, so a reader always sees a fully constructed node.
- **Treeification**: when a bin reaches 8 nodes and the table has at least 64 slots, the list becomes a `TreeBin` (red-black tree), turning worst-case lookups from O(n) into O(log n). It converts back at 6. A `TreeBin` has a small internal read-write lock so readers still proceed.
- **Resize**: the table doubles when the count passes the threshold. Threads that touch a bin already moved see a `ForwardingNode` (hash `MOVED = -1`) and **help transfer** a stride of bins (at least 16) instead of waiting. Readers that meet a forwarding node simply follow it to the new table.
- **Counting**: a `baseCount` updated by CAS, plus an array of `CounterCell`s once CAS contention is detected, the same striping idea as `LongAdder`. `size()` sums them, so it is an estimate under concurrent writes.

```mermaid
flowchart TD
    P["put(k, v)"] --> H["spread hash and compute index"]
    H --> T{"table initialized?"}
    T -->|no| I["initTable via CAS on sizeCtl"] --> H
    T -->|yes| E{"bin empty?"}
    E -->|yes| C["CAS new Node into slot"]
    C -->|"CAS failed"| E
    C -->|ok| A["addCount, maybe resize"]
    E -->|no| F{"first node is MOVED?"}
    F -->|yes| HT["helpTransfer, retry on new table"] --> H
    F -->|no| S["synchronized on first node, walk list or TreeBin"]
    S --> TR{"bin size at least 8?"}
    TR -->|yes| TB["treeifyBin"] --> A
    TR -->|no| A
```

### Why no `null` keys or values

In a single-threaded `HashMap`, `get(k) == null` is ambiguous, but you can disambiguate with `containsKey(k)`. In a concurrent map another thread can change the mapping between those two calls, so the ambiguity cannot be resolved. CHM forbids `null`: `get` returning `null` always means "absent".

## Atomic compound operations

Every single method call on CHM is atomic. A sequence of calls is not.

```java
// BROKEN: two atomic calls, but the pair is a race (double init, lost value)
if (!cache.containsKey(key)) {
    cache.put(key, load(key));
}

// BROKEN: read-modify-write across two calls loses increments
counts.put(word, counts.getOrDefault(word, 0L) + 1);
```

The fixes, by intent:

| Intent | Method | Notes |
|---|---|---|
| Insert if absent, value already built | `putIfAbsent(k, v)` | returns the existing value or `null` |
| Insert lazily, build only if absent | `computeIfAbsent(k, fn)` | fn runs at most once while the key is absent |
| Update only if present | `computeIfPresent(k, fn)` | return `null` to remove |
| Combine with existing value | `merge(k, v, fn)` | ideal for counters and accumulators |
| Arbitrary read-modify-write | `compute(k, fn)` | fn gets `(key, oldValueOrNull)` |
| Optimistic replace | `replace(k, expected, newV)` | CAS-style, retry in a loop |
| Conditional remove | `remove(k, expected)` | removes only if still mapped to expected |

```java
// Word count: atomic per key
ConcurrentHashMap<String, Long> counts = new ConcurrentHashMap<>();
words.parallelStream().forEach(w -> counts.merge(w, 1L, Long::sum));

// Hot counter: keep the increment off the bin lock entirely
ConcurrentHashMap<String, LongAdder> hits = new ConcurrentHashMap<>();
hits.computeIfAbsent(path, k -> new LongAdder()).increment();

// Concurrent multimap: create the inner set once, then add concurrently
ConcurrentHashMap<String, Set<String>> followers = new ConcurrentHashMap<>();
followers.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(followerId);

// Optimistic loop when you need old and new values outside a lambda
Price old, updated;
do {
    old = prices.get(sku);
    updated = old.applyDiscount(pct);
} while (!prices.replace(sku, old, updated));
```

`LongAdder` beats `merge(k, 1L, Long::sum)` when many threads hit **the same key**, because `merge` synchronizes on the bin while `LongAdder.increment()` spreads updates across striped cells.

## What runs under the lock

`compute`, `computeIfAbsent` (when the key is absent), `computeIfPresent` and `merge` execute your function **while holding the bin's monitor**. Consequences:

- Other writers to that bin, including unrelated keys that hash to it, wait for your function. Keep it short and CPU-only.
- **No IO** inside it: no HTTP call, no DB load. For a loading cache use Caffeine, which handles per-key loading, async refresh and eviction properly.
- **Never modify the same map** inside the function. Since Java 9 many such cases fail fast with `IllegalStateException("Recursive update")`; on Java 8 a recursive `computeIfAbsent` (the classic memoized Fibonacci) could spin forever.
- If fn returns `null`, nothing is stored, and the next call runs fn again.

A useful detail: since Java 9, `computeIfAbsent` on a key that is **already present** checks the first node without locking, so read-mostly memoization through `computeIfAbsent` is cheap.

## Iteration, size and bulk operations

- **Iterators are weakly consistent**: never throw `ConcurrentModificationException`, reflect the state at some point at or after creation, may or may not show concurrent updates, and never return an element twice.
- `size()` returns an `int` estimate; `mappingCount()` returns a `long`. Do not build control flow like "if size below limit then put" on them.
- Parallel bulk operations take a `parallelismThreshold` and use the common `ForkJoinPool` when the map is larger than it.

```java
long total = inventory.reduceValuesToLong(10_000, Stock::quantity, 0L, Long::sum);
String firstExpired = sessions.search(10_000, (id, s) -> s.isExpired() ? id : null);
```

## Comparison

| | `HashMap` | `synchronizedMap` | `Hashtable` | `ConcurrentHashMap` | `ConcurrentSkipListMap` |
|---|---|---|---|---|---|
| Thread-safe | no | one lock | one lock | per bin | lock-free |
| Reads block | n/a | yes | yes | no | no |
| Atomic compound ops | no | only with external lock | no | yes | yes |
| Iteration | fail-fast | fail-fast, lock manually | fail-fast | weakly consistent | weakly consistent |
| `null` allowed | yes | yes | no | no | no |
| Ordering | none | none | none | none | sorted |
| get / put | O(1) | O(1) + lock | O(1) + lock | O(1) | O(log n) |

## Production story

A rate limiter kept per-tenant counters as `AtomicInteger` values in a `ConcurrentHashMap`. The code did `get(tenant)`, and on `null` called `put(tenant, new AtomicInteger())`, then `incrementAndGet()`. In the burst right after a deploy, two threads raced on the first request for a tenant, one counter overwrote the other, and increments were lost, so some tenants briefly got close to double their quota. A cleanup job also removed idle entries with `remove(key)`, occasionally deleting a counter that had just been recreated. The fix was `computeIfAbsent(tenant, t -> new LongAdder()).increment()` and conditional removal with `remove(key, expectedValue)`. Later the team moved to Caffeine with `expireAfterAccess`, so eviction was no longer hand-written.

## Common follow-ups

- **Is a value put by one thread visible to a later `get` in another?** Yes. A completed update happens-before a subsequent retrieval of that key, so the value is safely published.
- **Is the value object thread-safe now?** No. CHM protects the mapping, not the internals of a mutable value. Store immutable values, or thread-safe ones like `LongAdder`.
- **Why not `Collections.synchronizedMap`?** One lock for everything, reads block, and iteration needs manual `synchronized(map)`.
- **How does a concurrent resize avoid losing writes?** The transferring thread locks each bin while copying it and then installs a `ForwardingNode`; writers that see it help with the transfer and retry on the new table.
- **When is `ConcurrentSkipListMap` better?** When you need sorted keys or range queries (`headMap`, `ceilingKey`) under concurrency and accept O(log n).
- **Can CHM deadlock?** Not on its own, but a `compute` function that calls another map's `compute`, taken in opposite orders by two threads, can.

## Pitfalls

- Check-then-act sequences (`containsKey` then `put`, `get` then `put`).
- Slow or IO-heavy work inside `computeIfAbsent`, which blocks the whole bin.
- Recursive updates of the same map from inside a mapping function.
- Mutable keys whose `hashCode` changes after insertion.
- Using `size()` or `isEmpty()` for correctness decisions.
- Using CHM as an unbounded cache with no eviction; it grows until OOM.
- Expecting iteration to be a consistent snapshot.
