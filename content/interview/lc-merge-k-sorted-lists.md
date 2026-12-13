---
title: "LeetCode 23 — Merge k Sorted Lists"
topic: coding
kind: coding
difficulty: hard
tags: [heap, linked-list, divide-and-conquer]
order: 100
leetcodeUrl: https://leetcode.com/problems/merge-k-sorted-lists/
complexity: O(N log k) time · O(k) space
spokenAnswer: >-
  I use a min-heap holding the current head of each list. I push all non-null heads, then repeatedly pop the smallest
  node, append it to the result, and push its next node if it exists. The heap never has more than k nodes, so each of the
  N total nodes costs log k, giving O of N log k. A dummy head node makes building the result list clean. An alternative
  is divide and conquer, merging lists in pairs like merge sort, with the same complexity and no extra heap. This is
  exactly the k-way merge used in external sorting and in LSM-tree compaction, which is a nice link to databases.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Merge `k` sorted linked lists into one sorted list.

```java
class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        PriorityQueue<ListNode> heap = new PriorityQueue<>(Comparator.comparingInt(n -> n.val));
        for (ListNode head : lists) if (head != null) heap.offer(head);

        ListNode dummy = new ListNode(0), tail = dummy;
        while (!heap.isEmpty()) {
            ListNode node = heap.poll();
            tail.next = node;
            tail = node;
            if (node.next != null) heap.offer(node.next);
        }
        return dummy.next;
    }
}
```

**Complexity:** O(N log k), N = total nodes; heap O(k).

**Real-world:** k-way merge in external sort, merging sorted SSTables (LSM compaction), merging paginated results from shards (scatter-gather).
