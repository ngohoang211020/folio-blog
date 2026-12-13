---
title: "LeetCode 146 — LRU Cache"
topic: coding
kind: coding
difficulty: medium
tags: [design, hash-map, linked-list, caching, linkedhashmap, caffeine]
order: 30
leetcodeUrl: https://leetcode.com/problems/lru-cache/
complexity: O(1) per get/put · O(capacity) space
spokenAnswer: >-
  I need both get and put in constant time, so I combine two structures. A HashMap from key to node gives me O of one
  lookup, and a doubly linked list keeps the entries ordered by recency, with the most recently used right after a head
  sentinel and the least recently used right before a tail sentinel. The sentinels mean I never have to null-check when
  linking or unlinking. On get, if the key is missing I return minus one, otherwise I unlink the node and re-insert it
  at the front, then return its value. On put, if the key exists I update the value and move it to the front. If not, I
  create a node, add it to the map and the front of the list, and if the size now exceeds capacity I evict the node just
  before the tail and remove its key from the map, which is why each node stores its key. Every step is a pointer swap
  or a hash operation, so both calls are O of one. In real Java code I would not hand-roll this. LinkedHashMap with
  access order set to true plus an overridden removeEldestEntry is a ten-line LRU, and for anything concurrent I would
  use Caffeine, which uses a W-TinyLFU policy with a better hit rate than pure LRU.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**HashMap + doubly linked list** with head/tail **sentinels**. Map gives O(1) key → node; list gives O(1) "move to front" and "evict from back". Each node stores its key so eviction can remove it from the map. In production Java: `LinkedHashMap(cap, 0.75f, true)` + `removeEldestEntry` for single-threaded use, **Caffeine** for concurrent caches.

## Problem restatement

Build a cache object created with a positive capacity. `get(key)` returns the stored value or -1 if absent, and counts as a use. `put(key, value)` inserts or updates and also counts as a use. When an insert would push the size above capacity, the entry that was used least recently is discarded first. Both operations must run in O(1) average time.

## Brute force to optimal

| Approach | get | put | Problem |
|---|---|---|---|
| HashMap + timestamp per entry, scan for min on evict | O(1) | O(n) | Eviction scans everything |
| HashMap + `ArrayList`/`ArrayDeque` of keys | O(n) (remove from middle) | O(n) | Move-to-front is linear |
| HashMap + `TreeMap<timestamp, key>` | O(log n) | O(log n) | Correct but not O(1) |
| **HashMap + doubly linked list** | **O(1)** | **O(1)** | The intended answer |

The insight: the only list operations we need are "remove this specific node" and "insert at front" and "remove last". A doubly linked list does all three in O(1) **if you already hold a pointer to the node**, and the hash map provides exactly that pointer.

## Structure

```mermaid
flowchart LR
    subgraph Map["HashMap key to node"]
        K1["key 3"]
        K2["key 1"]
        K3["key 2"]
    end
    H["HEAD sentinel"] <--> N3["3 (MRU)"] <--> N1["1"] <--> N2["2 (LRU)"] <--> T["TAIL sentinel"]
    K1 -.-> N3
    K2 -.-> N1
    K3 -.-> N2
```

## Java solution (hand-rolled, what the interviewer wants)

```java
import java.util.HashMap;
import java.util.Map;

class LRUCache {
    private static final class Node {
        final int key;             // needed to remove from map on eviction
        int value;
        Node prev, next;
        Node(int key, int value) { this.key = key; this.value = value; }
    }

    private final int capacity;
    private final Map<Integer, Node> map;
    private final Node head = new Node(0, 0);   // sentinel: head.next is MRU
    private final Node tail = new Node(0, 0);   // sentinel: tail.prev is LRU

    public LRUCache(int capacity) {
        this.capacity = capacity;
        this.map = new HashMap<>((int) (capacity / 0.75f) + 1); // avoid rehashing
        head.next = tail;
        tail.prev = head;
    }

    public int get(int key) {
        Node node = map.get(key);
        if (node == null) return -1;
        moveToFront(node);
        return node.value;
    }

    public void put(int key, int value) {
        Node node = map.get(key);
        if (node != null) {                    // update existing
            node.value = value;
            moveToFront(node);
            return;
        }
        node = new Node(key, value);
        map.put(key, node);
        addFirst(node);
        if (map.size() > capacity) {           // evict LRU
            Node lru = tail.prev;
            unlink(lru);
            map.remove(lru.key);
        }
    }

    private void moveToFront(Node node) { unlink(node); addFirst(node); }

    private void unlink(Node node) {
        node.prev.next = node.next;
        node.next.prev = node.prev;
    }

    private void addFirst(Node node) {
        node.prev = head;
        node.next = head.next;
        head.next.prev = node;
        head.next = node;
    }
}
```

## Java solution (idiomatic, what you write at work)

```java
import java.util.LinkedHashMap;
import java.util.Map;

final class LruCache<K, V> extends LinkedHashMap<K, V> {
    private final int capacity;

    LruCache(int capacity) {
        super(16, 0.75f, true);        // accessOrder = true: get() moves entry to the end
        this.capacity = capacity;
    }

    @Override
    protected boolean removeEldestEntry(Map.Entry<K, V> eldest) {
        return size() > capacity;      // called after every put/putAll
    }
}
```

`LinkedHashMap` is literally a `HashMap` whose entries are also threaded through a doubly linked list. With `accessOrder = true`, `get`, `put` and `getOrDefault` move the entry to the tail, so the head is the eldest. Note the inverted orientation compared to my hand-rolled version, which does not matter.

## Dry run

Capacity 2.

| Op | Result | List (MRU → LRU) | Notes |
|---|---|---|---|
| put(1, 1) | | 1 | |
| put(2, 2) | | 2, 1 | |
| get(1) | 1 | 1, 2 | 1 moves to front |
| put(3, 3) | | 3, 1 | size 3 > 2, evict tail.prev = 2 |
| get(2) | -1 | 3, 1 | evicted |
| put(4, 4) | | 4, 3 | evict 1 |
| get(1) | -1 | 4, 3 | |
| get(3) | 3 | 3, 4 | |
| get(4) | 4 | 4, 3 | |

## Complexity

- **Time:** O(1) average for both operations (hash map expected O(1), list operations O(1)).
- **Space:** O(capacity). Each entry costs a `Node` (object header plus two ints and two references, roughly 32 bytes with compressed oops), a boxed `Integer` key for most values, and a `HashMap` node, so on the order of 80 to 100 bytes per entry in practice.

## Edge cases

- Updating an existing key must not trigger eviction and must refresh recency.
- Capacity 1: every new key evicts the previous one.
- `get` on a missing key must not modify anything.
- Forgetting to store the key in the node makes eviction impossible without a reverse lookup.

## Thread safety and production caches

The LeetCode version is **not thread-safe**: even `get` mutates the list. Options, from simplest to best:

| Option | Behavior | Downside |
|---|---|---|
| `Collections.synchronizedMap(new LruCache<>(n))` | One lock around everything | Every read is a write under the lock, so contention scales badly |
| `ReentrantLock` around hand-rolled cache | Same as above, explicit | Same |
| Lock striping (N segments, each its own LRU) | Less contention | LRU is approximate per segment |
| **Caffeine** | Lock-free reads, buffered recency updates applied in batches, W-TinyLFU eviction | Extra dependency (worth it) |

Caffeine records accesses into ring buffers and replays them asynchronously under a lock, so reads do not contend. Its W-TinyLFU policy uses a small admission window plus a frequency sketch to decide whether a new entry is worth evicting an existing one, which protects against scan pollution, where one large sequential read evicts your whole hot set. In Spring Boot 3 you get it via `spring-boot-starter-cache` plus the `caffeine` dependency and `spring.cache.caffeine.spec=maximumSize=10000,expireAfterWrite=10m`.

```java
Cache<String, Product> cache = Caffeine.newBuilder()
        .maximumSize(10_000)
        .expireAfterWrite(Duration.ofMinutes(10))
        .recordStats()                 // hit rate for Micrometer
        .build();

Product p = cache.get(sku, productRepository::load); // atomic compute-if-absent, no stampede per key
```

## Common follow-ups

- **"Add TTL."** Store an expiry timestamp per node and check on `get`; for proactive cleanup use a timer wheel or a priority queue by expiry. Caffeine uses a hierarchical timer wheel.
- **"LFU instead?"** LeetCode 460: map key → node, plus map frequency → doubly linked list, plus a `minFreq` pointer, all O(1).
- **"Why not just LRU everywhere?"** LRU is vulnerable to scans and ignores frequency. Databases use variants: PostgreSQL's shared buffers use a clock-sweep with usage counts, which approximates LRU cheaply.
- **"Distributed?"** Redis supports `maxmemory-policy allkeys-lru` (approximated by sampling a handful of keys, configurable with `maxmemory-samples`) and `allkeys-lfu`.

## Production story

A service I worked on had a hand-written `synchronized` LRU wrapped around `LinkedHashMap` in front of a pricing lookup. Under load, profiling showed most request threads blocked on that monitor, because every `get` reorders the list and therefore needs the lock. Replacing it with Caffeine removed the contention, and because a nightly batch was scanning all products through the same cache, the switch to W-TinyLFU also raised the daytime hit rate noticeably, since the scan no longer flushed the hot set. The interview lesson: implement the data structure to show you understand it, then say clearly that you would use the library in production and why.

## How to talk through it in the interview

1. Restate the O(1) requirement and say "this needs two structures".
2. Explain why map plus doubly linked list, and why the node stores the key.
3. Code with sentinels and three small helpers; keep `get` and `put` short.
4. Dry run the capacity 2 sequence.
5. Mention `LinkedHashMap` access order, then thread safety and Caffeine.

## Pitfalls

- Singly linked list: you cannot unlink a node in O(1) without its predecessor.
- Not refreshing recency on `put` of an existing key.
- Evicting before inserting and accidentally evicting the key you are updating.
- Forgetting `accessOrder = true` in `LinkedHashMap`, which gives FIFO, not LRU.
- Assuming `synchronized` on the outer methods is cheap under high read concurrency.
