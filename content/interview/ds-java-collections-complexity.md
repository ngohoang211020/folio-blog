---
title: Give the time complexity of common Java collections and when you'd choose each.
topic: data-structures
kind: concept
difficulty: easy
tags: [big-o, collections, cheat-sheet, memory-footprint, boxing, enummap]
order: 30
spokenAnswer: >-
  For lookup by key, HashMap and HashSet are O of one on average, and since Java 8 the worst case for a bucket is O of
  log n because big collision chains become red-black trees. If I need ordering or range queries I use TreeMap or
  TreeSet, which are O of log n for everything but give me floor, ceiling and subMap. LinkedHashMap keeps HashMap speed
  and adds insertion or access order. ArrayList gives O of one index access and amortized O of one append, but contains
  and removing from the middle are O of n. ArrayDeque is O of one at both ends, so it's my queue and stack. PriorityQueue
  is a binary heap, O of log n offer and poll, O of one peek, and O of n contains. On the concurrent side,
  ConcurrentHashMap keeps O of one, ConcurrentSkipListMap is the sorted O of log n option, and CopyOnWriteArrayList has
  O of n writes because every write copies the array. The senior part is that Big O hides constants. Boxing turns each
  int into a sixteen byte object, linked structures cause cache misses, and resizing causes copy spikes, so in hot paths
  I pre-size collections, use EnumMap or BitSet when keys are small and dense, and use primitive arrays or primitive
  collection libraries for millions of numbers. And the most common real bug isn't the collection, it's calling contains
  on a list inside a loop and getting O of n squared.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Know the cheat sheet, but answer like a senior: complexity tells you how cost **scales**; memory layout, boxing and constant factors decide how fast it actually **is**. Pick the collection from the **operations you do most** (lookup by key, ordered traversal, FIFO, min/max), then check footprint and concurrency.

## The cheat sheet

### Lists and queues

| Collection | add (end) | add/remove front | get(i) | contains | remove(Object) | Iteration | Notes |
|---|---|---|---|---|---|---|---|
| `ArrayList` | O(1)* | O(n) | O(1) | O(n) | O(n) | fast | default list |
| `LinkedList` | O(1) | O(1) | O(n) | O(n) | O(n) | slow (pointer chasing) | rarely right |
| `ArrayDeque` | O(1)* | O(1)* | n/a | O(n) | O(n) | fast | queue / stack, no nulls |
| `PriorityQueue` | O(log n) offer | O(log n) poll | n/a | O(n) | O(n) | unsorted order | binary heap, O(1) peek |
| `CopyOnWriteArrayList` | **O(n)** | O(n) | O(1) | O(n) | O(n) | snapshot | read-mostly |

### Maps and sets

| Collection | get / contains | put / add | remove | Ordered iteration | Range queries | Notes |
|---|---|---|---|---|---|---|
| `HashMap` / `HashSet` | O(1) avg, O(log n) worst | O(1)* avg | O(1) avg | no | no | default |
| `LinkedHashMap` / `LinkedHashSet` | O(1) avg | O(1)* avg | O(1) avg | insertion or access | no | LRU building block |
| `TreeMap` / `TreeSet` | O(log n) | O(log n) | O(log n) | sorted | yes | `NavigableMap` |
| `EnumMap` / `EnumSet` | O(1) | O(1) | O(1) | enum declaration order | no | array or bit vector inside |
| `ConcurrentHashMap` | O(1) avg, lock-free | O(1) avg | O(1) avg | no | no | atomic `compute`/`merge` |
| `ConcurrentSkipListMap` / `Set` | O(log n) expected | O(log n) expected | O(log n) expected | sorted | yes | lock-free |
| `IdentityHashMap` | O(1) avg | O(1)* | O(1) | no | no | `==` instead of `equals` |
| `WeakHashMap` | O(1) avg | O(1)* | O(1) | no | no | keys collectible by GC |

\* amortized: occasional O(n) resize, averaged over many operations.

### Special-purpose

| Structure | Cost | When |
|---|---|---|
| `BitSet` | O(1) get/set, 1 bit per index | dense integer sets (feature flags, bloom-like checks, seen-ids up to a few million) |
| `int[]` / `long[]` | O(1), 4 or 8 bytes per value | hot numeric paths |
| `List.of` / `Map.of` / `Set.of` | O(1) get, `Set.of`/`Map.of` lookups O(1) | immutable constants and DTO fields |
| `Collections.unmodifiableList` | same as wrapped | read-only **view**, still changes if the source changes |

## What "amortized O(1)" means

`ArrayList` grows by about 1.5x when full. Most `add` calls write one slot; occasionally one call copies the whole array. Summed over n adds, total copying is bounded by a constant times n, so the average per add is O(1). The **tail latency** is not O(1), though: a single add that triggers a copy of a 50-million-element array is a visible pause and a large garbage allocation. Pre-size when you know the size:

```java
List<Row> rows = new ArrayList<>(expectedRows);
Map<String, Customer> byId = HashMap.newHashMap(expectedCustomers);   // Java 19+, accounts for load factor
Set<String> seen = HashSet.newHashSet(expectedIds);
```

## Why HashMap's worst case is O(log n), not O(n)

Before Java 8, if many keys collided into one bucket the chain was a linked list, so a lookup was O(n) and a crafted set of colliding strings could take down a server (hash-flooding attacks on request parameters). Since Java 8 a bucket with 8 or more entries becomes a red-black tree (when the table has at least 64 slots), so the worst case is O(log n), and even better when keys implement `Comparable`. The average case still depends on a well-distributed `hashCode`.

## Choosing by access pattern

```mermaid
flowchart TD
    A["What do you do most?"] --> B{"Lookup by key?"}
    B -->|yes| C{"Need sorted keys or range queries?"}
    C -->|yes| TM["TreeMap / TreeSet (concurrent: ConcurrentSkipListMap)"]
    C -->|no| D{"Need predictable iteration order or LRU?"}
    D -->|yes| LHM["LinkedHashMap / LinkedHashSet"]
    D -->|no| E{"Keys are an enum?"}
    E -->|yes| EM["EnumMap / EnumSet"]
    E -->|no| HM["HashMap / HashSet (concurrent: ConcurrentHashMap)"]
    B -->|no| F{"Access by index or append-and-iterate?"}
    F -->|yes| AL["ArrayList"]
    F -->|no| G{"Always need the min or max next?"}
    G -->|yes| PQ["PriorityQueue"]
    G -->|no| AD["ArrayDeque for FIFO / LIFO"]
```

## Big-O hides constants: memory and boxing

Approximate sizes on a 64-bit JVM with compressed oops (the default for heaps below about 32 GB):

| What you store | Approximate cost per element |
|---|---|
| `int` in an `int[]` | 4 B |
| `Integer` object (outside the -128 to 127 cache) | 16 B + 4 B reference |
| `ArrayList<Integer>` | about 20 B + spare capacity |
| `LinkedList<Integer>` | about 44 B (24 B node + 16 B Integer + refs) |
| `HashMap<Integer, Integer>` entry | about 32 B node + 4 B slot + 2 x 16 B boxes, roughly 70 B |
| `HashMap<Long, Long>` with 10 million entries | on the order of 700-800 MB |

Consequences:

- A `Map<Long, Long>` with ten million entries can need most of a gigabyte where two `long[]` arrays would take 160 MB.
- Pointer-heavy structures (`LinkedList`, `TreeMap`) cause cache misses; contiguous arrays get prefetched.
- More objects means more GC work, even if each operation is O(1).

```java
// Counting values in a known small range: an array beats a HashMap by a wide margin
int[] histogram = new int[101];                 // scores 0..100
for (int score : scores) histogram[score]++;

// Flags per enum: EnumSet is a single long bit vector for up to 64 constants
EnumSet<Permission> perms = EnumSet.of(Permission.READ, Permission.WRITE);
boolean canWrite = perms.contains(Permission.WRITE);    // one bit test

// Seen-check for dense ids: 10 million ids in about 1.25 MB
BitSet seen = new BitSet(10_000_000);
if (!seen.get(id)) { seen.set(id); process(id); }
```

For millions of primitive keys or values, libraries such as fastutil, Eclipse Collections or HPPC provide `Int2IntOpenHashMap`-style maps without boxing.

## The real-world complexity bug: nested scans

Most production performance bugs are not a wrong collection class but a hidden O(n²):

```java
// O(n * m): List.contains is a linear scan, inside a loop
List<String> blockedIds = blockedRepo.findAllIds();          // 50,000 ids
List<Order> allowed = orders.stream()                        // 200,000 orders
        .filter(o -> !blockedIds.contains(o.customerId()))   // about 10^10 comparisons
        .toList();

// O(n + m): convert once to a HashSet
Set<String> blocked = new HashSet<>(blockedRepo.findAllIds());
List<Order> allowed2 = orders.stream()
        .filter(o -> !blocked.contains(o.customerId()))
        .toList();
```

Other hidden costs: `String` concatenation in a loop, `list.remove(0)` in a loop on an `ArrayList` (use `ArrayDeque`), `stream().sorted()` per request on a large static list (sort once), and `LinkedList.get(i)` in an index loop.

## Production story

A nightly reconciliation job matched 2 million bank transactions against 1.5 million ledger entries. It kept ledger entries in an `ArrayList` and called `stream().filter(...).findFirst()` per transaction. The job had grown from 3 minutes to over 9 hours as volumes increased, a textbook O(n·m). Rewriting it to build a `HashMap<MatchKey, List<LedgerEntry>>` once (O(m)) and probe it per transaction (O(1) average) brought it to under 2 minutes. A follow-up memory review replaced `HashMap<Long, BigDecimal>` running totals with a primitive `Long2ObjectOpenHashMap`, which cut heap usage by about 40%.

## Common follow-ups

- **Why is `PriorityQueue.contains` O(n)?** A heap is ordered only along parent-child paths; there is no index to search, so it scans the array.
- **Is `HashMap.get` really O(1)?** Average O(1) with a good hash and load factor; worst O(log n) thanks to tree bins; plus the cost of `hashCode()` and `equals()` on the key (O(length) for strings, though `String` caches its hash).
- **`TreeMap` vs sorting a list once?** If the data is static, sort an `ArrayList` once and binary search it. TreeMap pays off when you interleave inserts and ordered queries.
- **What is the complexity of `size()`?** O(1) for most collections; O(n) for `ConcurrentLinkedQueue`, approximate for `ConcurrentHashMap`.
- **`List.of` vs `Arrays.asList` vs `Collections.unmodifiableList`?** Immutable copy-like value, fixed-size view over an array, read-only view over a mutable list.

## Pitfalls

- `contains` or `indexOf` on a `List` inside a loop.
- Boxed collections of millions of numbers in hot paths.
- Forgetting the resize spikes of large unsized `ArrayList`/`HashMap`.
- `LinkedList` chosen for "fast inserts" that first require an O(n) walk.
- `CopyOnWriteArrayList` with frequent writes.
- Treating Big-O as the whole story without measuring with JMH or a profiler.
