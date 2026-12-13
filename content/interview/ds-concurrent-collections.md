---
title: Which concurrent collections do you know, and how do BlockingQueue and CopyOnWriteArrayList work?
topic: data-structures
kind: concept
difficulty: medium
tags: [concurrent-collections, blockingqueue, copyonwrite]
order: 50
spokenAnswer: >-
  The main ones are ConcurrentHashMap for maps, ConcurrentSkipListMap and Set when I need sorted concurrent access,
  CopyOnWriteArrayList for read-mostly lists, ConcurrentLinkedQueue as a lock-free unbounded queue, and the BlockingQueue
  family for producer-consumer. CopyOnWriteArrayList copies the whole array on every write, so reads are lock-free and
  iterators never throw ConcurrentModificationException, perfect for listener lists, but terrible for frequent writes.
  BlockingQueues make producers wait when full and consumers wait when empty: ArrayBlockingQueue is bounded with one lock,
  LinkedBlockingQueue has separate put and take locks and is unbounded by default, which is a memory risk, SynchronousQueue
  hands off directly with zero capacity, and DelayQueue releases elements after a delay. I always prefer bounded queues to
  get backpressure.
createdAt: 2026-12-13T00:00:00.000Z
---

| Collection | Mechanism | Use case |
|---|---|---|
| `ConcurrentHashMap` | CAS + per-bin locks | shared caches, counters |
| `ConcurrentSkipListMap/Set` | lock-free skip list | sorted concurrent index, time windows |
| `CopyOnWriteArrayList` | copy array on write | listeners, config lists (read ≫ write) |
| `ConcurrentLinkedQueue/Deque` | lock-free (Michael–Scott) | non-blocking work queues |
| `ArrayBlockingQueue` | bounded, single lock | backpressure between stages |
| `LinkedBlockingQueue` | two locks; **unbounded by default** | executor queues (set a capacity!) |
| `SynchronousQueue` | direct hand-off | `newCachedThreadPool` |
| `DelayQueue` / `PriorityBlockingQueue` | heap | scheduling, retries with delay |
| `LinkedTransferQueue` | hand-off or enqueue | high-throughput pipelines |

```java
BlockingQueue<Event> q = new ArrayBlockingQueue<>(10_000);
// producer
if (!q.offer(event, 50, TimeUnit.MILLISECONDS)) metrics.dropped.increment();   // explicit backpressure
// consumer
Event e = q.take();
```

**Avoid:** `Collections.synchronizedList` for compound operations without external locking; legacy `Vector`/`Hashtable`.
