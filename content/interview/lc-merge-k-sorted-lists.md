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
  Let N be the total number of nodes across all k lists. There are two naive ideas. The first is to dump everything
  into an array and sort it. That is O of N log N, and it ignores that the lists are already sorted. The second is to
  merge the lists one by one into an accumulator. That is O of N times k, because early nodes get walked again on every
  merge. The best approach is a k-way merge with a min-heap. I push the head of every non-empty list into a priority
  queue ordered by value. Then I keep polling the smallest node. I append it to the result with a dummy head and a tail
  pointer. If that node has a next node, I push the next node. The heap never holds more than k nodes. So each of the N
  nodes costs one log k operation. That gives O of N log k time and O of k extra space. I also reuse the existing nodes
  instead of creating new ones. The other option is divide and conquer. I merge pairs of lists, like merge sort. It has
  the same O of N log k time and needs no heap at all. This pattern shows up all over backend systems. Think of external
  sorting, LSM tree compaction in Cassandra or RocksDB, and merging sorted pages from database shards in a scatter
  gather query.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Use a **min-heap of size at most k**. It holds the current head of each list. Poll the smallest node, append it, and push the node that comes after it. This gives **O(N log k) time and O(k) space**, where N is the total number of nodes. There is an equal alternative: **divide and conquer**, where you merge lists in pairs. It is also O(N log k), with O(log k) space if recursive or O(1) if iterative. This is the textbook **k-way merge**. It is the same algorithm used in external sort and LSM-tree compaction.

## Problem restatement

You get an array of k singly linked lists. Each list is sorted in non-decreasing order. You must build one sorted linked list that contains every node from all of them. Some lists may be empty. The array itself may also be empty.

Example: `[1→4→5, 1→3→4, 2→6]` → `1→1→2→3→4→4→5→6`.

## Brute force to optimal

| Approach | Idea | Time | Extra space |
|---|---|---|---|
| Collect + sort | Copy all values into an array, sort, rebuild | O(N log N) | O(N) |
| Scan k heads each step | Scan all heads for the min, k comparisons per output node | O(N · k) | O(1) |
| Sequential merge | `acc = merge(acc, list[i])` for i = 1..k-1 | O(N · k) | O(1) |
| **Min-heap k-way merge** | Heap of current heads | **O(N log k)** | O(k) |
| **Divide and conquer** | Merge pairs, so the number of lists halves each round | **O(N log k)** | O(1) iterative |

Why is sequential merging O(N · k)? Say each list has N/k nodes. The accumulator grows to N/k, then 2N/k, and so on up to N. Each merge walks the whole accumulator. So the total work is about (N/k)(1 + 2 + ... + k) ≈ N·k/2.

## Intuition

Each list is sorted. So at any moment, the next node in the global sorted order must be one of the k current heads. The problem becomes this: "find the minimum of k candidates again and again, where one candidate changes each step". A binary heap does exactly that, in O(log k) per change.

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

There are about log₂ k rounds. Every round touches each of the N nodes once. So the total is O(N log k), with O(1) extra memory and no recursion. Note that it changes the input array. That is fine here, but say it out loud in the interview.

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

The heap does not promise which of two equal values comes out first. So this merge is **not stable**. If you need stability, break ties by list index.

## Complexity

- **Heap:** each of the N nodes is offered once and polled once, at O(log k) each. That is O(N log k). The heap holds at most k references, so space is O(k).
- **Divide and conquer:** O(N log k) time. Extra space is O(1) when iterative, or O(log k) when written recursively.
- When k = 1, both drop down nicely to O(N). When k ≈ N (lists of length 1), it becomes O(N log N). That matches a normal sort, as it should.

## Edge cases

- `lists` is empty or holds only nulls: return null.
- Only one list: return it as it is.
- Lists of very different lengths: the heap handles this on its own. When the short lists run out, the heap just gets smaller.
- Duplicate values across lists: they are kept, and all copies show up.
- The comparator `(a, b) -> a.val - b.val` can overflow for extreme values. Use `Comparator.comparingInt` instead.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| 21 Merge Two Sorted Lists | The building block that divide and conquer uses |
| 378 Kth Smallest in a Sorted Matrix | Rows are k sorted lists; heap of (value, row, col), stop at the k-th poll |
| 373 Find K Pairs with Smallest Sums | A hidden k-way merge over sequences of pairs |
| 632 Smallest Range Covering K Lists | Heap of heads plus the current max; shrink the range as you poll |
| Merge k sorted arrays / iterators | Heap of `(value, sourceIndex, position)` records instead of nodes |

## Common follow-ups

- **"Heap or divide and conquer, which do you prefer?"** Both have the same Big O. The heap version works on **streams and iterators**, where you cannot see the whole list. That is why databases and Kafka-style log readers use it. Divide and conquer has better constants and needs no extra memory for in-memory linked lists.
- **"The lists are huge files on disk."** Then it is external merge sort. Open k buffered readers. Keep one record per reader in the heap. Write the output in order. The fan-in k is limited by memory for buffers and by file handles. So very large merges run in several passes.
- **"Results come from k database shards, each returning sorted pages?"** This is scatter-gather. Ask every shard for page 1, sorted. Merge with a heap. To return the global top M, you need up to M rows from **each** shard. That is why deep pagination on sharded stores like Elasticsearch gets expensive. It is also why people prefer search-after or keyset cursors over large offsets.

## Production story

We had an API that listed a customer's transactions across several regional databases. The list was sorted by timestamp and had paging. The first version fetched a full page from each region, joined the results in Java, and called `sort`. That was fine with three regions, but it wasted work. Then we moved to a cursor-based design. Each region returned a sorted stream. The aggregator became a heap-based k-way merge over k JDBC result iterators. It stopped once the page was full. Then it encoded the last timestamp plus ID for each region as the next cursor. Memory use dropped to O(k) rows instead of k pages. Also, the slowest region no longer had to send a full page before we could start returning results. The same pattern sits under LSM-tree compaction in RocksDB and Cassandra, where many sorted SSTables are merged into one.

## How to talk through it in the interview

1. Define N and k first, because the complexity uses both.
2. Rule out collect-and-sort and sequential merging. Show with numbers why sequential is O(N·k).
3. Explain that "the next output is always one of the k heads". Then code the heap with a dummy node.
4. Dry run a few steps. State O(N log k) time and O(k) space.
5. Offer divide and conquer and compare the two. Then connect it to external sort, LSM compaction, and shard merging.

## Pitfalls

- Pushing null heads into the `PriorityQueue` (it throws `NullPointerException`).
- Comparator overflow when you use subtraction.
- Creating a new node for every value instead of relinking the existing ones (this doubles memory).
- Using sequential merging and calling it optimal.
- Forgetting that heap merges are not stable when equal keys must keep their source order.
