---
title: "LeetCode 215 — Kth Largest Element in an Array"
topic: coding
kind: coding
difficulty: medium
tags: [heap, quickselect, priority-queue, partition, selection]
order: 80
leetcodeUrl: https://leetcode.com/problems/kth-largest-element-in-an-array/
complexity: O(n log k) heap · O(n) average quickselect
spokenAnswer: >-
  The simplest answer is to sort and take the element at index n minus k, which is O of n log n, and I would say that
  first as the baseline. I can do better in two ways. The first is a min-heap capped at size k. I push every number and,
  whenever the heap grows past k, I pop the smallest. The heap then always holds the k largest values seen so far, and
  its top is the kth largest. That is O of n log k time and O of k space, and it works on a stream where I cannot hold
  the whole array. The second is quickselect, which is quicksort that only recurses into one side. I partition around a
  random pivot, and if the pivot lands at index n minus k I am done, otherwise I continue only on the side that contains
  that index. Average time is O of n because the work shrinks geometrically, but the worst case is O of n squared, which
  is why I pick a random pivot, and for arrays with many duplicates I use a three-way partition. I usually code the heap
  first because it is short and hard to get wrong, then quickselect if they push for linear time.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Three answers, in the order you should present them:

1. **Sort**, return `nums[n - k]`: O(n log n), the baseline.
2. **Min-heap of size k**: O(n log k) time, O(k) space, works on streams.
3. **Quickselect with a random pivot**: O(n) average, O(n²) worst case, O(1) extra space, mutates the array.

The k-th largest is the element at index `n - k` in ascending sorted order, duplicates counted.

## Problem restatement

Given an unsorted integer array and an integer k (1 ≤ k ≤ n), return the value that would sit in position k if the array were sorted from largest to smallest. Duplicates count separately: in `[3, 2, 3, 1, 2, 4, 5, 5, 6]` with k = 4 the answer is 4 (6, 5, 5, 4).

## Approaches compared

| Approach | Time | Extra space | Streaming? | Mutates input? | Notes |
|---|---|---|---|---|---|
| Full sort | O(n log n) | O(log n) for dual-pivot quicksort on `int[]` | No | Yes | Trivial, often good enough |
| Max-heap of all n, pop k times | O(n + k log n) | O(n) | No | No | Heapify is O(n) |
| **Min-heap of size k** | O(n log k) | O(k) | **Yes** | No | Best default |
| **Quickselect (random)** | O(n) avg, O(n²) worst | O(1) iterative | No | Yes | Fastest on average |
| Median of medians | O(n) worst | O(log n) | No | Yes | Theoretical, large constants |
| Counting sort | O(n + range) | O(range) | No | No | Only when values are bounded, e.g. -10⁴..10⁴ |

## Intuition

**Heap:** a min-heap of size k is a bouncer at the door of the "top k club". The smallest member is at the top. A new number only gets in if it beats that smallest member, who is then kicked out. At the end the weakest member of the club is exactly the k-th largest overall.

**Quickselect:** partitioning puts the pivot at its final sorted position p, with everything smaller to the left and everything larger or equal to the right. If p is the target index we are done. Otherwise the answer is definitely on one side, so we throw the other away. With a random pivot, each step discards a constant fraction on average, so the total work is roughly n + n/2 + n/4 + ... = 2n.

```mermaid
flowchart TD
    A["lo=0, hi=n-1, target=n-k"] --> B["pick random pivot, partition"]
    B --> C{"pivot index p vs target"}
    C -- "p == target" --> D["return nums[p]"]
    C -- "p < target" --> E["lo = p + 1"]
    C -- "p > target" --> F["hi = p - 1"]
    E --> B
    F --> B
```

## Java solution 1: min-heap of size k

```java
import java.util.PriorityQueue;

class Solution {
    public int findKthLargest(int[] nums, int k) {
        PriorityQueue<Integer> heap = new PriorityQueue<>(k + 1); // natural order = min-heap
        for (int x : nums) {
            if (heap.size() < k) {
                heap.offer(x);
            } else if (x > heap.peek()) {      // only pay log k when x actually enters the top k
                heap.poll();
                heap.offer(x);
            }
        }
        return heap.peek();
    }
}
```

The `x > heap.peek()` check is a small but real improvement over "offer, then poll if too big": on random input most elements are rejected in O(1).

## Java solution 2: quickselect (iterative, random pivot)

```java
import java.util.concurrent.ThreadLocalRandom;

class Solution {
    public int findKthLargest(int[] nums, int k) {
        int target = nums.length - k;          // index in ascending order
        int lo = 0, hi = nums.length - 1;
        while (lo < hi) {
            int pivotIdx = ThreadLocalRandom.current().nextInt(lo, hi + 1);
            int p = partition(nums, lo, hi, pivotIdx);
            if (p == target) return nums[p];
            if (p < target) lo = p + 1; else hi = p - 1;
        }
        return nums[lo];
    }

    // Lomuto partition: returns the final index of the pivot.
    private int partition(int[] a, int lo, int hi, int pivotIdx) {
        int pivot = a[pivotIdx];
        swap(a, pivotIdx, hi);                 // park pivot at the end
        int store = lo;
        for (int i = lo; i < hi; i++) {
            if (a[i] < pivot) swap(a, i, store++);
        }
        swap(a, store, hi);                    // pivot to its final place
        return store;
    }

    private void swap(int[] a, int i, int j) { int t = a[i]; a[i] = a[j]; a[j] = t; }
}
```

**Duplicates matter.** With Lomuto, an array of 10⁵ identical values always puts the pivot at `lo`, degrading to O(n²). LeetCode added test cases like this, and plain Lomuto quickselect can time out. The fix is a **three-way (Dutch national flag) partition** that returns the range `[lt, gt]` of elements equal to the pivot; if the target falls inside it, return immediately.

```java
// Three-way partition variant of the loop body
int pivot = nums[ThreadLocalRandom.current().nextInt(lo, hi + 1)];
int lt = lo, i = lo, gt = hi;
while (i <= gt) {
    if (nums[i] < pivot) swap(nums, lt++, i++);
    else if (nums[i] > pivot) swap(nums, i, gt--);
    else i++;
}
// now [lo, lt) < pivot, [lt, gt] == pivot, (gt, hi] > pivot
if (target < lt) hi = lt - 1;
else if (target > gt) lo = gt + 1;
else return pivot;
```

## Dry run (heap)

`nums = [3, 2, 1, 5, 6, 4]`, k = 2.

| x | Action | Heap after |
|---|---|---|
| 3 | size < 2, offer | [3] |
| 2 | size < 2, offer | [2, 3] |
| 1 | 1 > 2? no, skip | [2, 3] |
| 5 | 5 > 2, poll 2, offer 5 | [3, 5] |
| 6 | 6 > 3, poll 3, offer 6 | [5, 6] |
| 4 | 4 > 5? no, skip | [5, 6] |

Answer: `peek()` = 5.

## Complexity

- **Heap:** O(n log k) time, O(k) space. When k is close to n, flip it: use a max-heap of size n - k + 1, or just sort.
- **Quickselect:** expected O(n), worst O(n²) with adversarial pivots (very unlikely with randomization), O(1) extra space iteratively.
- **Sort:** `Arrays.sort(int[])` uses dual-pivot quicksort, O(n log n), and is extremely fast in practice for n around 10⁵.

## Edge cases

- k = 1 is the max, k = n is the min.
- All equal elements: the trap described above for Lomuto.
- Negative numbers: no issue; just never use `a - b` comparators in Java for large ints, which can overflow. Use `Integer.compare`.
- Input mutation: quickselect reorders the caller's array. In production, copy first or document it.

## Variants and follow-ups

| Problem | Approach |
|---|---|
| 703 Kth Largest in a Stream | Keep the size-k min-heap as class state |
| 347 Top K Frequent Elements | Count with a map, then size-k heap on frequency, or bucket sort O(n) |
| 973 K Closest Points | Size-k max-heap on distance, or quickselect |
| 295 Median from Data Stream | Two heaps |
| p99 latency in monitoring | Exact selection is too expensive at scale; use HdrHistogram, t-digest or Micrometer's percentile histograms |

## Common follow-ups

- **"Why random pivot?"** Fixed first-element pivot hits O(n²) on sorted input, which is common in real data. Randomization makes the expected time O(n) regardless of input order.
- **"Can you guarantee O(n)?"** Median of medians gives a worst-case linear bound, but its constant factor is large. Introselect falls back to it only when quickselect misbehaves.
- **"Data is 1 TB on disk?"** Stream it through a size-k heap if k is small. If k is large, partition by value ranges into files, count each bucket, and recurse into the bucket containing the target rank.

## Production story

A reporting job I reviewed computed "top 100 merchants by volume" by loading 30 million rows into a `List`, sorting them, and taking the first 100. It ran fine until heap pressure caused long GC pauses on the batch node. We rewrote it to stream rows from a JDBC cursor (with a fetch size set so the PostgreSQL driver actually streams) into a `PriorityQueue` of size 100. Memory went from gigabytes to effectively nothing and the job became I/O bound. We later pushed it into the database entirely with `ORDER BY volume DESC LIMIT 100`, which PostgreSQL executes with a bounded top-N heapsort, the same idea.

## How to talk through it in the interview

1. Clarify: k-th largest with duplicates counted, 1-based k, can I mutate the array?
2. Give sort as the baseline in one sentence.
3. Code the size-k min-heap, explaining the bouncer intuition.
4. Offer quickselect for O(n) average, explain random pivot and the duplicates trap.
5. Compare by streaming support, mutation and worst case.

## Pitfalls

- Using a max-heap of all n and popping k times when a size-k min-heap was the point.
- Off-by-one on the target index: it is `n - k`, not `k` or `k - 1`.
- Deterministic pivot leading to O(n²) on sorted input.
- Lomuto partition on many duplicates.
- Comparator `(a, b) -> b - a` overflowing for extreme values.
