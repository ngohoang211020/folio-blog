---
title: "LeetCode 146 — LRU Cache"
topic: coding
kind: coding
difficulty: medium
tags: [design, hash-map, linked-list]
order: 30
leetcodeUrl: https://leetcode.com/problems/lru-cache/
complexity: O(1) per get/put · O(capacity) space
spokenAnswer: >-
  I need O of one get and put, so I combine a hash map from key to node with a doubly linked list ordered by recency.
  The head side is most recently used and the tail is least recently used, with sentinel head and tail nodes to avoid null
  checks. On get, if the key exists I move its node to the front and return the value. On put, if the key exists I update
  and move it to the front; otherwise I create a node, add it to the front and the map, and if size exceeds capacity I
  remove the node before the tail sentinel and delete it from the map. In real Java code I'd just extend LinkedHashMap
  with access order true and override removeEldestEntry, and for concurrency use Caffeine.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Design a cache with fixed `capacity` supporting `get(key)` (return value or −1) and `put(key, value)`; when full, evict the least recently used key. Both operations O(1).

## Approach
`HashMap<Integer, Node>` + doubly linked list with sentinels (most recent after `head`).

```java
class LRUCache {
    private static final class Node {
        int key, val; Node prev, next;
        Node(int k, int v) { key = k; val = v; }
    }
    private final int capacity;
    private final Map<Integer, Node> map = new HashMap<>();
    private final Node head = new Node(0, 0), tail = new Node(0, 0);

    public LRUCache(int capacity) {
        this.capacity = capacity;
        head.next = tail; tail.prev = head;
    }

    public int get(int key) {
        Node n = map.get(key);
        if (n == null) return -1;
        unlink(n); addFront(n);
        return n.val;
    }

    public void put(int key, int value) {
        Node n = map.get(key);
        if (n != null) { n.val = value; unlink(n); addFront(n); return; }
        n = new Node(key, value);
        map.put(key, n); addFront(n);
        if (map.size() > capacity) {
            Node lru = tail.prev;
            unlink(lru); map.remove(lru.key);
        }
    }

    private void unlink(Node n) { n.prev.next = n.next; n.next.prev = n.prev; }
    private void addFront(Node n) {
        n.next = head.next; n.prev = head;
        head.next.prev = n; head.next = n;
    }
}
```

**Complexity:** O(1) per op.

**Follow-ups:** thread-safety (lock striping, or Caffeine — uses W-TinyLFU, better hit rate than LRU); TTL expiry; LFU cache (LeetCode 460).
