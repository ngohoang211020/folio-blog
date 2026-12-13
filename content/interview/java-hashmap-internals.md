---
title: How does HashMap work internally, and what changed in Java 8?
topic: core-java
kind: concept
difficulty: medium
tags: [collections, hashmap, hashing, concurrenthashmap, red-black-tree, data-structures]
order: 10
spokenAnswer: >-
  HashMap is an array of buckets whose length is always a power of two, sixteen by default, allocated lazily on the
  first put. When I put a key, it calls hashCode, XORs the high sixteen bits into the low bits so that small tables
  still benefit from the high bits, and then masks with table length minus one to pick the bucket, which is a cheap
  replacement for modulo. Inside a bucket entries form a linked list, and a lookup compares the cached hash first and
  only then calls equals. Java 8 added treeification: when a single bucket grows beyond eight nodes and the table has
  at least sixty-four buckets, the list becomes a red-black tree, so a badly colliding bucket costs log n instead of n,
  and it turns back into a list at six. If the table is smaller than sixty-four it resizes instead. When size exceeds
  capacity times the load factor, 0.75 by default, the table doubles, and because capacity is a power of two each
  entry either stays at its index or moves to index plus old capacity, so no full rehash is needed. In practice what
  matters is a correct equals and hashCode, immutable keys, pre-sizing large maps, and never sharing a HashMap
  between threads, where I use ConcurrentHashMap instead.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`HashMap` = **power-of-two array of bins** + **hash spreading** + **separate chaining** (linked list, upgraded to a red-black tree in hot bins since Java 8) + **doubling resize at 75% load**. Average O(1) for `get`/`put`; worst case O(log n) per bin since Java 8 (was O(n)). It is not thread-safe; `ConcurrentHashMap` is the concurrent counterpart with a related but lock-striped-per-bin design.

## The data structure

```java
// Simplified from java.util.HashMap (JDK 21)
transient Node<K,V>[] table;     // length is always 2^k
transient int size;
int threshold;                   // capacity * loadFactor, next resize point
final float loadFactor;          // default 0.75f

static class Node<K,V> {
    final int hash;              // cached spread hash: never recomputed
    final K key;
    V value;
    Node<K,V> next;              // chain
}
// TreeNode<K,V> extends LinkedHashMap.Entry -> used when a bin is treeified
```

Key constants:

| Constant | Value | Meaning |
|---|---|---|
| `DEFAULT_INITIAL_CAPACITY` | 16 | table length when created with `new HashMap<>()` |
| `DEFAULT_LOAD_FACTOR` | 0.75 | resize when `size > capacity * 0.75` |
| `TREEIFY_THRESHOLD` | 8 | bin becomes a tree when a list exceeds this |
| `UNTREEIFY_THRESHOLD` | 6 | tree reverts to list (on split during resize) at or below this |
| `MIN_TREEIFY_CAPACITY` | 64 | below this table size, resize instead of treeify |
| `MAXIMUM_CAPACITY` | 2^30 | table length cap |

## Hashing and index calculation

```java
static final int hash(Object key) {
    int h;
    return (key == null) ? 0 : (h = key.hashCode()) ^ (h >>> 16);
}
int index = (table.length - 1) & hash;   // equivalent to hash mod length for power-of-two lengths
```

Why the XOR with `h >>> 16`? With a 16-slot table only the lowest 4 bits pick the bin. Many real `hashCode`s differ mainly in high bits (e.g. `Float` keys, or addresses-like values), so without spreading they would all collide. The XOR folds high bits into low bits cheaply. Why power-of-two? Because `&` is far cheaper than `%`, and it enables the split trick on resize.

## put() flow

```mermaid
flowchart TD
    A["put(k, v)"] --> B["h = hash(k)"]
    B --> C{table null?}
    C -- yes --> D["resize(): allocate 16"]
    C -- no --> E
    D --> E["i = (n - 1) AND h"]
    E --> F{"bin i empty?"}
    F -- yes --> G[place new Node]
    F -- no --> H{"tree bin?"}
    H -- yes --> I[putTreeVal]
    H -- no --> J["walk list: same hash AND equals?"]
    J -- found --> K[replace value, return old]
    J -- not found --> L[append at tail]
    L --> M{"list length > 8?"}
    M -- yes --> N{"table length >= 64?"}
    N -- yes --> O[treeifyBin: red-black tree]
    N -- no --> P[resize instead]
    G --> Q{"++size > threshold?"}
    L --> Q
    Q -- yes --> R["resize(): double"]
```

Notes:

- Since Java 8, new nodes are appended at the **tail**. Java 7 inserted at the head, which during concurrent resizes could reverse lists and create a **cycle**, causing `get` to spin forever at 100% CPU. That famous bug is gone, but concurrent use is still broken (lost updates, inconsistent size).
- `get` is the same walk without modification: compare `hash`, then `==`, then `equals`.

## Resize without rehash

When capacity doubles from `n` to `2n`, the index uses one more bit of the hash. That bit is `hash & oldCap`:

- If 0, the entry stays at index `i`.
- If 1, it moves to `i + oldCap`.

So each old bin is split into a "lo" list and a "hi" list in one pass, preserving relative order. Resize is still O(n) and allocates a new array, which is why pre-sizing matters for big maps.

## Why treeify, and why at 8?

Before Java 8, an attacker could send many keys with the same hash (for example crafted `String` keys in HTTP parameters) and turn every lookup into a linear scan: a classic hash-flooding DoS. With treeification, the worst case per bin is O(log n).

The threshold 8 comes from the javadoc's probability argument: with a good hash and load factor 0.75, bin sizes follow roughly a Poisson distribution with mean around 0.5, so the probability of a bin reaching 8 is in the order of one in ten million. Trees use about twice the memory of list nodes, so they are only worth it in pathological cases. The gap between 8 and 6 provides hysteresis so a bin does not flip back and forth.

Tree ordering uses the hash first, then `compareTo` if keys are `Comparable` and of the same class, then a tie-break by class name and identity hash. So treeification helps most when keys implement `Comparable`.

## Pre-sizing

```java
// Default: grows 16 -> 32 -> 64 -> ... -> 2048 for 1,000 entries, i.e. 7 resizes
Map<String, User> m = new HashMap<>();

// Java 19+: computes capacity so no resize happens for 1,000 entries
Map<String, User> m2 = HashMap.newHashMap(1_000);

// Pre-19 equivalent (common mistake: new HashMap<>(1000) still resizes at 768 entries)
Map<String, User> m3 = new HashMap<>((int) Math.ceil(1_000 / 0.75));
```

`new HashMap<>(1000)` rounds the table to 1024, whose threshold is 768, so inserting 1,000 entries still triggers one resize. That nuance is a nice signal in interviews.

## HashMap vs the family

| | HashMap | LinkedHashMap | TreeMap | ConcurrentHashMap | Hashtable |
|---|---|---|---|---|---|
| Order | none | insertion or access | sorted | none | none |
| get/put | O(1) avg | O(1) avg | O(log n) | O(1) avg | O(1) avg |
| null key / value | 1 key, many values | same | no null key (natural order) | **no nulls** | no nulls |
| Thread-safe | no | no | no | yes, fine-grained | yes, one global lock (legacy) |

`ConcurrentHashMap` (Java 8+) uses the same bin/tree structure but: CAS to insert into an empty bin, `synchronized` on the first node of a non-empty bin, cooperative multi-threaded resize with forwarding nodes, and `LongAdder`-style counter cells for `size()`. It forbids `null` because `get` returning `null` must unambiguously mean "absent" without a race-prone `containsKey`.

## LRU cache with LinkedHashMap

```java
final class LruCache<K, V> extends LinkedHashMap<K, V> {
    private final int maxEntries;
    LruCache(int maxEntries) {
        super(16, 0.75f, true);          // accessOrder = true: get() moves entry to the tail
        this.maxEntries = maxEntries;
    }
    @Override protected boolean removeEldestEntry(Map.Entry<K, V> eldest) {
        return size() > maxEntries;      // evict head (least recently used)
    }
}
```

Fine for single-threaded use; in a service use Caffeine (W-TinyLFU, concurrent, size and TTL bounds).

## Production story

A team stored per-request routing rules in a `static HashMap` populated lazily from multiple Tomcat threads. Under load, a few pods showed occasional "missing rule" errors and the map's `size()` disagreed with what had been inserted: lost updates from concurrent `put`s racing on the same bin and on `++size`. On an older Java 7 runtime the same pattern had once produced a pod stuck at 100% CPU in `HashMap.get`, the resize-cycle bug. The fix was to build the map once at startup and publish it as an immutable `Map.copyOf(...)` behind a `volatile` field, refreshing by swapping the whole reference. No locks on the read path, and no lost updates.

## Common follow-ups

- **"Why load factor 0.75?"** A trade-off between memory (lower load factor means more empty bins) and collision chains (higher means longer chains). 0.75 keeps expected chain length well below 1.
- **"What if `hashCode` is constant?"** Everything lands in one bin; with `Comparable` keys it becomes a tree (O(log n)), otherwise lookups degrade to O(n) with tie-break scanning.
- **"Is iteration order stable?"** Not guaranteed and can change after resize or across JDK versions. `Map.of` deliberately randomizes iteration order per JVM run to catch code that depends on it.
- **"Memory per entry?"** Roughly 32 bytes per `Node` with compressed oops, plus the table slot, plus the key and value objects themselves. Boxed `Integer` keys add 16 bytes each; primitive maps (Eclipse Collections, fastutil) avoid that.
- **"`computeIfAbsent` gotchas?"** Do not modify the same map inside the mapping function; it throws `ConcurrentModificationException` (HashMap, Java 9+) or can deadlock/livelock in older `ConcurrentHashMap` versions.

## Pitfalls

- Mutable keys whose `hashCode` changes after insertion.
- Sharing a `HashMap` across threads, even "read-mostly" with occasional writes.
- Modifying a map while iterating (use `iterator.remove()` or `removeIf`).
- `new HashMap<>(expectedSize)` assuming it avoids resizing.
- Expensive or poorly distributed `hashCode` implementations (e.g. only hashing one low-entropy field).
