---
title: How does PriorityQueue work internally, and where would you use a heap in backend code?
topic: data-structures
kind: concept
difficulty: medium
tags: [heap, priorityqueue, scheduling, top-k, delayqueue, k-way-merge]
order: 40
spokenAnswer: >-
  PriorityQueue is a binary min-heap stored in a plain array. For the element at index i, the children are at two i plus
  one and two i plus two, and the parent is at i minus one divided by two, so there are no node objects. The invariant
  is only that every parent is less than or equal to its children, according to natural ordering or a Comparator, which
  means the root is the minimum but the array is not sorted, and iterating it gives an arbitrary order. Offer puts the
  new element at the end and sifts it up, poll moves the last element to the root and sifts it down, both O of log n,
  and peek is O of one. Contains and removing an arbitrary element are O of n because there's no index. Building a heap
  from an existing collection is O of n with bottom-up heapify. It isn't thread-safe; PriorityBlockingQueue is the
  concurrent version, and DelayQueue and ScheduledThreadPoolExecutor use heaps internally to find the next due task. In
  backend code I use heaps for top-K queries, where I keep a min-heap of size K so memory stays bounded while streaming,
  for merging K sorted streams or files, for scheduling the next timer or retry, and for things like Dijkstra or load
  balancing to the least loaded node. The main gotcha is mutating an element's priority while it's in the heap, which
  silently breaks the ordering.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A heap answers exactly one question fast: **"what is the smallest (or largest) element right now?"** `PriorityQueue<E>` is a binary min-heap in an `Object[]`, with O(log n) `offer`/`poll`, O(1) `peek`, O(n) heapify, and O(n) `contains`/`remove(Object)`. It is not sorted, not stable, and not thread-safe. In backend systems heaps power **top-K**, **K-way merge**, **timers and delayed jobs**, **shortest path**, and **least-loaded selection**.

## The array layout

A complete binary tree maps neatly onto an array, filled level by level, left to right:

```text
index:    0   1   2   3   4   5   6
heap:   [ 2,  5,  3,  9,  6,  8,  7 ]

parent(i) = (i - 1) >>> 1        left(i) = 2i + 1        right(i) = 2i + 2

                2
              /   \
             5     3
            / \   / \
           9   6 8   7
```

Invariant: `heap[parent(i)] <= heap[i]` for every i. Siblings are not ordered relative to each other, so `[2, 5, 3, ...]` is a valid heap even though 5 > 3. That is why iteration and `toString()` look unsorted.

The JDK `PriorityQueue` starts with capacity 11 and grows by doubling while small (under 64) and by 50% after that. No node objects, so memory is just the array of references.

## Operations under the hood

### offer: sift up

```mermaid
flowchart TD
    A["offer(x): place x at index size"] --> B{"x < parent?"}
    B -->|yes| C["swap x with parent, move up one level"]
    C --> B
    B -->|"no, or reached root"| D["done: O(log n) swaps at most"]
```

### poll: sift down

```mermaid
flowchart TD
    A["poll(): save root, move last element to index 0"] --> B{"element > smaller child?"}
    B -->|yes| C["swap with the smaller child, move down"]
    C --> B
    B -->|"no, or reached a leaf"| D["return saved root: O(log n)"]
```

A simplified implementation makes it concrete:

```java
/** Minimal int min-heap: the same algorithm the JDK PriorityQueue uses. */
final class IntMinHeap {
    private int[] a = new int[16];
    private int size;

    void offer(int x) {
        if (size == a.length) a = Arrays.copyOf(a, size * 2);
        int i = size++;
        while (i > 0) {                                  // sift up
            int p = (i - 1) >>> 1;
            if (a[p] <= x) break;
            a[i] = a[p];                                  // move parent down instead of swapping
            i = p;
        }
        a[i] = x;
    }

    int poll() {
        if (size == 0) throw new NoSuchElementException();
        int min = a[0];
        int x = a[--size];
        int i = 0, half = size >>> 1;                     // nodes below half have children
        while (i < half) {                                // sift down
            int c = 2 * i + 1;
            if (c + 1 < size && a[c + 1] < a[c]) c++;     // pick the smaller child
            if (x <= a[c]) break;
            a[i] = a[c];
            i = c;
        }
        a[i] = x;
        return min;
    }

    int peek() { if (size == 0) throw new NoSuchElementException(); return a[0]; }
}
```

### Heapify in O(n)

`new PriorityQueue<>(collection)` does not insert one by one (which would be O(n log n)). It copies the array and sifts down every non-leaf node from `size/2 - 1` back to 0. Most nodes are near the bottom and move only a level or two, so the total work sums to O(n).

## Complexity summary

| Operation | Cost | Note |
|---|---|---|
| `offer` / `add` | O(log n) | sift up |
| `poll` / `remove()` | O(log n) | sift down |
| `peek` / `element()` | O(1) | root |
| `contains` / `remove(Object)` | O(n) | linear scan, then sift |
| heapify from a collection | O(n) | bottom-up |
| draining with `poll` until empty | O(n log n) | that is heapsort |
| iteration / `toArray` | O(n) | arbitrary order, not sorted |

## Using it in Java

```java
// Max-heap: reverse the comparator
PriorityQueue<Integer> maxHeap = new PriorityQueue<>(Comparator.reverseOrder());

// Earliest deadline first, ties broken by sequence for FIFO fairness (heaps are not stable)
record Job(String id, Instant runAt, long seq) {}
PriorityQueue<Job> jobs = new PriorityQueue<>(
        Comparator.comparing(Job::runAt).thenComparingLong(Job::seq));

// Comparator pitfall: (a, b) -> a - b overflows for large values. Use Integer.compare or Comparator.comparingInt.
```

## Backend use cases

### 1. Top-K from a stream with bounded memory

Keep a **min-heap of size K**: the root is the smallest of the current top K, so any new element bigger than the root replaces it. Time O(n log K), memory O(K), and it works on unbounded streams.

```java
static List<ProductSales> topK(Iterable<ProductSales> stream, int k) {
    PriorityQueue<ProductSales> heap =
            new PriorityQueue<>(k + 1, Comparator.comparingLong(ProductSales::units));
    for (ProductSales s : stream) {
        if (heap.size() < k) {
            heap.offer(s);
        } else if (s.units() > heap.peek().units()) {     // only beats the current K-th best
            heap.poll();
            heap.offer(s);
        }
    }
    List<ProductSales> result = new ArrayList<>(heap);
    result.sort(Comparator.comparingLong(ProductSales::units).reversed());
    return result;
}
```

### 2. K-way merge of sorted sources

Merging K sorted files, Kafka partitions replayed by timestamp, or paginated results from K shards: put the head of each source in a heap, poll the smallest, then push the next element from the same source. O(N log K) for N total elements. This is the core of external sort and of LSM-tree compaction in databases like RocksDB and Cassandra.

```mermaid
sequenceDiagram
    participant S1 as Shard 1 cursor
    participant S2 as Shard 2 cursor
    participant H as Min-heap (one head per shard)
    participant O as Output
    S1->>H: push head (t=10)
    S2->>H: push head (t=7)
    H->>O: poll t=7 (from shard 2)
    S2->>H: push next from shard 2 (t=12)
    H->>O: poll t=10 (from shard 1)
    S1->>H: push next from shard 1 (t=11)
```

### 3. Timers, delayed jobs and retries

- `ScheduledThreadPoolExecutor` keeps tasks in a `DelayedWorkQueue`, a heap ordered by trigger time. Workers wait on the head until it is due.
- `DelayQueue` wraps a `PriorityQueue` of `Delayed` elements; `take()` blocks until the head expires.
- Netty's `HashedWheelTimer` and Kafka's purgatory use timing wheels instead, which give O(1) insert for very large numbers of timers with coarse precision. Heaps are the simpler, precise choice up to hundreds of thousands of timers.

```java
record RetryTask(String messageId, long dueAtNanos, int attempt) implements Delayed {
    public long getDelay(TimeUnit unit) {
        return unit.convert(dueAtNanos - System.nanoTime(), TimeUnit.NANOSECONDS);
    }
    public int compareTo(Delayed other) {
        return Long.compare(getDelay(TimeUnit.NANOSECONDS), other.getDelay(TimeUnit.NANOSECONDS));
    }
}

DelayQueue<RetryTask> retries = new DelayQueue<>();
retries.put(new RetryTask("msg-42", System.nanoTime() + Duration.ofSeconds(30).toNanos(), 1));
RetryTask due = retries.take();      // blocks until the earliest task is due
```

### 4. Graph and selection problems

Dijkstra's shortest path (route costs between warehouses, network latency graphs), A* search, Huffman coding, "assign the job to the least loaded worker" (heap keyed by current load), and running median (one max-heap plus one min-heap).

## PriorityQueue vs alternatives

| Need | Use |
|---|---|
| Repeated min/max with inserts, duplicates allowed | `PriorityQueue` |
| Min/max **and** fast removal or update by key, no duplicates | `TreeSet` / `TreeMap` (O(log n) remove) |
| Thread-safe, unbounded priority work queue | `PriorityBlockingQueue` |
| Elements released at a time | `DelayQueue`, `ScheduledExecutorService` |
| Millions of coarse timers | timing wheel |
| Sorted output of a static list once | just `List.sort` |

## Production story

A job scheduler stored pending jobs in a `PriorityQueue<Job>` ordered by `nextRunAt`. When a user rescheduled a job, the code mutated `job.nextRunAt` in place. The heap was never told, so the job stayed in its old position: some jobs ran hours late, others ran early, and occasionally `poll()` returned a job that was not the earliest. The fix was to make `Job` immutable and treat reschedule as `remove(job)` followed by `offer(updatedJob)`. Because `remove(Object)` is O(n) and the queue had grown to about 200,000 entries, they then switched to a `TreeSet` ordered by `(nextRunAt, jobId)`, which gives O(log n) removal, and a `HashMap<JobId, Job>` index to find the current entry.

## Common follow-ups

- **How do you make a max-heap?** Pass `Comparator.reverseOrder()` or a reversed comparator.
- **How do you update a priority?** Remove and re-insert (O(n) for `PriorityQueue`), or use an indexed heap or a `TreeSet`.
- **Why is building a heap O(n)?** Sift-down cost is proportional to height, and most nodes are near the leaves; the sum converges to about 2n.
- **Is `PriorityQueue` stable?** No; equal-priority elements come out in no particular order. Add a sequence number as a tie-breaker.
- **Top-K largest: why a min-heap and not a max-heap?** A min-heap of size K lets you discard non-candidates in O(1) by comparing to the root and keeps memory at O(K). A max-heap of all n elements needs O(n) memory.
- **Does `PriorityQueue` allow nulls?** No, and elements must be mutually comparable or you get a `ClassCastException`.

## Pitfalls

- Expecting `iterator()`, `toString()` or a for-each loop to be sorted.
- Mutating fields used by the comparator while the element is in the heap.
- `(a, b) -> a - b` comparators that overflow.
- Using `contains`/`remove(Object)` in a hot loop on a large heap.
- Sharing a `PriorityQueue` across threads without synchronization.
- Unbounded `PriorityBlockingQueue` as an executor queue, where low-priority work starves and memory grows.
