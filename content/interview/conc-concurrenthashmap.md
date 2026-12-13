---
title: How is ConcurrentHashMap thread-safe, and how do you do atomic updates with it?
topic: concurrency
kind: concept
difficulty: medium
tags: [concurrenthashmap, collections, atomic]
order: 60
spokenAnswer: >-
  Since Java 8, ConcurrentHashMap uses CAS to insert into an empty bin and synchronizes only on the first node of a
  non-empty bin, so writers to different bins don't block each other, and reads are lock-free using volatile reads.
  Resizing is done cooperatively by multiple threads. Size is tracked with striped counters like LongAdder. The trap is
  doing check-then-act: if not containsKey then put is a race. Instead I use atomic methods like computeIfAbsent, merge,
  and compute. For example, counting words is map dot merge word, one, Integer sum. One caveat: the function in
  computeIfAbsent must be short and must not modify the same map, or it can deadlock or throw.
createdAt: 2026-12-13T00:00:00.000Z
---

## Internals (Java 8+)
- Empty bin → **CAS** insert. Non-empty → `synchronized (firstNode)`.
- Reads: no locks (volatile `Node.val`/`next`).
- Treeification like `HashMap`; cooperative resize with `ForwardingNode`.
- No `null` keys/values (ambiguity of `get` returning null).

## Atomic compound ops

```java
ConcurrentHashMap<String, LongAdder> hits = new ConcurrentHashMap<>();
hits.computeIfAbsent(path, k -> new LongAdder()).increment();

counts.merge(word, 1, Integer::sum);

// ❌ race
if (!map.containsKey(k)) map.put(k, v);
// ✅
map.putIfAbsent(k, v);
```

- `computeIfAbsent` function: keep it fast, no recursion into the same map (can throw `IllegalStateException: Recursive update`).
- Iterators are **weakly consistent** — no `ConcurrentModificationException`.
- `size()` is an estimate under concurrency; `mappingCount()` for long.

**Compare:** `Collections.synchronizedMap` (one lock, compound ops still need external sync) vs `ConcurrentSkipListMap` (sorted, concurrent).
