---
title: ArrayList vs LinkedList vs ArrayDeque — which do you use and why?
topic: data-structures
kind: concept
difficulty: easy
tags: [arraylist, linkedlist, arraydeque, cpu-cache, memory-layout, sequenced-collections]
order: 20
spokenAnswer: >-
  ArrayList is a resizable array. Index access is O of one. Appending is amortized O of one, because it grows by about
  one and a half times when it is full. Inserting or removing in the middle is O of n, because elements get shifted with
  a System arraycopy. LinkedList is a doubly linked list. Insert and remove are O of one only when I already hold the
  position through a ListIterator. Getting to a position is O of n. Each element is a separate node object, with a
  header and three references. So it uses roughly four to six times more memory than an ArrayList slot. And walking it
  means chasing pointers across the heap, which is terrible for CPU caches. That is why ArrayList usually wins in
  benchmarks. It wins even for workloads that sound like linked list territory, such as many middle inserts, because
  copying contiguous memory is extremely fast. For queues, stacks, and double ended work, I use ArrayDeque. It is a
  circular array with O of one at both ends, and it beats both LinkedList and the old synchronized Stack class. So my
  defaults are ArrayList for lists, ArrayDeque for queues and stacks, List of for immutable data, and LinkedList almost
  never.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **List** → `ArrayList` (give it a starting size if you know it).
- **Queue / stack / deque** → `ArrayDeque`.
- **Immutable list** → `List.of(...)` / `List.copyOf(...)` / `stream.toList()`.
- **LinkedList** → only when you really need O(1) removal through an iterator on a huge list. That is rare. Big-O favors it on paper. Memory layout destroys it in practice.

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

**ArrayList**: an `Object[] elementData` plus a `size`. A `new ArrayList<>()` starts with a shared empty array. It allocates capacity 10 on the first add. When it is full, it grows to roughly `old + old/2` (1.5x) and copies with `Arrays.copyOf`. It never shrinks, unless you call `trimToSize()`.

**LinkedList**: `first`, `last`, `size`, and one `Node { E item; Node next; Node prev; }` per element. With compressed oops (heaps up to about 32 GB), a node is about 24 bytes. That is a 12-byte header plus three 4-byte references, padded to 8. On top of that comes the element object itself, which both lists have to store.

**ArrayDeque**: a circular `Object[]` with `head` and `tail` indices that wrap around. Adding at either end just writes a slot and moves an index. It grows when full (it doubles while small, then grows by 50%). It rejects `null`, because `null` marks empty slots and is also the "empty" return value of `poll()`.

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

The big misconception is "O(1) insert" for LinkedList. It is only true once you are already standing at the node. `list.add(500_000, x)` first walks about 500,000 nodes. Each step is a likely cache miss (around 100 ns from main memory). ArrayList does a single `System.arraycopy` of about 2 MB instead. That runs at memory bandwidth, usually in tens of microseconds.

## Why the cache matters more than Big-O

Modern CPUs fetch memory in 64-byte cache lines. They also prefetch when you read memory in order. When you iterate an `ArrayList`, you read references in order, so the prefetcher stays ahead. When you iterate a `LinkedList`, you jump to wherever each node was allocated. After a few GC cycles, the nodes are spread out. Every `next` is a dependent load the CPU can't predict. JMH benchmarks often show ArrayList iteration several times faster. ArrayList middle inserts also stay competitive up to surprisingly large sizes.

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

Java 21 (JEP 431) added `SequencedCollection`. Now `List`, `Deque`, and `LinkedHashSet` share `getFirst()`, `getLast()`, `addFirst()`, `addLast()`, `removeFirst()`, `removeLast()`, and `reversed()`. Be careful, though. `ArrayList.addFirst()` exists now, but it is still **O(n)**. If you call it in a loop, you wanted an `ArrayDeque`.

## The genuine LinkedList use case

There is one case where LinkedList wins. You have a long list. You iterate once, and you remove or insert many elements at the current position. And you can't use `removeIf`, because the decision depends on the neighbors.

```java
ListIterator<Event> it = events.listIterator();
while (it.hasNext()) {
    Event e = it.next();
    if (e.isDuplicateOfPrevious()) it.remove();        // O(1) on LinkedList, O(n) on ArrayList
    else if (e.needsMarker()) it.add(Event.marker());   // O(1) on LinkedList
}
```

Even then, building a new `ArrayList` in a single pass is usually faster and simpler. If you need O(1) removal by key plus ordering (like an LRU cache), use `LinkedHashMap`. It already has an intrusive linked list running through its entries.

## Concurrency counterparts

None of the three is thread-safe. Use `CopyOnWriteArrayList` for lists that are mostly read. Use `ConcurrentLinkedQueue` / `ConcurrentLinkedDeque` for lock-free queues. Use `ArrayBlockingQueue` / `LinkedBlockingDeque` when you need blocking and bounds. `Collections.synchronizedList` only makes single calls atomic.

## Production story

A matching engine prototype kept pending orders in a `LinkedList`, "because we insert in the middle a lot". Profiling showed 70% of the time in `LinkedList.node(int)`, which is the walk to the index. There was also high GC pressure, from millions of `Node` objects getting promoted out of the young gen. The team switched to an `ArrayList`, with binary search to find the insert position (`Collections.binarySearch`). That cut CPU per order by about 5x. When the book grew further, they moved to a `TreeMap<Price, ArrayDeque<Order>>`. That was the structure the problem really called for.

## Common follow-ups

- **Why 1.5x growth and not 2x?** It balances how often you copy against how much space you waste. It also lets freed blocks be reused more often. For any constant factor above 1, the amortized cost stays O(1).
- **Does `remove()` shrink the array?** No. If a large list drops to a small one, call `trimToSize()` or copy it into a new list.
- **`ArrayDeque` vs `LinkedList` as a `Queue`?** ArrayDeque is faster and lighter. LinkedList allows `null`, and `null` in a queue attracts bugs anyway.
- **Why is `Stack` discouraged?** It extends `Vector`, so every method is synchronized. It also exposes index-based methods that break stack behavior.
- **`Arrays.asList` vs `List.of`?** `Arrays.asList` is a fixed-size view over the array. You can call set, add/remove throw, and nulls are allowed. `List.of` is fully immutable and rejects nulls.

## Pitfalls

- `List<Integer>.remove(1)` removes **index 1**, not the value 1. Use `remove(Integer.valueOf(1))`.
- Removing inside a for-each loop throws `ConcurrentModificationException`. Use `removeIf` or an explicit `Iterator`.
- `list.get(i)` in a loop over a `LinkedList`: O(n²).
- Not pre-sizing huge lists, which causes repeated copies and garbage.
- Putting `null` into an `ArrayDeque` (`NullPointerException`).
- Assuming `subList` is a copy. It is a view, and structural changes to the parent make it invalid.
