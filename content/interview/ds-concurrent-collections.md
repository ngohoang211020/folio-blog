---
title: Which concurrent collections do you know, and how do BlockingQueue and CopyOnWriteArrayList work?
topic: data-structures
kind: concept
difficulty: medium
tags: [concurrent-collections, blockingqueue, copyonwrite, backpressure, producer-consumer, lock-free]
order: 50
spokenAnswer: >-
  The ones I use most are these. ConcurrentHashMap for shared maps. ConcurrentSkipListMap and Set when I need sorted
  keys or range queries under concurrency. CopyOnWriteArrayList for lists that are mostly read. ConcurrentLinkedQueue as
  a lock-free, unbounded queue. And the BlockingQueue family for producer and consumer work. CopyOnWriteArrayList keeps
  a volatile array reference. Every write takes a lock, copies the whole array, changes the copy, and swaps the
  reference. Reads and iteration take no lock. They walk over a snapshot, so they never throw
  ConcurrentModificationException. That is perfect for listener lists or routing tables that change a few times a day.
  It is terrible for anything written often, because each add costs O of n plus garbage. A BlockingQueue adds waiting.
  Put blocks when the queue is full, and take blocks when it is empty. Offer and poll have timeout versions.
  ArrayBlockingQueue is a bounded ring buffer with one lock and two conditions. LinkedBlockingQueue uses separate put
  and take locks, so producers and consumers don't fight. But it is unbounded by default, which is a memory risk.
  SynchronousQueue has zero capacity and hands items off directly. DelayQueue releases elements only when their delay
  expires. My rule is to always use bounded queues. Then overload turns into backpressure or a fast rejection, not an
  OutOfMemoryError.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`java.util.concurrent` gives you thread-safe collections. They are built on four techniques:

1. **Fine-grained locking + CAS**: `ConcurrentHashMap`.
2. **Lock-free algorithms**: `ConcurrentLinkedQueue`, `ConcurrentSkipListMap`, `LinkedTransferQueue`.
3. **Copy-on-write**: `CopyOnWriteArrayList`, `CopyOnWriteArraySet`.
4. **Lock + conditions for blocking**: the `BlockingQueue` / `BlockingDeque` family.

Pick one by **access pattern**. Think about the read/write ratio, the ordering, and whether threads need to wait. And always ask: "What happens when producers are faster than consumers?"

## The map of options

| Collection | Mechanism | Bounded | Ordering | Use case |
|---|---|---|---|---|
| `ConcurrentHashMap` | CAS + per-bin `synchronized` | no | none | caches, counters, registries |
| `ConcurrentSkipListMap` / `Set` | lock-free skip list | no | sorted | concurrent sorted index, time windows, leaderboards |
| `CopyOnWriteArrayList` / `Set` | copy the array on write | no | insertion | listeners, config, routing tables (many more reads than writes) |
| `ConcurrentLinkedQueue` / `Deque` | lock-free (Michael-Scott queue) | no | FIFO | non-blocking handoff when consumers poll |
| `ArrayBlockingQueue` | one `ReentrantLock`, two `Condition`s, ring buffer | **yes** | FIFO | backpressure between pipeline stages |
| `LinkedBlockingQueue` | separate put and take locks | optional (default `Integer.MAX_VALUE`) | FIFO | high-throughput producer/consumer |
| `LinkedBlockingDeque` | one lock | optional | both ends | hand-made work stealing, undo buffers |
| `SynchronousQueue` | direct handoff, no storage | capacity 0 | n/a | `newCachedThreadPool`, rendezvous |
| `PriorityBlockingQueue` | heap + one lock | no | by priority | prioritized jobs (watch out for starvation) |
| `DelayQueue` | heap of `Delayed`, leader-follower wait | no | by expiry time | delayed retries, TTL expiry |
| `LinkedTransferQueue` | lock-free dual queue | no | FIFO | the producer can wait until the item is consumed (`transfer`) |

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

This design gives you these properties:

- **Reads**: no locking, O(1) `get`, and the speed of plain array iteration.
- **Writes**: O(n) time and O(n) garbage for each write. If you add 10,000 elements one by one, you copy about 50 million references in total. Use `addAll` to batch them.
- **Iterators are snapshots**: they see the array as it was when they were created. They never throw `ConcurrentModificationException`. And `iterator.remove()` throws `UnsupportedOperationException`.
- **Visibility**: a reader sees either the old array or the new one. It never sees a half-changed array.
- **Compound ops**: `addIfAbsent` is atomic. `CopyOnWriteArraySet` is built on it, so its `add` is O(n).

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

The `BlockingQueue` contract gives you four styles for each operation:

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

- `ArrayBlockingQueue`: the array is allocated up front, so there is no allocation per element. Producers and consumers share one lock. You get predictable memory, but a bit more contention. Fairness is optional.
- `LinkedBlockingQueue`: it creates a node for each element, which adds GC pressure. But producers and consumers lock different ends. So throughput is often higher when many threads work on both sides. An `AtomicInteger` count coordinates the two locks. **Always pass a capacity.**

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

- **`SynchronousQueue`**: `put` waits until another thread calls `take`. It has zero capacity, so `offer` fails if no consumer is waiting. That is exactly why `newCachedThreadPool` creates a new thread whenever no idle thread is waiting.
- **`DelayQueue<E extends Delayed>`**: `take()` returns only elements whose `getDelay()` is zero or negative. Inside, it uses a `PriorityQueue` ordered by expiry. A "leader" thread waits only until the head expires. It works well for retry schedulers and session expiry.
- **`PriorityBlockingQueue`**: it is unbounded, so `put` never blocks. Low-priority items can starve.
- **`LinkedTransferQueue`**: `transfer(e)` blocks until a consumer receives the item. `tryTransfer` hands off only if a consumer is already waiting. This helps when the producer must know that someone picked up the item.

## Lock-free structures: ConcurrentLinkedQueue and ConcurrentSkipListMap

`ConcurrentLinkedQueue` implements the Michael-Scott algorithm. It updates `head` and `tail` with CAS, and threads help move a lagging `tail` forward. No thread ever blocks. But `size()` is **O(n)** and only approximate. There is also no bound, so it gives you no backpressure.

`ConcurrentSkipListMap` is a lock-free, probabilistic skip list. Get, put, and remove are O(log n) on average. You also get sorted iteration and the `NavigableMap` methods (`ceilingKey`, `headMap`, `subMap`). Use it when you need what `TreeMap` gives you, but with concurrent writers. One example is a sliding-window rate limiter keyed by timestamp.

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

An audit service buffered events in `new LinkedBlockingQueue<>()` (no capacity). Then it wrote them in batches to Elasticsearch. One day the cluster slowed down, and the consumers fell behind. The queue grew to several million events. Old-gen filled up, and GC pauses reached seconds. In the end, the pod was OOM-killed, and the whole backlog was lost. The redesign had a few parts. It used an `ArrayBlockingQueue(20_000)`. The producer called `offer` with a 20 ms timeout. When the offer failed, it updated a metric and fell back to a Kafka topic. The consumer used `drainTo(batch, 500)` for efficient batching. The next slowdown showed a clear spike in the fallback metric, and no data was lost.

## Common follow-ups

- **Why doesn't `ConcurrentHashMap` need a `CopyOnWrite` variant?** It already has lock-free reads and per-bin locks for writes. That scales better than copying.
- **`Collections.synchronizedList` vs `CopyOnWriteArrayList`?** The first locks every call, and you must lock by hand when you iterate. The second never locks reads, but makes writes expensive.
- **How do you drain efficiently?** `drainTo(collection, maxElements)` takes many elements with a single lock acquisition.
- **How do you stop consumers blocked in `take()`?** Interrupt them (`shutdownNow`), or send one poison pill per consumer.
- **Is `size()` reliable?** On blocking queues, it is exact at that moment but stale right after. On `ConcurrentLinkedQueue`, it is O(n) and approximate.
- **What replaces `Vector` and `Hashtable`?** For `Vector`, use `ArrayList` with explicit synchronization, or `CopyOnWriteArrayList`. For `Hashtable`, use `ConcurrentHashMap`.

## Pitfalls

- Putting a `LinkedBlockingQueue` or `PriorityBlockingQueue` with no bound in front of a slower consumer.
- Using `CopyOnWriteArrayList` for write-heavy data (O(n) per write, storms of garbage).
- Check-then-act across two calls (`if (!queue.isEmpty()) queue.remove()`). This is a race.
- Swallowing `InterruptedException` in consumer loops, so shutdown never finishes.
- Making decisions based on `size()` of a `ConcurrentLinkedQueue`.
- Thinking a thread-safe collection makes the objects inside it thread-safe.
