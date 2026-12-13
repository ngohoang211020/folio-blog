---
title: ArrayList vs LinkedList vs ArrayDeque — which do you use and why?
topic: data-structures
kind: concept
difficulty: easy
tags: [arraylist, linkedlist, arraydeque, cpu-cache]
order: 20
spokenAnswer: >-
  ArrayList is backed by a resizable array: O of one random access, amortized O of one append, and inserting or removing
  in the middle shifts elements, O of n. LinkedList is a doubly linked list: O of one insert or remove only if you already
  hold the node through an iterator; finding a position is O of n, and every element is a separate node object with two
  pointers, so it uses several times more memory and is cache-unfriendly. In practice ArrayList beats LinkedList almost
  everywhere, even for many middle inserts, because copying contiguous memory is very fast. For queues and stacks I use
  ArrayDeque, which is a circular array, faster than LinkedList and the legacy Stack class. I'd only pick LinkedList when I
  need its iterator-based removal semantics, which is rare.
createdAt: 2026-12-13T00:00:00.000Z
---

| Operation | ArrayList | LinkedList | ArrayDeque |
|---|---|---|---|
| `get(i)` | **O(1)** | O(n) | — |
| add at end | O(1) amortized | O(1) | O(1) amortized |
| add/remove at front | O(n) | O(1) | **O(1)** |
| insert in middle | O(n) shift | O(n) to find + O(1) link | — |
| Memory per element | ~4–8 B ref | ~24–40 B node + ref | ~4–8 B ref |
| CPU cache locality | excellent | poor (pointer chasing) | excellent |

## Growth
ArrayList grows by **1.5×** (`newCap = old + old >> 1`) → pre-size with `new ArrayList<>(n)` when known.

## Rules of thumb
- List → `ArrayList`.
- Queue/Deque/Stack → `ArrayDeque` (no `null`s).
- Concurrent queue → `ConcurrentLinkedQueue` / `ArrayBlockingQueue` / `LinkedBlockingQueue`.
- Immutable → `List.of(...)` / `List.copyOf(...)`.

**Trap:** `list.remove(int)` vs `remove(Object)` overload with `List<Integer>`; and `ConcurrentModificationException` when removing in a for-each loop → use `removeIf` or an `Iterator`.
