---
title: How is HashSet implemented, and how do HashMap, LinkedHashMap and TreeMap differ?
topic: data-structures
kind: concept
difficulty: medium
tags: [hashset, hashmap, treemap, linkedhashmap, red-black-tree, equals-hashcode, lru]
order: 10
spokenAnswer: >-
  HashSet is just a thin wrapper around a HashMap. Each element is stored as a key. Every key maps to the same shared
  dummy object. So add is map dot put returning null, and contains is containsKey. That means a HashSet inherits
  everything about HashMap. HashMap is an array of buckets, and its length is a power of two. It spreads the key's
  hashCode by XORing the high bits into the low bits. It picks the bucket with a bitmask. It handles collisions with a
  linked list. That list turns into a red-black tree once a bucket has eight entries and the table has at least sixty
  four slots. When the size passes three quarters of the capacity, the table doubles. So get and put are O of one on
  average. All of this depends on hashCode and equals being consistent, and on keys not changing after you insert them.
  LinkedHashMap extends HashMap and runs a doubly linked list through the entries. So iteration follows insertion
  order, or access order if I ask for it. With removeEldestEntry, it becomes a tiny LRU cache. TreeMap is a red-black
  tree ordered by compareTo or a Comparator. Operations are O of log n. But I get sorted iteration and navigation like
  floorKey, ceilingEntry and subMap. I use those for price tiers or time ranges. The same three choices exist for sets.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- `HashSet` = `HashMap<E, Object>` with a constant dummy value. `LinkedHashSet` is backed by a `LinkedHashMap`. `TreeSet` is backed by a `TreeMap` (really a `NavigableMap`).
- `HashMap`: a hash table. O(1) on average, no ordering, and it relies on `hashCode`/`equals`.
- `LinkedHashMap`: a `HashMap` plus a doubly linked list through the entries. It has a predictable order (insertion or access), and you get LRU with `removeEldestEntry`.
- `TreeMap`: a red-black tree. O(log n), sorted order, and range/navigation queries. It relies on `compareTo`/`Comparator`.

## HashSet is a HashMap

```java
// java.util.HashSet (simplified)
public class HashSet<E> extends AbstractSet<E> implements Set<E> {
    private transient HashMap<E, Object> map;
    private static final Object PRESENT = new Object();

    public HashSet()                 { map = new HashMap<>(); }
    public boolean add(E e)          { return map.put(e, PRESENT) == null; }
    public boolean contains(Object o){ return map.containsKey(o); }
    public boolean remove(Object o)  { return map.remove(o) == PRESENT; }
    public Iterator<E> iterator()    { return map.keySet().iterator(); }
}
```

So every performance and correctness property of a `HashSet` is really a `HashMap` property. That covers the load factor, collision handling, what happens with a broken `hashCode`, and fail-fast iterators. There is one shared `PRESENT` object. So the cost per element is the `HashMap.Node` (about 32 bytes with compressed oops) plus the table slot.

## HashMap internals

```mermaid
flowchart TD
    K["key.hashCode()"] --> S["spread: h ^ (h >>> 16)"]
    S --> I["index = hash & (table.length - 1)"]
    I --> B{"bucket state"}
    B -->|empty| N["store new Node"]
    B -->|"linked list, fewer than 8"| L["walk list: same hash and equals? replace value, else append"]
    B -->|"TreeNode bin"| T["red-black tree lookup by hash, then compareTo if Comparable"]
    L --> TF{"list length reaches 8 and table at least 64?"}
    TF -->|yes| TR["treeify bin"]
    TF -->|"no, table smaller than 64"| RS["resize instead"]
    N --> SZ{"size > capacity x 0.75?"}
    SZ -->|yes| D["double table, split each bin into lo and hi lists"]
```

Here are the key numbers and mechanics:

- **Capacity**: always a power of two. The default is 16, and the table is allocated lazily on the first put. That is why `hash & (n - 1)` works as a fast modulo.
- **Hash spreading**: `h ^ (h >>> 16)` mixes the high 16 bits into the low bits. With a small table, only the low bits choose the bucket. Without spreading, keys whose hash codes differ only in the high bits would all collide.
- **Load factor 0.75**: the map resizes when `size > capacity * 0.75`. This is a trade-off between memory and chain length.
- **Resize**: the table doubles. So each entry either stays at index `i` or moves to `i + oldCap`. One bit of the hash decides which. Java 8+ splits each chain into a "lo" list and a "hi" list, and keeps the order.
- **Treeification**: a chain of 8 becomes a red-black tree of `TreeNode`s. This only happens if the table has at least 64 slots. Otherwise, HashMap resizes instead. It turns back into a list at 6. This limits the damage of bad hash codes or deliberate collision attacks to O(log n).
- **Null**: one `null` key is allowed (it goes in bucket 0). `null` values are allowed too.
- **Pre-sizing**: `new HashMap<>(n)` takes a *capacity*, not an expected size. Since Java 19, use `HashMap.newHashMap(expectedSize)` (and `HashSet.newHashSet`) to avoid a resize.

### The equals/hashCode contract

```java
// A correct, immutable key. Records generate consistent equals and hashCode.
record SkuKey(String tenantId, String sku) {}

Map<SkuKey, Integer> stock = HashMap.newHashMap(10_000);
stock.merge(new SkuKey("t1", "A-100"), 5, Integer::sum);
```

The rules are simple. Equal objects must have equal hash codes. Use the same fields in both methods. And keys must not change those fields while they are in the map. A changed key stays in the bucket of its old hash. Then `get` and `remove` can't find it anymore. That is a classic memory leak.

## LinkedHashMap

`LinkedHashMap` extends `HashMap`. Its entries extend `HashMap.Node` and add `before` and `after` pointers. These form a doubly linked list across all entries, on top of the bucket chains.

- **Insertion order** (the default): if you insert an existing key again, it does not move.
- **Access order**: use `new LinkedHashMap<>(16, 0.75f, true)`. Then every `get`/`put` moves the entry to the tail.
- **Eviction hook**: override `removeEldestEntry` to drop the head after each insert.
- Iteration is O(size), not O(capacity). So it is faster than iterating a sparse `HashMap`.
- Java 21 (sequenced collections) added `putFirst`, `putLast`, `firstEntry`, `pollFirstEntry` and `reversed()`.

```java
/** Small, single-threaded LRU. For concurrent caches use Caffeine. */
final class LruCache<K, V> extends LinkedHashMap<K, V> {
    private final int maxEntries;

    LruCache(int maxEntries) {
        super(16, 0.75f, true);              // accessOrder = true
        this.maxEntries = maxEntries;
    }

    @Override
    protected boolean removeEldestEntry(Map.Entry<K, V> eldest) {
        return size() > maxEntries;          // evict least recently used
    }
}
```

## TreeMap

`TreeMap` is a red-black tree. That is a self-balancing binary search tree. Every path from the root to a leaf has the same number of black nodes. This keeps the height at most about 2·log2(n). For a million keys, that means at most about 40 comparisons.

- **Ordering**: the natural `Comparable` order, or a `Comparator` you pass to the constructor.
- **Identity**: TreeMap uses **`compareTo`, not `equals`**. If `compare(a, b) == 0`, the two keys count as the same key. `BigDecimal` is the classic trap. `new BigDecimal("1.0")` and `new BigDecimal("1.00")` are not `equals`, but `compareTo` returns 0. So a `HashSet` holds both, and a `TreeSet` holds only one.
- **Null keys**: with natural ordering, they throw `NullPointerException`. They work only with a comparator that handles them (`Comparator.nullsFirst`).
- **Navigation** (`NavigableMap`): `floorKey`, `ceilingKey`, `lowerEntry`, `higherEntry`, `firstEntry`, `pollFirstEntry`, `headMap`, `tailMap`, `subMap`, `descendingMap`. These methods are the reason you pick TreeMap.

```java
// Volume pricing: find the tier for any quantity in O(log n)
NavigableMap<Integer, BigDecimal> tiers = new TreeMap<>(Map.of(
        1,     new BigDecimal("9.99"),
        100,   new BigDecimal("8.49"),
        1_000, new BigDecimal("6.99")));
BigDecimal unitPrice = tiers.floorEntry(quantity).getValue();   // 250 -> 8.49

// Events in a time range
NavigableMap<Instant, Event> timeline = new TreeMap<>();
SortedMap<Instant, Event> lastHour = timeline.tailMap(Instant.now().minus(Duration.ofHours(1)));
```

## Side-by-side

| | HashMap / HashSet | LinkedHashMap / LinkedHashSet | TreeMap / TreeSet |
|---|---|---|---|
| Structure | bucket array + lists/trees | HashMap + doubly linked list | red-black tree |
| get / put / remove | O(1) avg, O(log n) worst (tree bins) | O(1) avg | O(log n) |
| Iteration order | not specified, can change after resize | insertion or access | sorted by key |
| Key contract | `hashCode` + `equals` | same | `compareTo` / `Comparator` |
| `null` key | one allowed | one allowed | not with natural ordering |
| Memory per entry | about 32 B node + slot | about 40 B node + slot | about 40 B entry (key, value, left, right, parent, color) |
| Range queries | no | no | yes |
| Thread-safe counterpart | `ConcurrentHashMap`, `ConcurrentHashMap.newKeySet()` | none built in (use Caffeine for LRU) | `ConcurrentSkipListMap` / `Set` |

## Production story

A deduplication step used a `HashSet<Payment>` to skip payments it had already processed. `Payment` was a JPA entity. Its `hashCode` included the generated `id`, which is `null` before persist and set after it. The code added payments to the set, then saved them. Saving changed their hash code. Later `contains` checks returned `false`, so retries were processed twice. The fix had two parts. First, dedupe on an immutable business key (a `record PaymentKey(String provider, String externalId)`). Second, base the entity's `equals`/`hashCode` on that natural key, not on the generated id.

## Common follow-ups

- **Why must the table length be a power of two?** So the index can use a bitmask instead of `%`. And so a resize can split bins with a single bit test.
- **Why treeify at 8?** With a decent hash and a load factor of 0.75, the chance that a chain reaches 8 is tiny (Poisson distribution). So trees only show up with bad hashes or attacks.
- **Is HashMap's iteration order stable?** There is no guarantee. It depends on the capacity and the insertion history. It can change after a resize or between JDK versions.
- **HashMap vs Hashtable?** Hashtable is synchronized, does not allow nulls, and is legacy. Use `ConcurrentHashMap` for concurrency.
- **How do you build a thread-safe LRU?** For low traffic, wrap a `LinkedHashMap` in a lock. In production, use Caffeine (W-TinyLFU, concurrent, size and time eviction).
- **A `TreeSet` with a comparator that compares only by name?** Two different users with the same name collapse into one element.

## Pitfalls

- Overriding `equals` without `hashCode` (or the other way around).
- Mutable keys, including JPA entities with generated ids in `hashCode`.
- Comparators that don't agree with `equals` in `TreeMap`/`TreeSet`.
- Relying on `HashMap` iteration order and building output or tests on it.
- Using `new HashMap<>(expected)` and still getting a resize. Use `HashMap.newHashMap(expected)`.
- Sharing a `HashMap` across threads. A concurrent resize can lose entries or corrupt the structure.
