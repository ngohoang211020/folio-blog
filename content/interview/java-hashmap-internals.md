---
title: How does HashMap work internally, and what changed in Java 8?
topic: core-java
kind: concept
difficulty: medium
tags: [collections, hashmap, hashing, concurrenthashmap, red-black-tree, data-structures]
order: 10
spokenAnswer: >-
  HashMap is an array of buckets. Its length is always a power of two, sixteen by default, and it is allocated lazily
  on the first put. When I put a key, it calls hashCode. It XORs the high sixteen bits into the low bits, so small
  tables still benefit from the high bits. Then it masks with table length minus one to pick the bucket. That is a
  cheap replacement for modulo. Inside a bucket, entries form a linked list. A lookup compares the cached hash first,
  and only then calls equals. Java 8 added treeification. When one bucket grows beyond eight nodes, and the table has at
  least sixty four buckets, the list becomes a red-black tree. So a badly colliding bucket costs log n instead of n. It
  turns back into a list at six. If the table is smaller than sixty four, it resizes instead. When the size goes over
  capacity times the load factor, 0.75 by default, the table doubles. Because capacity is a power of two, each entry
  either stays at its index or moves to index plus old capacity. So no full rehash is needed. In practice, what matters
  is a correct equals and hashCode, immutable keys, and pre-sizing large maps. And I never share a HashMap between
  threads. There I use ConcurrentHashMap instead.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`HashMap` = **a power-of-two array of bins** + **hash spreading** + **separate chaining** (a linked list, upgraded to a red-black tree in hot bins since Java 8) + **a doubling resize at 75% load**. `get`/`put` are O(1) on average. Since Java 8, the worst case per bin is O(log n) (it used to be O(n)). It is not thread-safe. `ConcurrentHashMap` is the concurrent version. It has a related design, but it locks per bin.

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
| `DEFAULT_INITIAL_CAPACITY` | 16 | table length when you create it with `new HashMap<>()` |
| `DEFAULT_LOAD_FACTOR` | 0.75 | resize when `size > capacity * 0.75` |
| `TREEIFY_THRESHOLD` | 8 | a bin becomes a tree when a list goes over this |
| `UNTREEIFY_THRESHOLD` | 6 | a tree turns back into a list (on split during resize) at or below this |
| `MIN_TREEIFY_CAPACITY` | 64 | below this table size, resize instead of treeify |
| `MAXIMUM_CAPACITY` | 2^30 | the cap on table length |

## Hashing and index calculation

```java
static final int hash(Object key) {
    int h;
    return (key == null) ? 0 : (h = key.hashCode()) ^ (h >>> 16);
}
int index = (table.length - 1) & hash;   // equivalent to hash mod length for power-of-two lengths
```

Why the XOR with `h >>> 16`? With a 16-slot table, only the lowest 4 bits pick the bin. Many real `hashCode`s differ mostly in the high bits (for example `Float` keys, or values that look like addresses). Without spreading, they would all collide. The XOR folds the high bits into the low bits, and it is cheap. Why a power of two? Because `&` is much cheaper than `%`. It also makes the split trick on resize possible.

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

- Since Java 8, new nodes go at the **tail**. Java 7 inserted them at the head. During concurrent resizes, that could reverse lists and create a **cycle**. Then `get` would spin forever at 100% CPU. That famous bug is gone. But concurrent use is still broken (lost updates, wrong size).
- `get` does the same walk without changing anything. It compares `hash`, then `==`, then `equals`.

## Resize without rehash

When capacity doubles from `n` to `2n`, the index uses one more bit of the hash. That bit is `hash & oldCap`:

- If it is 0, the entry stays at index `i`.
- If it is 1, the entry moves to `i + oldCap`.

So each old bin splits into a "lo" list and a "hi" list in one pass, and the relative order stays the same. A resize is still O(n), and it allocates a new array. That is why pre-sizing matters for big maps.

## Why treeify, and why at 8?

Before Java 8, an attacker could send many keys with the same hash (for example, crafted `String` keys in HTTP parameters). That turned every lookup into a linear scan. This is a classic hash-flooding DoS. With treeification, the worst case per bin is O(log n).

The threshold of 8 comes from a probability argument in the javadoc. With a good hash and a load factor of 0.75, bin sizes roughly follow a Poisson distribution with a mean of about 0.5. So the chance that a bin reaches 8 is about one in ten million. Trees use about twice the memory of list nodes. So they are only worth it in pathological cases. The gap between 8 and 6 adds hysteresis, so a bin does not flip back and forth.

Tree ordering uses the hash first. Next it uses `compareTo`, if keys are `Comparable` and of the same class. Last, it breaks ties by class name and identity hash. So treeification helps most when keys implement `Comparable`.

## Pre-sizing

```java
// Default: grows 16 -> 32 -> 64 -> ... -> 2048 for 1,000 entries, i.e. 7 resizes
Map<String, User> m = new HashMap<>();

// Java 19+: computes capacity so no resize happens for 1,000 entries
Map<String, User> m2 = HashMap.newHashMap(1_000);

// Pre-19 equivalent (common mistake: new HashMap<>(1000) still resizes at 768 entries)
Map<String, User> m3 = new HashMap<>((int) Math.ceil(1_000 / 0.75));
```

`new HashMap<>(1000)` rounds the table up to 1024. Its threshold is 768. So inserting 1,000 entries still causes one resize. Knowing this detail is a nice signal in interviews.

## HashMap vs the family

| | HashMap | LinkedHashMap | TreeMap | ConcurrentHashMap | Hashtable |
|---|---|---|---|---|---|
| Order | none | insertion or access | sorted | none | none |
| get/put | O(1) avg | O(1) avg | O(log n) | O(1) avg | O(1) avg |
| null key / value | 1 key, many values | same | no null key (natural order) | **no nulls** | no nulls |
| Thread-safe | no | no | no | yes, fine-grained | yes, one global lock (legacy) |

`ConcurrentHashMap` (Java 8+) uses the same bin and tree structure, with some differences. It uses CAS to insert into an empty bin. It uses `synchronized` on the first node of a non-empty bin. Resizing is shared by many threads, with forwarding nodes. And `size()` uses `LongAdder`-style counter cells. It forbids `null`, because `get` returning `null` must clearly mean "absent". Otherwise you would need a `containsKey` call, which can race.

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

This is fine for single-threaded use. In a service, use Caffeine (W-TinyLFU, concurrent, size and TTL bounds).

## Production story

A team stored per-request routing rules in a `static HashMap`. Several Tomcat threads filled it lazily. Under load, a few pods showed "missing rule" errors now and then. The map's `size()` also disagreed with what had been inserted. These were lost updates, from concurrent `put`s racing on the same bin and on `++size`. On an older Java 7 runtime, the same pattern once left a pod stuck at 100% CPU in `HashMap.get`. That was the resize-cycle bug. The fix was to build the map once at startup. They published it as an immutable `Map.copyOf(...)` behind a `volatile` field. To refresh, they swapped the whole reference. No locks on the read path, and no lost updates.

## Common follow-ups

- **"Why a load factor of 0.75?"** It is a trade-off between memory and collision chains. A lower load factor means more empty bins. A higher one means longer chains. 0.75 keeps the expected chain length well below 1.
- **"What if `hashCode` is constant?"** Everything lands in one bin. With `Comparable` keys, it becomes a tree (O(log n)). Otherwise, lookups drop to O(n), with tie-break scanning.
- **"Is iteration order stable?"** It is not guaranteed. It can change after a resize or across JDK versions. `Map.of` randomizes iteration order on purpose for each JVM run, to catch code that depends on it.
- **"Memory per entry?"** About 32 bytes per `Node` with compressed oops. Add the table slot, plus the key and value objects. Boxed `Integer` keys add 16 bytes each. Primitive maps (Eclipse Collections, fastutil) avoid that.
- **"`computeIfAbsent` gotchas?"** Don't modify the same map inside the mapping function. In HashMap (Java 9+), it throws `ConcurrentModificationException`. In older `ConcurrentHashMap` versions, it can deadlock or livelock.

## Pitfalls

- Mutable keys whose `hashCode` changes after insertion.
- Sharing a `HashMap` across threads, even a "mostly read" one with occasional writes.
- Changing a map while you iterate over it (use `iterator.remove()` or `removeIf`).
- Using `new HashMap<>(expectedSize)` and assuming it avoids resizing.
- Slow or poorly distributed `hashCode` implementations (for example, hashing only one low-entropy field).
