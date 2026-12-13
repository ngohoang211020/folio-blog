---
title: ArrayList vs LinkedList vs ArrayDeque — which do you use and why?
topic: data-structures
kind: concept
difficulty: easy
tags: [arraylist, linkedlist, arraydeque, cpu-cache, memory-layout, sequenced-collections]
order: 20
spokenAnswer: >-
  ArrayList is a resizable array. Index access is O of one, appending is amortized O of one because it grows by about
  one and a half times when full, and inserting or removing in the middle is O of n because elements are shifted with a
  System.arraycopy. LinkedList is a doubly linked list. Insert and remove are O of one only when I already hold the
  position through a ListIterator; getting to a position is O of n. Each element is a separate node object with a
  header and three references, so it uses roughly four to six times more memory than an ArrayList slot, and walking it
  means chasing pointers across the heap, which is terrible for CPU caches. That is why in benchmarks ArrayList usually
  wins even for workloads that sound like linked list territory, such as many middle inserts, because copying contiguous
  memory is extremely fast. For queues, stacks and double-ended work I use ArrayDeque, a circular array with O of one at
  both ends, which beats LinkedList and the legacy synchronized Stack class. So my defaults are ArrayList for lists,
  ArrayDeque for queues and stacks, List.of for immutable data, and LinkedList almost never.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **List** → `ArrayList` (pre-size it if you know the size).
- **Queue / stack / deque** → `ArrayDeque`.
- **Immutable list** → `List.of(...)` / `List.copyOf(...)` / `stream.toList()`.
- **LinkedList** → only when you truly need O(1) removal through an iterator on a huge list, which is rare. Big-O favours it on paper; memory layout destroys it in practice.

## How each one is laid out in memory

```mermaid
flowchart LR
    subgraph AL["ArrayList: one contiguous Object[]"]
      direction LR
      a0["ref 0"] --- a1["ref 1"] --- a2["ref 2"] --- a3["ref 3"] --- a4["(spare)"] --- a5["(spare)"]
    end
    subgraph LL["LinkedList: one Node object per element"]
      direction LR
      n0["Node: prev | item | next"] <--> n1["Node: prev | item | next"] <--> n2["Node: prev | item | next"]
    end
```

**ArrayList**: an `Object[] elementData` plus a `size`. A `new ArrayList<>()` starts with a shared empty array and allocates capacity 10 on the first add. When full it grows to roughly `old + old/2` (1.5x) and copies with `Arrays.copyOf`. It never shrinks unless you call `trimToSize()`.

**LinkedList**: `first`, `last`, `size`, and one `Node { E item; Node next; Node prev; }` per element. With compressed oops (heaps up to about 32 GB) a node is about 24 bytes: a 12-byte header plus three 4-byte references, padded to 8. Plus the element object itself, which both lists have to store.

**ArrayDeque**: a circular `Object[]` with `head` and `tail` indices that wrap around. Adding at either end just writes a slot and moves an index. It grows when full (doubling while small, then by 50%). It rejects `null` because `null` is used to mark empty slots and as the "empty" return of `poll()`.

| | ArrayList | LinkedList | ArrayDeque |
|---|---|---|---|
| Per-element overhead (compressed oops) | about 4 B (+ up to 50% spare capacity) | about 24 B node + nothing spare | about 4 B (+ spare) |
| 1M `Integer` elements, list structure only | about 4-6 MB | about 24 MB | about 4-8 MB |
| Memory locality | contiguous refs | nodes scattered across the heap | contiguous refs |
| GC impact | one large array | 1M small objects to trace | one large array |
| `null` elements | allowed | allowed | **not allowed** |

## Operation costs

| Operation | ArrayList | LinkedList | ArrayDeque |
|---|---|---|---|
| `get(i)` / `set(i)` | **O(1)** | O(n), walks from the nearer end | n/a |
| `add(e)` at end | O(1) amortized | O(1) | O(1) amortized |
| `addFirst` / `removeFirst` | O(n) shift | O(1) | **O(1)** |
| insert/remove at index i | O(n - i) shift | O(min(i, n - i)) walk + O(1) link | n/a |
| remove via `Iterator` while iterating | O(n) per removal | **O(1)** | O(n) for middle |
| `contains` | O(n) | O(n) | O(n) |
| `removeIf` (bulk) | O(n) single pass | O(n) | O(n) |
| Iteration speed | fastest | slowest (pointer chasing) | fast |

"O(1) insert" for LinkedList is the big misconception: it is only true once you are standing at the node. `list.add(500_000, x)` first walks about 500,000 nodes, each one a likely cache miss (on the order of 100 ns from main memory), while ArrayList does a single `System.arraycopy` of about 2 MB that runs at memory bandwidth, typically tens of microseconds.

## Why the cache matters more than Big-O

Modern CPUs fetch memory in 64-byte cache lines and prefetch sequential access. Iterating an `ArrayList` reads references in order; the prefetcher stays ahead. Iterating a `LinkedList` jumps to wherever each node was allocated. After a few GC cycles, nodes are spread out, and every `next` is a dependent load the CPU cannot predict. Benchmarks with JMH commonly show ArrayList iteration several times faster, and ArrayList middle inserts competitive up to surprisingly large sizes.

## Code: the idiomatic choices

```java
// List with known size: avoid repeated grow-and-copy
List<OrderLine> lines = new ArrayList<>(request.items().size());
for (var item : request.items()) lines.add(toLine(item));

// Queue for BFS / work list: ArrayDeque, not LinkedList
Deque<Node> queue = new ArrayDeque<>();
queue.offer(root);
while (!queue.isEmpty()) {
    Node n = queue.poll();
    n.children().forEach(queue::offer);
}

// Stack: ArrayDeque, not java.util.Stack (synchronized, extends Vector)
Deque<Character> stack = new ArrayDeque<>();
stack.push('(');
char top = stack.pop();

// Removing while iterating: removeIf is a single O(n) pass for ArrayList
orders.removeIf(o -> o.status() == Status.CANCELLED);

// Immutable results from a stream (Java 16+)
List<String> ids = orders.stream().map(Order::id).toList();
```

### Java 21 sequenced collections

Java 21 (JEP 431) added `SequencedCollection`, so `List`, `Deque` and `LinkedHashSet` share `getFirst()`, `getLast()`, `addFirst()`, `addLast()`, `removeFirst()`, `removeLast()` and `reversed()`. Careful: `ArrayList.addFirst()` exists now but is still **O(n)**. If you call it in a loop, you wanted an `ArrayDeque`.

## The genuine LinkedList use case

The one case where LinkedList wins: a long list where you iterate once and remove or insert many elements at the current position, and you cannot use `removeIf` because the decision depends on neighbours.

```java
ListIterator<Event> it = events.listIterator();
while (it.hasNext()) {
    Event e = it.next();
    if (e.isDuplicateOfPrevious()) it.remove();        // O(1) on LinkedList, O(n) on ArrayList
    else if (e.needsMarker()) it.add(Event.marker());   // O(1) on LinkedList
}
```

Even then, building a new `ArrayList` in a single pass is usually faster and simpler. If you need O(1) removal by key plus ordering (an LRU), use `LinkedHashMap`, which already has an intrusive linked list through its entries.

## Concurrency counterparts

None of the three is thread-safe. Use `CopyOnWriteArrayList` for read-mostly lists, `ConcurrentLinkedQueue` / `ConcurrentLinkedDeque` for lock-free queues, and `ArrayBlockingQueue` / `LinkedBlockingDeque` when you need blocking and bounds. `Collections.synchronizedList` only makes single calls atomic.

## Production story

A matching engine prototype kept pending orders in a `LinkedList` "because we insert in the middle a lot". Profiling showed 70% of time in `LinkedList.node(int)` (the walk to the index) and high GC pressure from millions of `Node` objects with young-gen promotion. Switching to an `ArrayList` with binary search for the insert position (`Collections.binarySearch`) cut CPU per order by about 5x. When the book grew further, they moved to a `TreeMap<Price, ArrayDeque<Order>>`, which is the structure the problem actually called for.

## Common follow-ups

- **Why 1.5x growth and not 2x?** It balances copy frequency against wasted space and allows previously freed blocks to be reused more often. Amortized cost stays O(1) for any constant factor above 1.
- **Does `remove()` shrink the array?** No. Call `trimToSize()` or copy into a new list if a large list drops to a small one.
- **`ArrayDeque` vs `LinkedList` as a `Queue`?** ArrayDeque is faster and lighter; LinkedList allows `null`, which is a bug magnet in queues anyway.
- **Why is `Stack` discouraged?** It extends `Vector`, every method is synchronized, and it exposes index-based methods that break stack semantics.
- **`Arrays.asList` vs `List.of`?** `Arrays.asList` is a fixed-size view over the array (set allowed, add/remove throw, nulls allowed); `List.of` is fully immutable and rejects nulls.

## Pitfalls

- `List<Integer>.remove(1)` removes **index 1**, not the value 1; use `remove(Integer.valueOf(1))`.
- Removing inside a for-each loop throws `ConcurrentModificationException`; use `removeIf` or an explicit `Iterator`.
- `list.get(i)` in a loop over a `LinkedList`: O(n²).
- Forgetting to pre-size huge lists, causing repeated copies and garbage.
- Putting `null` into an `ArrayDeque` (`NullPointerException`).
- Assuming `subList` is a copy; it is a view, and structural changes to the parent invalidate it.
