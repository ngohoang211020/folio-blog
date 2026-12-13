---
title: Give the time complexity of common Java collections and when you'd choose each.
topic: data-structures
kind: concept
difficulty: easy
tags: [big-o, collections, cheat-sheet]
order: 30
spokenAnswer: >-
  For lookups by key, HashMap and HashSet are O of one on average. When I need ordering, TreeMap and TreeSet are O of log
  n with range queries. ArrayList gives O of one index access and append. ArrayDeque gives O of one at both ends, so it's
  my queue and stack. PriorityQueue is a binary heap: O of log n offer and poll, O of one peek, but contains is O of n.
  For concurrent code: ConcurrentHashMap, ConcurrentSkipListMap for sorted, CopyOnWriteArrayList for read-mostly lists like
  listeners, and BlockingQueues for producer-consumer. I always mention that Big O hides constants: memory layout and
  boxing often matter more, which is why primitive arrays or specialized libraries win in hot paths.
createdAt: 2026-12-13T00:00:00.000Z
---

| Collection | Add | Remove | Get / contains | Notes |
|---|---|---|---|---|
| `ArrayList` | O(1)* | O(n) | O(1) index / O(n) contains | default list |
| `LinkedList` | O(1) | O(1) via iterator | O(n) | rarely the right choice |
| `ArrayDeque` | O(1)* ends | O(1) ends | — | queue/stack |
| `HashMap`/`HashSet` | O(1) avg | O(1) avg | O(1) avg (O(log n) worst, tree bins) | |
| `LinkedHashMap` | O(1) | O(1) | O(1) | ordered; LRU |
| `TreeMap`/`TreeSet` | O(log n) | O(log n) | O(log n) | sorted, range ops |
| `PriorityQueue` | O(log n) | O(log n) poll, O(n) arbitrary | O(1) peek, O(n) contains | binary heap |
| `ConcurrentHashMap` | O(1) | O(1) | O(1) | lock-free reads |
| `ConcurrentSkipListMap` | O(log n) | O(log n) | O(log n) | concurrent + sorted |
| `CopyOnWriteArrayList` | **O(n)** (copy) | O(n) | O(1) | read-mostly |

\* amortized

**Senior nuance:** boxing (`List<Integer>`: 16 B object per element) and cache misses can dominate; for millions of primitives use `int[]`, `IntStream`, or primitive collections (fastutil, Eclipse Collections).
