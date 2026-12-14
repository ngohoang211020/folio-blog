---
title: How is ConcurrentHashMap thread-safe, and how do you do atomic updates with it?
topic: concurrency
kind: concept
difficulty: medium
tags: [concurrenthashmap, collections, atomic, cas, longadder]
order: 60
spokenAnswer: >-
  Since Java eight, ConcurrentHashMap no longer uses the old sixteen segments. It is an array of bins, like HashMap. To
  insert into an empty bin, it uses a CAS. For a non-empty bin, it synchronizes only on the first node of that bin. So
  writers to different bins never block each other. Reads take no lock at all. They rely on volatile reads of the table
  and of each node's value and next pointer. That gives a happens-before edge with the write that published them.
  Resizing is cooperative. Threads that hit a forwarding node help move bins to the new table. The size is kept in
  striped counter cells, the same idea as LongAdder. So size is only an estimate while writes are in flight. The trap is
  check-then-act code, like if not containsKey then put. Each call is atomic, but the pair is not. So I use the atomic
  methods: putIfAbsent, computeIfAbsent, compute and merge. Counting words is just merge word, one, Integer sum. There
  are some caveats. The remapping function runs while it holds the bin lock. So it must be short, must not do IO, and
  must never touch the same map. And null keys and values are not allowed.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`ConcurrentHashMap` (CHM) gives you thread safety with **fine-grained locking per bin**, **lock-free reads**, and **atomic compound operations** (`compute`, `merge`, `computeIfAbsent`, `putIfAbsent`). Each single operation is atomic. A sequence of operations is not. The senior part of the answer is knowing three things. Which operation fits each update pattern. What runs under the lock. And what "weakly consistent" iteration and an approximate `size()` mean for your code.

## Internals (Java 8 and later)

The Java 7 design used 16 `Segment`s by default. Each one was a small hash table protected by a `ReentrantLock`. So at most 16 writers could work at the same time. Java 8 rewrote it:

- **Table**: `volatile Node<K,V>[] table`, with a power-of-two length. The default capacity is 16, and it resizes at 0.75 of capacity. (The constructor's load factor only affects the initial sizing.)
- **Hash spreading**: `(h ^ (h >>> 16)) & HASH_BITS`. This way the high bits affect the bucket index, and the sign bit stays free for special node types.
- **Insert into an empty bin**: a single CAS on the table slot. No lock.
- **Insert into a non-empty bin**: `synchronized (firstNodeOfBin)`. Only threads that hit the same bin compete.
- **Reads (`get`)**: no locks. `Node.val` and `Node.next` are `volatile`, and table slots are read with volatile semantics. So a reader always sees a fully built node.
- **Treeification**: when a bin reaches 8 nodes and the table has at least 64 slots, the list becomes a `TreeBin` (a red-black tree). That turns worst-case lookups from O(n) into O(log n). It turns back into a list at 6. A `TreeBin` has a small internal read-write lock, so readers can still proceed.
- **Resize**: the table doubles when the count passes the threshold. Some threads touch a bin that has already moved. They see a `ForwardingNode` (hash `MOVED = -1`). Instead of waiting, they **help transfer** a stride of bins (at least 16). Readers that meet a forwarding node just follow it to the new table.
- **Counting**: there is a `baseCount` updated by CAS. Once CAS contention shows up, there is also an array of `CounterCell`s. This is the same striping idea as `LongAdder`. `size()` adds them up, so it is an estimate under concurrent writes.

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

In a single-threaded `HashMap`, `get(k) == null` has two meanings. But you can tell them apart with `containsKey(k)`. In a concurrent map, another thread can change the mapping between those two calls. So you can't tell them apart anymore. CHM forbids `null`. When `get` returns `null`, it always means "absent".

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

Here are the fixes, by what you want to do:

| Intent | Method | Notes |
|---|---|---|
| Insert if absent, the value is already built | `putIfAbsent(k, v)` | returns the existing value or `null` |
| Insert lazily, build only if absent | `computeIfAbsent(k, fn)` | fn runs at most once while the key is absent |
| Update only if present | `computeIfPresent(k, fn)` | return `null` to remove |
| Combine with the existing value | `merge(k, v, fn)` | ideal for counters and accumulators |
| Any read-modify-write | `compute(k, fn)` | fn gets `(key, oldValueOrNull)` |
| Optimistic replace | `replace(k, expected, newV)` | works like CAS, retry in a loop |
| Conditional remove | `remove(k, expected)` | removes only if it still maps to expected |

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

`LongAdder` beats `merge(k, 1L, Long::sum)` when many threads hit **the same key**. `merge` synchronizes on the bin. `LongAdder.increment()` spreads updates across striped cells.

## What runs under the lock

`compute`, `computeIfAbsent` (when the key is absent), `computeIfPresent` and `merge` run your function **while holding the bin's monitor**. That has some effects:

- Other writers to that bin wait for your function. This includes unrelated keys that hash to the same bin. Keep the function short and CPU-only.
- **No IO** inside it. No HTTP call, no DB load. For a loading cache, use Caffeine. It handles per-key loading, async refresh and eviction properly.
- **Never change the same map** inside the function. Since Java 9, many such cases fail fast with `IllegalStateException("Recursive update")`. On Java 8, a recursive `computeIfAbsent` (the classic memoized Fibonacci) could spin forever.
- If fn returns `null`, nothing is stored. The next call runs fn again.

Here is a useful detail. Since Java 9, `computeIfAbsent` on a key that is **already present** checks the first node without locking. So read-mostly memoization through `computeIfAbsent` is cheap.

## Iteration, size and bulk operations

- **Iterators are weakly consistent**. They never throw `ConcurrentModificationException`. They show the state at some point at or after they were created. They may or may not show concurrent updates. And they never return an element twice.
- `size()` returns an `int` estimate. `mappingCount()` returns a `long`. Do not build logic like "if size is below the limit, then put" on them.
- Parallel bulk operations take a `parallelismThreshold`. When the map is larger than it, they use the common `ForkJoinPool`.

```java
long total = inventory.reduceValuesToLong(10_000, Stock::quantity, 0L, Long::sum);
String firstExpired = sessions.search(10_000, (id, s) -> s.isExpired() ? id : null);
```

## Comparison

| | `HashMap` | `synchronizedMap` | `Hashtable` | `ConcurrentHashMap` | `ConcurrentSkipListMap` |
|---|---|---|---|---|---|
| Thread-safe | no | one lock | one lock | per bin | lock-free |
| Reads block | n/a | yes | yes | no | no |
| Atomic compound ops | no | only with an external lock | no | yes | yes |
| Iteration | fail-fast | fail-fast, lock by hand | fail-fast | weakly consistent | weakly consistent |
| `null` allowed | yes | yes | no | no | no |
| Ordering | none | none | none | none | sorted |
| get / put | O(1) | O(1) + lock | O(1) + lock | O(1) | O(log n) |

## Production story

A rate limiter kept per-tenant counters as `AtomicInteger` values in a `ConcurrentHashMap`. The code did `get(tenant)`. On `null`, it called `put(tenant, new AtomicInteger())`, then `incrementAndGet()`. Right after a deploy there was a burst of traffic. Two threads raced on the first request for a tenant. One counter overwrote the other, and increments were lost. So some tenants briefly got close to double their quota. A cleanup job also removed idle entries with `remove(key)`. Sometimes it deleted a counter that had just been created again. The fix was `computeIfAbsent(tenant, t -> new LongAdder()).increment()`, plus conditional removal with `remove(key, expectedValue)`. Later, the team moved to Caffeine with `expireAfterAccess`, so they no longer wrote eviction by hand.

## Common follow-ups

- **Is a value put by one thread visible to a later `get` in another thread?** Yes. A finished update happens-before a later read of that key. So the value is safely published.
- **Is the value object thread-safe now?** No. CHM protects the mapping, not the inside of a mutable value. Store immutable values, or thread-safe ones like `LongAdder`.
- **Why not `Collections.synchronizedMap`?** It uses one lock for everything. Reads block. And iteration needs a manual `synchronized(map)`.
- **How does a concurrent resize avoid losing writes?** The transferring thread locks each bin while it copies it. Then it installs a `ForwardingNode`. Writers that see it help with the transfer and retry on the new table.
- **When is `ConcurrentSkipListMap` better?** When you need sorted keys or range queries (`headMap`, `ceilingKey`) under concurrency, and you accept O(log n).
- **Can CHM deadlock?** Not on its own. But say a `compute` function calls another map's `compute`, and two threads do this in opposite orders. That can deadlock.

## Pitfalls

- Check-then-act sequences (`containsKey` then `put`, `get` then `put`).
- Slow or IO-heavy work inside `computeIfAbsent`. It blocks the whole bin.
- Recursive updates of the same map from inside a mapping function.
- Mutable keys whose `hashCode` changes after insertion.
- Using `size()` or `isEmpty()` to make correctness decisions.
- Using CHM as an unbounded cache with no eviction. It grows until OOM.
- Expecting iteration to be a consistent snapshot.
