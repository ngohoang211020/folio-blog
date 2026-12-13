---
title: Which concurrent collections do you know, and how do BlockingQueue and CopyOnWriteArrayList work?
topic: data-structures
kind: concept
difficulty: medium
tags: [concurrent-collections, blockingqueue, copyonwrite, backpressure, producer-consumer, lock-free]
order: 50
spokenAnswer: >-
  The ones I use most are ConcurrentHashMap for shared maps, ConcurrentSkipListMap and Set when I need sorted keys or
  range queries under concurrency, CopyOnWriteArrayList for read-mostly lists, ConcurrentLinkedQueue as a lock-free
  unbounded queue, and the BlockingQueue family for producer-consumer. CopyOnWriteArrayList keeps a volatile array
  reference. Every write takes a lock, copies the whole array, modifies the copy and swaps the reference. Reads and
  iteration take no lock and iterate over a snapshot, so they never throw ConcurrentModificationException. That's
  perfect for listener lists or routing tables that change a few times a day, and terrible for anything written often,
  because each add is O of n plus garbage. A BlockingQueue adds waiting: put blocks when the queue is full and take
  blocks when it's empty, and offer and poll have timeout versions. ArrayBlockingQueue is a bounded ring buffer with one
  lock and two conditions. LinkedBlockingQueue uses separate put and take locks so producers and consumers don't
  contend, but it's unbounded by default, which is a memory risk. SynchronousQueue has zero capacity and hands off
  directly, and DelayQueue releases elements only when their delay expires. My rule is to always use bounded queues so
  that overload turns into backpressure or a fast rejection instead of an OutOfMemoryError.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`java.util.concurrent` offers thread-safe collections built on four techniques:

1. **Fine-grained locking + CAS** — `ConcurrentHashMap`.
2. **Lock-free algorithms** — `ConcurrentLinkedQueue`, `ConcurrentSkipListMap`, `LinkedTransferQueue`.
3. **Copy-on-write** — `CopyOnWriteArrayList`, `CopyOnWriteArraySet`.
4. **Lock + conditions for blocking** — the `BlockingQueue` / `BlockingDeque` family.

Pick by **access pattern** (read/write ratio, ordering, need to wait) and always ask "what happens when producers outpace consumers?".

## The map of options

| Collection | Mechanism | Bounded | Ordering | Use case |
|---|---|---|---|---|
| `ConcurrentHashMap` | CAS + per-bin `synchronized` | no | none | caches, counters, registries |
| `ConcurrentSkipListMap` / `Set` | lock-free skip list | no | sorted | concurrent sorted index, time windows, leaderboards |
| `CopyOnWriteArrayList` / `Set` | copy array on write | no | insertion | listeners, config, routing tables (read much more than write) |
| `ConcurrentLinkedQueue` / `Deque` | lock-free (Michael-Scott queue) | no | FIFO | non-blocking handoff when consumers poll |
| `ArrayBlockingQueue` | one `ReentrantLock`, two `Condition`s, ring buffer | **yes** | FIFO | backpressure between pipeline stages |
| `LinkedBlockingQueue` | separate put and take locks | optional (default `Integer.MAX_VALUE`) | FIFO | high-throughput producer/consumer |
| `LinkedBlockingDeque` | one lock | optional | both ends | work stealing by hand, undo buffers |
| `SynchronousQueue` | direct handoff, no storage | capacity 0 | n/a | `newCachedThreadPool`, rendezvous |
| `PriorityBlockingQueue` | heap + one lock | no | by priority | prioritized jobs (beware starvation) |
| `DelayQueue` | heap of `Delayed`, leader-follower wait | no | by expiry time | retries with delay, TTL expiry |
| `LinkedTransferQueue` | lock-free dual queue | no | FIFO | producer can wait until consumed (`transfer`) |

## CopyOnWriteArrayList in detail

```java
// Simplified from the JDK
public class CopyOnWriteArrayList<E> {
    final transient Object lock = new Object();
    private transient volatile Object[] array;

    public boolean add(E e) {
        synchronized (lock) {                       // writers are serialized
            Object[] es = array;
            Object[] copy = Arrays.copyOf(es, es.length + 1);
            copy[es.length] = e;
            array = copy;                           // volatile write publishes the new snapshot
            return true;
        }
    }

    public E get(int index) { return (E) array[index]; }   // no lock, volatile read
}
```

Properties that follow from this design:

- **Reads**: no locking, O(1) `get`, plain array iteration speed.
- **Writes**: O(n) time and O(n) garbage per write. Adding 10,000 elements one by one copies about 50 million references in total. Use `addAll` to batch.
- **Iterators are snapshots**: they see the array as it was when created, never throw `ConcurrentModificationException`, and `iterator.remove()` throws `UnsupportedOperationException`.
- **Visibility**: a reader sees either the old or the new array, never a half-modified one.
- **Compound ops**: `addIfAbsent` is atomic; `CopyOnWriteArraySet` is built on it (so `add` is O(n)).

```java
@Component
class OrderEventPublisher {
    private final List<OrderListener> listeners = new CopyOnWriteArrayList<>();

    void register(OrderListener l)   { listeners.add(l); }        // rare
    void unregister(OrderListener l) { listeners.remove(l); }     // rare

    void publish(OrderEvent e) {                                  // hot path, many threads
        for (OrderListener l : listeners) {                       // snapshot, no lock
            l.onEvent(e);    // a listener unregistering itself here is safe
        }
    }
}
```

## BlockingQueue in detail

The `BlockingQueue` contract gives four styles for each operation:

| | Throws | Special value | Blocks | Times out |
|---|---|---|---|---|
| Insert | `add(e)` | `offer(e)` returns false | `put(e)` | `offer(e, t, unit)` |
| Remove | `remove()` | `poll()` returns null | `take()` | `poll(t, unit)` |
| Examine | `element()` | `peek()` | n/a | n/a |

### ArrayBlockingQueue vs LinkedBlockingQueue

```mermaid
flowchart LR
    subgraph ABQ["ArrayBlockingQueue (one lock)"]
      direction LR
      P1["producers"] --> L1["lock + notFull / notEmpty"] --> C1["consumers"]
    end
    subgraph LBQ["LinkedBlockingQueue (two locks)"]
      direction LR
      P2["producers"] --> PL["putLock + notFull"] --> Q["linked nodes"] --> TL["takeLock + notEmpty"] --> C2["consumers"]
    end
```

- `ArrayBlockingQueue`: preallocated array, no per-element allocation, one lock shared by producers and consumers. Predictable memory, slightly more contention. Optional fairness.
- `LinkedBlockingQueue`: a node per element (GC pressure), but producers and consumers lock different ends, so throughput is often higher with many threads on both sides. An `AtomicInteger` count coordinates the two locks. **Always pass a capacity.**

```java
// A bounded ingestion pipeline with explicit backpressure and shutdown
public final class IngestPipeline implements AutoCloseable {
    private static final Event POISON = new Event("__poison__", null);
    private final BlockingQueue<Event> queue = new ArrayBlockingQueue<>(10_000);
    private final ExecutorService consumers = Executors.newFixedThreadPool(4,
            Thread.ofPlatform().name("ingest-", 0).factory());

    public IngestPipeline(EventSink sink) {
        for (int i = 0; i < 4; i++) {
            consumers.submit(() -> {
                try {
                    while (true) {
                        Event e = queue.take();                 // blocks while empty
                        if (e == POISON) return null;
                        sink.write(e);
                    }
                } catch (InterruptedException ie) {
                    Thread.currentThread().interrupt();
                    return null;
                }
            });
        }
    }

    /** Returns false when the pipeline is saturated so the caller can shed load (HTTP 429). */
    public boolean submit(Event e) throws InterruptedException {
        return queue.offer(e, 50, TimeUnit.MILLISECONDS);
    }

    @Override public void close() throws InterruptedException {
        for (int i = 0; i < 4; i++) queue.put(POISON);          // one poison pill per consumer
        consumers.shutdown();
        consumers.awaitTermination(30, TimeUnit.SECONDS);
    }
}
```

### The special queues

- **`SynchronousQueue`**: `put` waits until another thread `take`s. Zero capacity means `offer` without a waiting consumer fails, which is exactly why `newCachedThreadPool` creates a new thread whenever no idle one is waiting.
- **`DelayQueue<E extends Delayed>`**: `take()` returns only elements whose `getDelay()` is zero or negative. Internally a `PriorityQueue` ordered by expiry plus a "leader" thread that waits only until the head expires. Good for retry schedulers and session expiry.
- **`PriorityBlockingQueue`**: unbounded; `put` never blocks. Low-priority items can starve.
- **`LinkedTransferQueue`**: `transfer(e)` blocks until a consumer receives it, `tryTransfer` hands off only if a consumer is waiting. Useful when the producer must know the item was picked up.

## Lock-free structures: ConcurrentLinkedQueue and ConcurrentSkipListMap

`ConcurrentLinkedQueue` implements the Michael-Scott algorithm: `head` and `tail` are updated with CAS, and threads help advance a lagging `tail`. No thread ever blocks, but `size()` is **O(n)** and only approximate, and there is no bound, so it gives no backpressure.

`ConcurrentSkipListMap` is a lock-free probabilistic skip list: O(log n) expected for get, put and remove, with sorted iteration and `NavigableMap` methods (`ceilingKey`, `headMap`, `subMap`). Use it when you need what `TreeMap` offers but with concurrent writers, for example a sliding-window rate limiter keyed by timestamp.

```java
ConcurrentSkipListMap<Long, Integer> window = new ConcurrentSkipListMap<>();
window.merge(nowMillis, 1, Integer::sum);
window.headMap(nowMillis - 60_000).clear();     // drop entries older than one minute
int lastMinute = window.values().stream().mapToInt(Integer::intValue).sum();
```

## Choosing

```mermaid
flowchart TD
    A["Shared collection"] --> B{"Key-value?"}
    B -->|yes| C{"Need sorted keys or ranges?"}
    C -->|yes| SK["ConcurrentSkipListMap"]
    C -->|no| CHM["ConcurrentHashMap"]
    B -->|no| D{"Producer-consumer handoff?"}
    D -->|yes| E{"Consumers should block and producers need backpressure?"}
    E -->|yes| BQ["ArrayBlockingQueue or LinkedBlockingQueue with capacity"]
    E -->|no| CLQ["ConcurrentLinkedQueue"]
    D -->|no| F{"Reads vastly outnumber writes?"}
    F -->|yes| COW["CopyOnWriteArrayList"]
    F -->|no| G["Rethink: confine to one thread or guard an ArrayList with a lock"]
```

## Production story

An audit service buffered events in `new LinkedBlockingQueue<>()` (no capacity) before writing them in batches to Elasticsearch. During a cluster slowdown, consumers fell behind; the queue grew to several million events, old-gen filled up, GC pauses reached seconds, and the pod was eventually OOM-killed, losing the whole backlog. The redesign used an `ArrayBlockingQueue(20_000)`, `offer` with a 20 ms timeout on the producer side, a metric and a fallback to a Kafka topic when the offer failed, and `drainTo(batch, 500)` on the consumer side for efficient batching. The next slowdown produced a visible spike in the fallback metric and no data loss.

## Common follow-ups

- **Why does `ConcurrentHashMap` not need a `CopyOnWrite` variant?** It already has lock-free reads with per-bin locking for writes, which scales better than copying.
- **`Collections.synchronizedList` vs `CopyOnWriteArrayList`?** The former locks every call and requires manual locking for iteration; the latter never locks reads but makes writes expensive.
- **How do you drain efficiently?** `drainTo(collection, maxElements)` takes many elements under one lock acquisition.
- **How do you stop consumers blocked in `take()`?** Interrupt them (`shutdownNow`) or send a poison pill per consumer.
- **Is `size()` reliable?** On blocking queues it is exact at that instant but stale immediately; on `ConcurrentLinkedQueue` it is O(n) and approximate.
- **What replaces `Vector` and `Hashtable`?** `ArrayList` plus explicit synchronization or `CopyOnWriteArrayList`; `ConcurrentHashMap`.

## Pitfalls

- `LinkedBlockingQueue` or `PriorityBlockingQueue` with no bound in front of a slower consumer.
- `CopyOnWriteArrayList` for write-heavy data (O(n) per write, garbage storms).
- Check-then-act across two calls (`if (!queue.isEmpty()) queue.remove()`), which races.
- Swallowing `InterruptedException` in consumer loops so shutdown never completes.
- Relying on `size()` of `ConcurrentLinkedQueue` for decisions.
- Assuming a thread-safe collection makes the objects inside it thread-safe.
