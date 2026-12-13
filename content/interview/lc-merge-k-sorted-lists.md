---
title: "LeetCode 23 — Merge k Sorted Lists"
topic: coding
kind: coding
difficulty: hard
tags: [heap, linked-list, divide-and-conquer, priority-queue, k-way-merge]
order: 100
leetcodeUrl: https://leetcode.com/problems/merge-k-sorted-lists/
complexity: O(N log k) time · O(k) space
spokenAnswer: >-
  Let N be the total number of nodes across all k lists. The naive approaches are to dump everything into an array and
  sort, which is O of N log N and ignores that the lists are already sorted, or to merge lists one by one into an
  accumulator, which is O of N times k because early nodes get re-walked on every merge. The optimal approach is a
  k-way merge with a min-heap. I push the head of every non-empty list into a priority queue ordered by value. Then I
  repeatedly poll the smallest node, append it to the result using a dummy head and a tail pointer, and if that node has
  a next, I push the next. The heap never holds more than k nodes, so each of the N nodes costs one log k operation,
  giving O of N log k time and O of k extra space, and I reuse the existing nodes instead of allocating new ones. The
  alternative is divide and conquer, merging pairs of lists like merge sort, which has the same O of N log k time with
  no heap at all. This pattern shows up everywhere in backend systems, for example external sorting, LSM tree compaction
  in Cassandra or RocksDB, and merging sorted pages from database shards in a scatter-gather query.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Use a **min-heap of size at most k** holding the current head of each list. Poll the smallest, append it, push its successor. **O(N log k) time, O(k) space**, where N is the total node count. Equivalent alternative: **divide and conquer** pairwise merging, also O(N log k), O(log k) recursion or O(1) iterative. This is the textbook **k-way merge**, the same algorithm used in external sort and LSM-tree compaction.

## Problem restatement

You are given an array of k singly linked lists, each sorted in non-decreasing order. Produce one sorted linked list that contains every node from all of them. Some lists, or the array itself, may be empty.

Example: `[1→4→5, 1→3→4, 2→6]` → `1→1→2→3→4→4→5→6`.

## Brute force to optimal

| Approach | Idea | Time | Extra space |
|---|---|---|---|
| Collect + sort | Copy all values into an array, sort, rebuild | O(N log N) | O(N) |
| Scan k heads each step | Linear scan for min head, k comparisons per output node | O(N · k) | O(1) |
| Sequential merge | `acc = merge(acc, list[i])` for i = 1..k-1 | O(N · k) | O(1) |
| **Min-heap k-way merge** | Heap of current heads | **O(N log k)** | O(k) |
| **Divide and conquer** | Merge pairs, halving the number of lists each round | **O(N log k)** | O(1) iterative |

Why sequential merging is O(N · k): assume each list has N/k nodes. The accumulator grows to N/k, 2N/k, ..., N, and each merge walks the whole accumulator, giving roughly (N/k)(1 + 2 + ... + k) ≈ N·k/2.

## Intuition

At any moment, the next node in the global sorted order must be one of the k current heads, because each list is sorted. So the problem reduces to "repeatedly find the minimum of k candidates, where one candidate changes each step". A binary heap does exactly that in O(log k) per change.

```mermaid
sequenceDiagram
    participant L as k input lists
    participant H as Min-heap of size at most k
    participant R as Result list
    L->>H: push head of each non-empty list
    loop until heap empty
        H->>R: poll smallest node, append to tail
        R->>L: node.next exists?
        L->>H: push node.next
    end
```

## Java solution 1: min-heap

```java
import java.util.Comparator;
import java.util.PriorityQueue;

class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        if (lists == null || lists.length == 0) return null;

        PriorityQueue<ListNode> heap = new PriorityQueue<>(
                lists.length,
                Comparator.comparingInt(n -> n.val)   // safe: no subtraction overflow
        );
        for (ListNode head : lists) {
            if (head != null) heap.offer(head);       // skip empty lists
        }

        ListNode dummy = new ListNode(0);             // avoids special-casing the first node
        ListNode tail = dummy;
        while (!heap.isEmpty()) {
            ListNode node = heap.poll();
            tail.next = node;                          // reuse node, no allocation
            tail = node;
            if (node.next != null) heap.offer(node.next);
        }
        tail.next = null;                              // defensive; last node already points to null
        return dummy.next;
    }
}
```

## Java solution 2: divide and conquer (iterative, no heap)

```java
class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        if (lists == null || lists.length == 0) return null;
        int k = lists.length;
        // Merge lists at distance `step`: (0,1),(2,3)..., then (0,2),(4,6)..., and so on.
        for (int step = 1; step < k; step *= 2) {
            for (int i = 0; i + step < k; i += 2 * step) {
                lists[i] = mergeTwo(lists[i], lists[i + step]);
            }
        }
        return lists[0];
    }

    private ListNode mergeTwo(ListNode a, ListNode b) {
        ListNode dummy = new ListNode(0), tail = dummy;
        while (a != null && b != null) {
            if (a.val <= b.val) { tail.next = a; a = a.next; }   // <= keeps it stable
            else                { tail.next = b; b = b.next; }
            tail = tail.next;
        }
        tail.next = (a != null) ? a : b;
        return dummy.next;
    }
}
```

There are about log₂ k rounds, and every round touches each of the N nodes once, so O(N log k), with O(1) extra memory and no recursion. It mutates the input array, which is fine here, but say so.

## Dry run (heap)

Lists: A = `1→4→5`, B = `1→3→4`, C = `2→6`.

| Step | Heap before poll (values) | Polled | Pushed | Result so far |
|---|---|---|---|---|
| init | A1, B1, C2 | | | |
| 1 | 1, 1, 2 | A1 | A4 | 1 |
| 2 | 1, 2, 4 | B1 | B3 | 1 1 |
| 3 | 2, 3, 4 | C2 | C6 | 1 1 2 |
| 4 | 3, 4, 6 | B3 | B4 | 1 1 2 3 |
| 5 | 4, 4, 6 | A4 (tie with B4) | A5 | 1 1 2 3 4 |
| 6 | 4, 5, 6 | B4 | none (B done) | 1 1 2 3 4 4 |
| 7 | 5, 6 | A5 | none (A done) | 1 1 2 3 4 4 5 |
| 8 | 6 | C6 | none | 1 1 2 3 4 4 5 6 |

Note that the heap does not guarantee which of two equal values comes first, so this merge is **not stable**. If stability matters, break ties by list index.

## Complexity

- **Heap:** each of the N nodes is offered and polled once at O(log k): O(N log k). The heap holds at most k references: O(k).
- **Divide and conquer:** O(N log k) time, O(1) extra iteratively (O(log k) if written recursively).
- When k = 1, both degrade gracefully to O(N). When k ≈ N (lists of length 1), it becomes O(N log N), which matches a sort, as it should.

## Edge cases

- `lists` is empty or contains only nulls → return null.
- One list → return it as is.
- Lists of very different lengths: the heap handles it naturally; once short lists are exhausted, the heap shrinks.
- Duplicate values across lists: preserved, all copies appear.
- Comparator `(a, b) -> a.val - b.val` can overflow for extreme values; use `Comparator.comparingInt`.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| 21 Merge Two Sorted Lists | The building block used by divide and conquer |
| 378 Kth Smallest in a Sorted Matrix | Rows are k sorted lists; heap of (value, row, col), stop at the k-th poll |
| 373 Find K Pairs with Smallest Sums | Implicit k-way merge over pair sequences |
| 632 Smallest Range Covering K Lists | Heap of heads plus current max; shrink range as you poll |
| Merge k sorted arrays / iterators | Heap of `(value, sourceIndex, position)` records instead of nodes |

## Common follow-ups

- **"Heap or divide and conquer, which do you prefer?"** Same Big O. The heap version works on **streams and iterators** where you cannot see the whole list, which is why databases and Kafka-style log readers use it. Divide and conquer has better constants and no extra memory for in-memory linked lists.
- **"The lists are huge files on disk."** That is external merge sort: open k buffered readers, keep one record per reader in the heap, write the output sequentially. The fan-in k is limited by memory for buffers and file handles, so very large merges are done in multiple passes.
- **"Results from k database shards, each returning sorted pages?"** Scatter-gather: request page 1 sorted from every shard, merge with a heap, and to return the global top M you need up to M rows from **each** shard. This is why deep pagination on sharded stores like Elasticsearch gets expensive, and why search-after or keyset cursors are preferred over large offsets.

## Production story

We had an API that listed a customer's transactions across several regional databases, sorted by timestamp, with paging. The first version fetched the full page size from each region, concatenated in Java, and called `sort`, which was fine at three regions but wasteful. When we moved to a cursor-based design, each region returned a sorted stream, and the aggregator became a heap-based k-way merge over k JDBC result iterators that stopped after the page was filled, then encoded the last timestamp plus ID per region as the next cursor. Memory use became O(k) rows instead of k pages, and the slowest region no longer had to deliver a full page before we could start returning results. The same pattern sits under LSM-tree compaction in RocksDB and Cassandra, where many sorted SSTables are merged into one.

## How to talk through it in the interview

1. Define N and k up front, since the complexity is stated in both.
2. Dismiss collect-and-sort and sequential merging, quantifying why sequential is O(N·k).
3. Explain "next output is always one of the k heads", then code the heap with a dummy node.
4. Dry run a few steps, state O(N log k) time and O(k) space.
5. Offer divide and conquer, compare the two, and connect to external sort, LSM compaction and shard merging.

## Pitfalls

- Pushing null heads into the `PriorityQueue` (throws `NullPointerException`).
- Comparator overflow with subtraction.
- Creating new nodes for every value instead of relinking existing ones (doubles memory).
- Sequential merging and calling it optimal.
- Forgetting that heap merges are not stable when equal keys must keep source order.
