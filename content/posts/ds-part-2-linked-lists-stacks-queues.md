---
title: "Data Structures Mastery (Part 2): Linked Lists, Stacks, Queues & Monotonic Deques"
excerpt: "Pointer manipulation with slow/fast runners, O(1) LRU Cache with HashMap + Doubly Linked List, and monotonic stacks/queues for next-greater problems."
category: "data-structures"
tags:
  - linked-list
  - stack
  - queue
  - lru-cache
  - leetcode
status: "published"
series: "Data Structures Mastery"
part: 2
createdAt: "2026-12-03T01:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Linked lists give $O(1)$ node splice/removal given a pointer; Stacks (LIFO) power parsing and monotonic span queries; Deques give $O(1)$ sliding-window min/max.

## How Pointer & LIFO/FIFO Structures Work

- **Singly / Doubly Linked List**: Nodes live anywhere on the heap connected by references. Pair a **dummy head/tail** node to eliminate null edge-cases during insertion/deletion, and use **Floyd's Tortoise & Hare** (slow + fast pointers) for cycle detection and finding midpoints in $O(1)$ space.
- **Monotonic Stack / Deque**: Maintain elements in strictly increasing or decreasing order by popping dominated elements before pushing. Each element enters and leaves at most once, keeping total time **$O(n)$**.

```mermaid
flowchart LR
    Map["HashMap (Key -> Node ref)"] -->|O1 Lookup| Node["Doubly Linked Node"]
    Head["Dummy Head (Most Recent)"] <--> Node
    Node <--> Tail["Dummy Tail (Least Recent Evict)"]
```

## Complexity & Java Standard Library Choice

| Structure | Key Operations | Java Class | Why Prefer It |
| :--- | :--- | :--- | :--- |
| **Stack (LIFO)** | `push`, `pop`, `peek` in $O(1)$ | `ArrayDeque<T>` | Never use legacy synchronized `java.util.Stack` |
| **Queue (FIFO)** | `offer`, `poll`, `peek` in $O(1)$ | `ArrayDeque<T>` | Contiguous circular buffer, low GC overhead |
| **Doubly Linked List** | $O(1)$ splice/unlink with ref | Custom `Node` / `LinkedHashMap` | Essential for `O(1)` **LRU Cache** |

## Practical Java Pattern: Monotonic Decreasing Stack

Find how many days until a warmer temperature (*Daily Temperatures*) in $O(n)$ time:

```java
public int[] dailyTemperatures(int[] temps) {
    int[] waitDays = new int[temps.length];
    Deque<Integer> stack = new ArrayDeque<>(); // stores indices of unresolved days

    for (int i = 0; i < temps.length; i++) {
        while (!stack.isEmpty() && temps[i] > temps[stack.peek()]) {
            int prevDay = stack.pop();
            waitDays[prevDay] = i - prevDay;
        }
        stack.push(i);
    }
    return waitDays;
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Modifying `next` pointers while reversing a linked list before saving `next = curr.next` drops the rest of the list.
- **LeetCode / NeetCode Classics:** *Reverse Linked List*, *Linked List Cycle*, *LRU Cache*, *Valid Parentheses*, *Daily Temperatures*, *Sliding Window Maximum*.

## Recommended Sources

- [GeeksforGeeks — Linked List, Stack & Queue](https://www.geeksforgeeks.org/data-structures/)
- [LeetCode — Stack & Linked List Patterns](https://leetcode.com/tag/monotonic-stack/)
