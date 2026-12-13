---
title: How is HashSet implemented, and how do HashMap, LinkedHashMap and TreeMap differ?
topic: data-structures
kind: concept
difficulty: medium
tags: [hashset, hashmap, treemap, linkedhashmap]
order: 10
spokenAnswer: >-
  HashSet is just a wrapper around a HashMap: each element is stored as a key with a shared dummy value, so add, remove and
  contains are average O of one and depend on good hashCode and equals. LinkedHashMap extends HashMap with a doubly linked
  list through the entries, so iteration follows insertion order, or access order, which makes it a natural LRU cache.
  TreeMap is a red-black tree ordered by the keys' compareTo or a Comparator, so operations are O of log n, but you get
  sorted iteration and navigation methods like floorKey, ceilingKey and subMap, which are great for time ranges or
  leaderboards. TreeMap uses compareTo instead of equals for key identity, so the two must be consistent. Same split for
  sets: HashSet, LinkedHashSet and TreeSet.
createdAt: 2026-12-13T00:00:00.000Z
---

```java
// java.util.HashSet (simplified)
private transient HashMap<E, Object> map;
private static final Object PRESENT = new Object();
public boolean add(E e) { return map.put(e, PRESENT) == null; }
```

| | HashMap | LinkedHashMap | TreeMap |
|---|---|---|---|
| Structure | array of buckets (+ tree bins) | HashMap + doubly linked list | red-black tree |
| get/put | O(1) avg | O(1) avg | O(log n) |
| Order | none | insertion or access | sorted by key |
| `null` key | 1 allowed | 1 allowed | ✗ (with natural ordering) |
| Extras | — | `removeEldestEntry` (LRU) | `floorKey`, `ceilingEntry`, `headMap`, `subMap` |
| Key contract | `hashCode`/`equals` | same | `compareTo` / `Comparator` |

```java
// Find the price tier for a quantity
TreeMap<Integer, BigDecimal> tiers = new TreeMap<>(Map.of(1, p1, 100, p2, 1000, p3));
BigDecimal unitPrice = tiers.floorEntry(quantity).getValue();
```

**Thread-safe counterparts:** `ConcurrentHashMap`, `ConcurrentSkipListMap` (sorted), `ConcurrentHashMap.newKeySet()`.
