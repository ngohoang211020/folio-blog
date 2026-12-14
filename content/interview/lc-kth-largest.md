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
  The simplest answer is to sort and take the element at index n minus k. That is O of n log n, and I would say it
  first as the baseline. I can do better in two ways. The first is a min heap capped at size k. I push every number.
  Whenever the heap grows past k, I pop the smallest. So the heap always holds the k largest values seen so far, and
  its top is the kth largest. That is O of n log k time and O of k space. It also works on a stream, where I cannot hold
  the whole array. The second is quickselect, which is quicksort that only recurses into one side. I partition around a
  random pivot. If the pivot lands at index n minus k, I am done. If not, I continue only on the side that contains
  that index. Average time is O of n, because the work shrinks geometrically. But the worst case is O of n squared.
  That is why I pick a random pivot. For arrays with many duplicates, I use a three way partition. I usually code the
  heap first, because it is short and hard to get wrong. Then I do quickselect if they push for linear time.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

There are three answers. Present them in this order:

1. **Sort**, then return `nums[n - k]`. This is O(n log n), the baseline.
2. **Min-heap of size k**: O(n log k) time and O(k) space. It works on streams.
3. **Quickselect with a random pivot**: O(n) on average, O(n²) in the worst case, O(1) extra space. It changes the array.

The k-th largest is the element at index `n - k` in ascending sorted order, with duplicates counted.

## Problem restatement

You get an unsorted integer array and an integer k (1 ≤ k ≤ n). Return the value that would sit in position k if the array were sorted from largest to smallest. Duplicates count separately. For example, in `[3, 2, 3, 1, 2, 4, 5, 5, 6]` with k = 4, the answer is 4 (6, 5, 5, 4).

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

**Heap:** think of a min-heap of size k as a bouncer at the door of the "top k club". The smallest member sits at the top. A new number only gets in if it beats that smallest member. Then the smallest member gets kicked out. At the end, the weakest member of the club is exactly the k-th largest overall.

**Quickselect:** partitioning puts the pivot at its final sorted position p. Everything smaller goes to the left, and everything larger or equal goes to the right. If p is the target index, we are done. If not, the answer is surely on one side, so we throw the other side away. With a random pivot, each step drops a constant fraction on average. So the total work is roughly n + n/2 + n/4 + ... = 2n.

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

The `x > heap.peek()` check is a small but real win over "offer, then poll if too big". On random input, most elements are rejected in O(1).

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

**Duplicates matter.** With Lomuto, an array of 10⁵ identical values always puts the pivot at `lo`. That drops you to O(n²). LeetCode added test cases like this, and plain Lomuto quickselect can time out. The fix is a **three-way (Dutch national flag) partition**. It returns the range `[lt, gt]` of elements equal to the pivot. If the target falls inside that range, return right away.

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

- **Heap:** O(n log k) time, O(k) space. When k is close to n, flip it. Use a max-heap of size n - k + 1, or just sort.
- **Quickselect:** expected O(n). The worst case is O(n²) with adversarial pivots, which is very unlikely with randomization. The iterative version uses O(1) extra space.
- **Sort:** `Arrays.sort(int[])` uses dual-pivot quicksort. It is O(n log n) and very fast in practice for n around 10⁵.

## Edge cases

- k = 1 is the max, and k = n is the min.
- All elements equal: the Lomuto trap described above.
- Negative numbers: no problem. But never use `a - b` comparators in Java for large ints, because they can overflow. Use `Integer.compare`.
- Input mutation: quickselect reorders the caller's array. In production, copy it first or document it.

## Variants and follow-ups

| Problem | Approach |
|---|---|
| 703 Kth Largest in a Stream | Keep the size-k min-heap as class state |
| 347 Top K Frequent Elements | Count with a map, then a size-k heap on frequency, or bucket sort in O(n) |
| 973 K Closest Points | Size-k max-heap on distance, or quickselect |
| 295 Median from Data Stream | Two heaps |
| p99 latency in monitoring | Exact selection costs too much at scale; use HdrHistogram, t-digest, or Micrometer's percentile histograms |

## Common follow-ups

- **"Why random pivot?"** A fixed first-element pivot hits O(n²) on sorted input, and sorted input is common in real data. With randomization, the expected time is O(n) whatever the input order.
- **"Can you guarantee O(n)?"** Median of medians gives a worst-case linear bound, but its constant factor is large. Introselect falls back to it only when quickselect behaves badly.
- **"Data is 1 TB on disk?"** If k is small, stream it through a size-k heap. If k is large, split it by value ranges into files. Count each bucket, then recurse into the bucket that holds the target rank.

## Production story

A reporting job I reviewed computed "top 100 merchants by volume". It loaded 30 million rows into a `List`, sorted them, and took the first 100. It ran fine until heap pressure caused long GC pauses on the batch node. We rewrote it to stream rows from a JDBC cursor into a `PriorityQueue` of size 100. (We set a fetch size, so the PostgreSQL driver really streams.) Memory went from gigabytes to almost nothing, and the job became I/O bound. Later we moved it fully into the database with `ORDER BY volume DESC LIMIT 100`. PostgreSQL runs that with a bounded top-N heapsort, which is the same idea.

## How to talk through it in the interview

1. Clarify: k-th largest with duplicates counted, 1-based k. Can I change the array?
2. Give sort as the baseline in one sentence.
3. Code the size-k min-heap, and explain the bouncer idea.
4. Offer quickselect for O(n) on average. Explain the random pivot and the duplicates trap.
5. Compare them by streaming support, mutation, and worst case.

## Pitfalls

- Using a max-heap of all n and popping k times, when a size-k min-heap was the point.
- Off-by-one on the target index. It is `n - k`, not `k` or `k - 1`.
- A fixed pivot that leads to O(n²) on sorted input.
- Lomuto partition on many duplicates.
- The comparator `(a, b) -> b - a` overflowing for extreme values.
