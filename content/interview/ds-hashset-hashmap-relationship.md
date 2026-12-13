---
title: How is HashSet implemented, and how do HashMap, LinkedHashMap and TreeMap differ?
topic: data-structures
kind: concept
difficulty: medium
tags: [hashset, hashmap, treemap, linkedhashmap, red-black-tree, equals-hashcode, lru]
order: 10
spokenAnswer: >-
  HashSet is just a thin wrapper around a HashMap. Each element is stored as a key, and every key maps to the same
  shared dummy object, so add is map dot put returning null, and contains is containsKey. That means a HashSet inherits
  everything about HashMap. HashMap is an array of buckets whose length is a power of two. It spreads the key's hashCode
  by XORing the high bits into the low bits, picks the bucket with a bitmask, and resolves collisions with a linked list
  that turns into a red-black tree once a bucket has eight entries and the table has at least sixty-four slots. When the
  size passes three quarters of the capacity it doubles the table. So get and put are O of one on average, and it all
  depends on hashCode and equals being consistent and on keys not changing after insertion. LinkedHashMap extends
  HashMap and threads a doubly linked list through the entries, so iteration follows insertion order, or access order if
  I ask for it, and with removeEldestEntry it becomes a tiny LRU cache. TreeMap is a red-black tree ordered by
  compareTo or a Comparator, so operations are O of log n, but I get sorted iteration and navigation like floorKey,
  ceilingEntry and subMap, which I use for price tiers or time ranges. The same three choices exist for sets.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- `HashSet` = `HashMap<E, Object>` with a constant dummy value. `LinkedHashSet` = `LinkedHashMap`-backed. `TreeSet` = `TreeMap`-backed (really a `NavigableMap`).
- `HashMap`: hash table, O(1) average, no ordering, relies on `hashCode`/`equals`.
- `LinkedHashMap`: `HashMap` + doubly linked list through the entries, predictable order (insertion or access), LRU via `removeEldestEntry`.
- `TreeMap`: red-black tree, O(log n), sorted order and range/navigation queries, relies on `compareTo`/`Comparator`.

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

So every performance and correctness property of a `HashSet` (load factor, collision handling, broken `hashCode` behaviour, fail-fast iterators) is really a `HashMap` property. One shared `PRESENT` object means the per-element overhead is the `HashMap.Node`, about 32 bytes with compressed oops, plus the table slot.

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

Key numbers and mechanics:

- **Capacity**: always a power of two (default 16, allocated lazily on the first put). That is why `hash & (n - 1)` works as a fast modulo.
- **Hash spreading**: `h ^ (h >>> 16)` mixes the high 16 bits into the low bits, because with a small table only the low bits choose the bucket. Without it, keys whose hash codes differ only in high bits would all collide.
- **Load factor 0.75**: resize when `size > capacity * 0.75`. It is a trade-off between memory and chain length.
- **Resize**: doubling means each entry either stays at index `i` or moves to `i + oldCap`, decided by one bit of the hash. Java 8+ splits each chain into a "lo" and "hi" list preserving order.
- **Treeification**: a chain of 8 becomes a red-black tree of `TreeNode`s (if the table has at least 64 slots; otherwise HashMap resizes instead). It untreeifies at 6. This caps the damage of bad hash codes or deliberate collision attacks at O(log n).
- **Null**: one `null` key is allowed (stored in bucket 0); `null` values are allowed.
- **Pre-sizing**: `new HashMap<>(n)` takes a *capacity*, not an expected size. Since Java 19 use `HashMap.newHashMap(expectedSize)` (and `HashSet.newHashSet`) to avoid a resize.

### The equals/hashCode contract

```java
// A correct, immutable key. Records generate consistent equals and hashCode.
record SkuKey(String tenantId, String sku) {}

Map<SkuKey, Integer> stock = HashMap.newHashMap(10_000);
stock.merge(new SkuKey("t1", "A-100"), 5, Integer::sum);
```

Rules: equal objects must have equal hash codes; use the same fields in both; keys must not change those fields while in the map. A mutated key sits in the bucket of its old hash, and `get` and `remove` can no longer find it: a classic memory leak.

## LinkedHashMap

`LinkedHashMap` extends `HashMap`; its entries extend `HashMap.Node` with `before` and `after` pointers, forming a doubly linked list across all entries in addition to the bucket chains.

- **Insertion order** (default): re-inserting an existing key does not move it.
- **Access order**: `new LinkedHashMap<>(16, 0.75f, true)`; every `get`/`put` moves the entry to the tail.
- **Eviction hook**: override `removeEldestEntry` to drop the head after each insert.
- Iteration is O(size), not O(capacity), so it is faster than iterating a sparse `HashMap`.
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

A red-black tree: a self-balancing binary search tree where every path from root to leaf has the same number of black nodes, which keeps height at most about 2·log2(n). For a million keys that is at most about 40 comparisons.

- **Ordering**: `Comparable` natural order, or a `Comparator` passed to the constructor.
- **Identity**: TreeMap uses **`compareTo`, not `equals`**. If `compare(a, b) == 0` the keys are treated as the same key. `BigDecimal` is the classic trap: `new BigDecimal("1.0")` and `new BigDecimal("1.00")` are not `equals`, but `compareTo` returns 0, so a `HashSet` holds both and a `TreeSet` holds one.
- **Null keys**: throw `NullPointerException` with natural ordering; allowed only with a comparator that handles them (`Comparator.nullsFirst`).
- **Navigation** (`NavigableMap`): `floorKey`, `ceilingKey`, `lowerEntry`, `higherEntry`, `firstEntry`, `pollFirstEntry`, `headMap`, `tailMap`, `subMap`, `descendingMap`. These are why you choose TreeMap.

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
| Iteration order | unspecified, can change after resize | insertion or access | sorted by key |
| Key contract | `hashCode` + `equals` | same | `compareTo` / `Comparator` |
| `null` key | one allowed | one allowed | not with natural ordering |
| Memory per entry | about 32 B node + slot | about 40 B node + slot | about 40 B entry (key, value, left, right, parent, color) |
| Range queries | no | no | yes |
| Thread-safe counterpart | `ConcurrentHashMap`, `ConcurrentHashMap.newKeySet()` | none built in (use Caffeine for LRU) | `ConcurrentSkipListMap` / `Set` |

## Production story

A deduplication step used a `HashSet<Payment>` to skip already-processed payments. `Payment` was a JPA entity whose `hashCode` included the generated `id`, which is `null` before persist and set afterwards. Payments were added to the set, then saved; their hash code changed, and later `contains` checks returned `false`, so retries were processed twice. The fix was to dedupe on an immutable business key (a `record PaymentKey(String provider, String externalId)`), and to give the entity an `equals`/`hashCode` based on that natural key rather than the generated id.

## Common follow-ups

- **Why must table length be a power of two?** So the index can be computed with a bitmask instead of `%`, and so resize can split bins with a single bit test.
- **Why treeify at 8?** With a decent hash and load factor 0.75, the chance of a chain reaching 8 is tiny (Poisson distribution), so trees appear only with bad hashes or attacks.
- **Is iteration order of HashMap stable?** No guarantee; it depends on capacity and insertion history, and can change after resize or between JDK versions.
- **HashMap vs Hashtable?** Hashtable is synchronized, disallows nulls and is legacy. Use `ConcurrentHashMap` for concurrency.
- **How do you build an LRU that is thread-safe?** Wrap `LinkedHashMap` in a lock for low traffic, but in production use Caffeine (W-TinyLFU, concurrent, size and time eviction).
- **`TreeSet` with a comparator that compares only by name?** Two different users with the same name collapse into one element.

## Pitfalls

- Overriding `equals` without `hashCode` (or vice versa).
- Mutable keys, including JPA entities with generated ids in `hashCode`.
- Comparators inconsistent with `equals` in `TreeMap`/`TreeSet`.
- Assuming `HashMap` iteration order and building output or tests on it.
- Using `new HashMap<>(expected)` and still resizing; use `HashMap.newHashMap(expected)`.
- Sharing a `HashMap` across threads; concurrent resize can lose entries or corrupt the structure.
