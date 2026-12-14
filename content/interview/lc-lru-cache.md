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
  lookup. A doubly linked list keeps the entries ordered by recency. The most recently used entry sits right after a
  head sentinel. The least recently used entry sits right before a tail sentinel. With the sentinels, I never have to
  check for null when I link or unlink. On get, if the key is missing, I return minus one. If not, I unlink the node,
  put it back at the front, and return its value. On put, if the key exists, I update the value and move it to the
  front. If not, I create a node and add it to the map and to the front of the list. If the size is now above capacity,
  I evict the node just before the tail and remove its key from the map. That is why each node stores its key. Every
  step is a pointer swap or a hash operation, so both calls are O of one. In real Java code, I would not write this by
  hand. LinkedHashMap with access order set to true, plus an overridden removeEldestEntry, is a ten line LRU. For
  anything concurrent, I would use Caffeine. It uses a W TinyLFU policy, which has a better hit rate than pure LRU.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Use a **HashMap + doubly linked list**, with head and tail **sentinels**. The map gives you O(1) key → node. The list gives you O(1) "move to front" and "evict from back". Each node stores its key, so eviction can remove it from the map. In production Java, use `LinkedHashMap(cap, 0.75f, true)` + `removeEldestEntry` for single-threaded code, and **Caffeine** for concurrent caches.

## Problem restatement

Build a cache object that you create with a positive capacity. `get(key)` returns the stored value, or -1 if it is missing. It counts as a use. `put(key, value)` inserts or updates, and it also counts as a use. When an insert would push the size above capacity, you throw away the least recently used entry first. Both operations must run in O(1) average time.

## Brute force to optimal

| Approach | get | put | Problem |
|---|---|---|---|
| HashMap + a timestamp per entry, scan for the min on evict | O(1) | O(n) | Eviction scans everything |
| HashMap + `ArrayList`/`ArrayDeque` of keys | O(n) (remove from the middle) | O(n) | Move-to-front is linear |
| HashMap + `TreeMap<timestamp, key>` | O(log n) | O(log n) | Correct, but not O(1) |
| **HashMap + doubly linked list** | **O(1)** | **O(1)** | The intended answer |

Here is the key insight. We only need three list operations: "remove this specific node", "insert at front", and "remove last". A doubly linked list does all three in O(1), **if you already hold a pointer to the node**. And the hash map gives you exactly that pointer.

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

`LinkedHashMap` is really a `HashMap` whose entries are also linked through a doubly linked list. With `accessOrder = true`, `get`, `put`, and `getOrDefault` move the entry to the tail. So the head is the eldest. That is the opposite direction from my hand-rolled version, but it does not matter.

## Dry run

Capacity 2.

| Op | Result | List (MRU → LRU) | Notes |
|---|---|---|---|
| put(1, 1) | | 1 | |
| put(2, 2) | | 2, 1 | |
| get(1) | 1 | 1, 2 | 1 moves to the front |
| put(3, 3) | | 3, 1 | size 3 > 2, evict tail.prev = 2 |
| get(2) | -1 | 3, 1 | evicted |
| put(4, 4) | | 4, 3 | evict 1 |
| get(1) | -1 | 4, 3 | |
| get(3) | 3 | 3, 4 | |
| get(4) | 4 | 4, 3 | |

## Complexity

- **Time:** O(1) average for both operations. The hash map is expected O(1), and the list operations are O(1).
- **Space:** O(capacity). Each entry costs a `Node` (object header plus two ints and two references, roughly 32 bytes with compressed oops). It also costs a boxed `Integer` key for most values, and a `HashMap` node. So in practice it is about 80 to 100 bytes per entry.

## Edge cases

- Updating an existing key must not trigger eviction, and it must refresh recency.
- Capacity 1: every new key evicts the previous one.
- `get` on a missing key must not change anything.
- If you forget to store the key in the node, eviction is impossible without a reverse lookup.

## Thread safety and production caches

The LeetCode version is **not thread-safe**. Even `get` changes the list. Here are the options, from simplest to best:

| Option | Behavior | Downside |
|---|---|---|
| `Collections.synchronizedMap(new LruCache<>(n))` | One lock around everything | Every read is a write under the lock, so contention scales badly |
| `ReentrantLock` around a hand-rolled cache | Same as above, but explicit | Same |
| Lock striping (N segments, each with its own LRU) | Less contention | LRU is only approximate, per segment |
| **Caffeine** | Lock-free reads, recency updates buffered and applied in batches, W-TinyLFU eviction | An extra dependency (worth it) |

Caffeine records accesses into ring buffers. It replays them later, asynchronously, under a lock, so reads do not fight each other. Its W-TinyLFU policy uses a small admission window plus a frequency sketch. Together they decide if a new entry is worth evicting an existing one. This protects you from scan pollution, where one large sequential read evicts your whole hot set. In Spring Boot 3, you get it with `spring-boot-starter-cache` plus the `caffeine` dependency and `spring.cache.caffeine.spec=maximumSize=10000,expireAfterWrite=10m`.

```java
Cache<String, Product> cache = Caffeine.newBuilder()
        .maximumSize(10_000)
        .expireAfterWrite(Duration.ofMinutes(10))
        .recordStats()                 // hit rate for Micrometer
        .build();

Product p = cache.get(sku, productRepository::load); // atomic compute-if-absent, no stampede per key
```

## Common follow-ups

- **"Add TTL."** Store an expiry timestamp in each node and check it on `get`. For proactive cleanup, use a timer wheel or a priority queue ordered by expiry. Caffeine uses a hierarchical timer wheel.
- **"LFU instead?"** That is LeetCode 460. Use a map key → node, plus a map frequency → doubly linked list, plus a `minFreq` pointer. All of it is O(1).
- **"Why not just LRU everywhere?"** LRU is weak against scans, and it ignores frequency. Databases use variants. PostgreSQL's shared buffers use a clock-sweep with usage counts, which approximates LRU cheaply.
- **"Distributed?"** Redis supports `maxmemory-policy allkeys-lru` and `allkeys-lfu`. The LRU is approximated by sampling a handful of keys, and you can tune it with `maxmemory-samples`.

## Production story

A service I worked on had a hand-written `synchronized` LRU around `LinkedHashMap`, in front of a pricing lookup. Under load, profiling showed most request threads blocked on that monitor. Why? Every `get` reorders the list, so it needs the lock. Replacing it with Caffeine removed the contention. There was a bonus, too. A nightly batch scanned all products through the same cache. With W-TinyLFU, the scan no longer flushed the hot set, so the daytime hit rate went up noticeably. The interview lesson: implement the data structure to show you understand it. Then say clearly that you would use the library in production, and why.

## How to talk through it in the interview

1. Restate the O(1) requirement and say "this needs two structures".
2. Explain why you use a map plus a doubly linked list, and why the node stores the key.
3. Code it with sentinels and three small helpers. Keep `get` and `put` short.
4. Dry run the capacity 2 sequence.
5. Mention `LinkedHashMap` access order, then thread safety and Caffeine.

## Pitfalls

- A singly linked list: you cannot unlink a node in O(1) without its predecessor.
- Not refreshing recency on a `put` of an existing key.
- Evicting before inserting, and by accident evicting the key you are updating.
- Forgetting `accessOrder = true` in `LinkedHashMap`. That gives you FIFO, not LRU.
- Assuming `synchronized` on the outer methods is cheap under high read concurrency.
