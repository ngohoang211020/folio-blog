---
title: How does PriorityQueue work internally, and where would you use a heap in backend code?
topic: data-structures
kind: concept
difficulty: medium
tags: [heap, priorityqueue, scheduling]
order: 40
spokenAnswer: >-
  PriorityQueue is a binary min-heap stored in an array: for an element at index i, its children are at two i plus one and
  two i plus two. Offer appends to the end and sifts up, poll moves the last element to the root and sifts down, both O of
  log n, and peek is O of one. Building a heap from a collection is O of n. It's not sorted, iteration order is arbitrary,
  and it's not thread-safe; PriorityBlockingQueue is the concurrent version. In backend systems heaps show up in top-K
  problems, merging sorted streams, scheduling the next timer or delayed job, like DelayQueue or ScheduledThreadPoolExecutor,
  and in algorithms like Dijkstra. For top K largest I keep a min-heap of size K so memory stays bounded.
createdAt: 2026-12-13T00:00:00.000Z
---

```text
index:   0   1   2   3   4   5
heap:   [2,  5,  3,  9,  6,  8]      parent(i) = (i-1)/2, children = 2i+1, 2i+2
```

| Operation | Cost |
|---|---|
| `offer` | O(log n) — sift up |
| `poll` | O(log n) — sift down |
| `peek` | O(1) |
| `remove(Object)` / `contains` | O(n) |
| heapify (`new PriorityQueue<>(collection)`) | O(n) |

```java
// Next job to run: earliest deadline first
PriorityQueue<Job> jobs = new PriorityQueue<>(Comparator.comparing(Job::runAt));

// Top K largest with bounded memory
PriorityQueue<Long> minHeap = new PriorityQueue<>();
for (long v : stream) { minHeap.offer(v); if (minHeap.size() > k) minHeap.poll(); }
```

**Where the JDK uses heaps:** `ScheduledThreadPoolExecutor` (delayed work queue), `DelayQueue`, `Timer`.
