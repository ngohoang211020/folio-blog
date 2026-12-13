---
title: "LeetCode 215 — Kth Largest Element in an Array"
topic: coding
kind: coding
difficulty: medium
tags: [heap, quickselect]
order: 80
leetcodeUrl: https://leetcode.com/problems/kth-largest-element-in-an-array/
complexity: O(n log k) heap · O(n) average quickselect
spokenAnswer: >-
  Sorting works in O of n log n, but I can do better. With a min-heap of size k, I push each number and pop when the size
  exceeds k; at the end the heap top is the kth largest, O of n log k time and O of k space, and it works for streams.
  Quickselect is O of n on average: partition around a random pivot like in quicksort, but only recurse into the side
  that contains the target index. Random pivots avoid the O of n squared worst case on sorted input. I'd mention both, and
  usually code the heap first because it's short and hard to get wrong, then quickselect if they ask for linear time.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Return the `k`-th largest element of an unsorted array (k-th in sorted order, not distinct).

### Min-heap of size k
```java
class Solution {
    public int findKthLargest(int[] nums, int k) {
        PriorityQueue<Integer> heap = new PriorityQueue<>();
        for (int n : nums) {
            heap.offer(n);
            if (heap.size() > k) heap.poll();
        }
        return heap.peek();
    }
}
```

### Quickselect (average O(n))
```java
class Solution {
    private final Random rnd = new Random();

    public int findKthLargest(int[] nums, int k) {
        int target = nums.length - k, lo = 0, hi = nums.length - 1;
        while (true) {
            int p = partition(nums, lo, hi, lo + rnd.nextInt(hi - lo + 1));
            if (p == target) return nums[p];
            if (p < target) lo = p + 1; else hi = p - 1;
        }
    }

    private int partition(int[] a, int lo, int hi, int pivotIdx) {
        int pivot = a[pivotIdx];
        swap(a, pivotIdx, hi);
        int store = lo;
        for (int i = lo; i < hi; i++) if (a[i] < pivot) swap(a, i, store++);
        swap(a, store, hi);
        return store;
    }

    private void swap(int[] a, int i, int j) { int t = a[i]; a[i] = a[j]; a[j] = t; }
}
```

**Follow-up:** kth largest in a stream (703) → keep the size-k heap as state; p99 latency in monitoring → histograms/t-digest instead of exact selection.
