---
title: How does HashMap work internally, and what changed in Java 8?
topic: core-java
kind: concept
difficulty: medium
tags: [collections, hashmap, hashing]
order: 10
spokenAnswer: >-
  HashMap is an array of buckets. When I put a key, it calls hashCode, spreads the high bits into the low bits,
  and masks with table size minus one to pick a bucket. Collisions are chained in a linked list, and since Java 8
  a bucket turns into a red-black tree once it has more than eight entries and the table has at least sixty-four
  buckets, so worst-case lookup goes from O of n to O of log n. When size passes capacity times load factor,
  0.75 by default, the table doubles and entries are split between the old index and old index plus old capacity.
  The contract that matters in practice: equal objects must have equal hash codes, keys should be immutable,
  and HashMap is not thread-safe, so for concurrent access I use ConcurrentHashMap.
createdAt: 2026-12-13T00:00:00.000Z
---

## Structure

- `Node<K,V>[] table` — capacity is always a power of two (default 16).
- Index = `(n - 1) & hash`, where `hash = h ^ (h >>> 16)` (spreads high bits so small tables still use them).
- Each bucket: linked list of `Node`s → **treeified** into a red-black tree (`TreeNode`) when the bucket has **> 8** nodes *and* `table.length >= 64` (otherwise it resizes instead). Untreeify at ≤ 6.

## put() flow

1. Lazily allocate the table on first put.
2. Compute index; empty bucket → insert.
3. Otherwise walk the chain: same `hash` **and** `equals` → replace value.
4. Append; treeify if threshold reached.
5. `++size > threshold` (`capacity * loadFactor`) → `resize()` (double). Because capacity is a power of two, each entry either stays at `i` or moves to `i + oldCap` — no rehash needed.

## Gotchas interviewers probe

| Topic | Answer |
|---|---|
| Mutable keys | Changing a field used in `hashCode` after insertion → entry becomes unreachable. |
| `null` | One `null` key allowed (bucket 0); `ConcurrentHashMap` allows none. |
| Iteration order | Not guaranteed; use `LinkedHashMap` (insertion/access order — LRU via `removeEldestEntry`). |
| Concurrency | Concurrent puts can lose updates; pre-Java 8 resize could create a cycle (infinite loop). |
| Initial capacity | Pre-size with `HashMap.newHashMap(expected)` (Java 19+) to avoid resizes. |

```java
// LRU cache in a few lines
class Lru<K, V> extends LinkedHashMap<K, V> {
    private final int max;
    Lru(int max) { super(16, 0.75f, true); this.max = max; }
    @Override protected boolean removeEldestEntry(Map.Entry<K, V> e) { return size() > max; }
}
```

**Follow-ups:** Why power-of-two capacity? How does `ConcurrentHashMap` differ (CAS on empty bin, `synchronized` on bin head, no segment locks since Java 8)?
