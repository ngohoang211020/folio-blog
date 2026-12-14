---
title: "Data Structures Mastery (Part 2): Linked Lists, Stacks, Queues & Monotonic Deques"
excerpt: "Moving pointers with slow and fast runners, an O(1) LRU Cache built from a HashMap and a Doubly Linked List, and monotonic stacks and queues for next-greater problems."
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
> **TL;DR:** If you have a pointer to a node, a linked list lets you splice it in or remove it in $O(1)$. Stacks (LIFO) power parsing and monotonic span queries. Deques give you $O(1)$ sliding-window min and max.

## How Pointer & LIFO/FIFO Structures Work

- **Singly / Doubly Linked List**: Nodes can live anywhere on the heap. References connect them. Add a **dummy head and tail** node. This removes the null edge cases when you insert or delete. Use **Floyd's Tortoise & Hare** (a slow pointer and a fast pointer) to detect cycles and find the midpoint in $O(1)$ space.
- **Monotonic Stack / Deque**: You keep the elements in strictly increasing or strictly decreasing order. Before you push a new element, you pop the elements it dominates. Each element goes in once and comes out at most once. So the total time stays **$O(n)$**.

```mermaid
flowchart LR
    Map["HashMap (Key -> Node ref)"] -->|O1 Lookup| Node["Doubly Linked Node"]
    Head["Dummy Head (Most Recent)"] <--> Node
    Node <--> Tail["Dummy Tail (Least Recent Evict)"]
```

## Complexity & Java Standard Library Choice

| Structure | Key Operations | Java Class | Why Prefer It |
| :--- | :--- | :--- | :--- |
| **Stack (LIFO)** | `push`, `pop`, `peek` in $O(1)$ | `ArrayDeque<T>` | Never use the old synchronized `java.util.Stack` |
| **Queue (FIFO)** | `offer`, `poll`, `peek` in $O(1)$ | `ArrayDeque<T>` | A contiguous circular buffer with low GC overhead |
| **Doubly Linked List** | $O(1)$ splice or unlink when you hold a ref | Custom `Node` / `LinkedHashMap` | You need it for an `O(1)` **LRU Cache** |

## Practical Java Pattern: Monotonic Decreasing Stack

Here's a classic, *Daily Temperatures*. For each day, find how many days you wait until a warmer temperature. We do it in $O(n)$ time:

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

- **Pitfall:** When you reverse a linked list, save `next = curr.next` first. If you change the `next` pointer before that, you lose the rest of the list.
- **LeetCode / NeetCode Classics:** *Reverse Linked List*, *Linked List Cycle*, *LRU Cache*, *Valid Parentheses*, *Daily Temperatures*, *Sliding Window Maximum*.

## Recommended Sources

- [GeeksforGeeks — Linked List, Stack & Queue](https://www.geeksforgeeks.org/data-structures/)
- [LeetCode — Stack & Linked List Patterns](https://leetcode.com/tag/monotonic-stack/)
