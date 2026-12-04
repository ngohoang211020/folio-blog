---
title: "Algorithms & LeetCode Patterns (Part 1): Big-O, Sorting, Binary Search & Sliding Window"
excerpt: "Asymptotic complexity rules, MergeSort vs QuickSort vs TimSort, Binary Search on Answer, and O(n) variable Sliding Window patterns."
category: "algorithms"
tags:
  - big-o
  - sorting
  - binary-search
  - sliding-window
  - leetcode
status: "published"
series: "Algorithms & LeetCode Patterns"
part: 1
createdAt: "2026-12-03T02:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Master Big-O bounds to pick algorithms before coding: Binary Search halves monotonic search spaces in $O(\log n)$, and Sliding Window collapses nested subarray loops into $O(n)$.

## Big-O, Sorting & Two Essential $O(\log n)$ / $O(n)$ Patterns

- **Sorting Trade-offs**: **MergeSort** guarantees worst-case $O(n \log n)$ and stability ($O(n)$ extra space); **QuickSort** averages $O(n \log n)$ in-place ($O(n^2)$ worst without randomized pivot); Java's `Arrays.sort(Object[])` uses **TimSort** (hybrid Merge + Insertion sort tuned for partially ordered real-world data).
- **Binary Search on Answer**: Whenever a predicate `canComplete(mid)` is monotonic (`false, false, true, true`), binary search over the answer space `[low, high]` even when no array is sorted!
- **Sliding Window**: Expand `right` to include elements; shrink `left` while the window violates a constraint.

```mermaid
flowchart TD
    Prob["Array / Substring Problem"] --> Mono{"Monotonic Predicate or Sorted?"}
    Mono -- Yes --> BS["Binary Search O(log n)"]
    Mono -- No --> Contig{"Contiguous Subarray Constraint?"}
    Contig -- Yes --> SW["Sliding Window O(n)"]
    Contig -- No --> Sort["Sort + Two Pointers O(n log n)"]
```

## Practical Java Pattern: Binary Search on Answer + Sliding Window

```java
// Binary Search on Answer: minimum eating speed (Koko Eating Bananas)
public int minEatingSpeed(int[] piles, int h) {
    int lo = 1, hi = Arrays.stream(piles).max().orElse(1);
    while (lo < hi) {
        int mid = lo + (hi - lo) / 2;
        long hours = 0;
        for (int p : piles) hours += (p + mid - 1L) / mid;
        if (hours <= h) hi = mid;
        else lo = mid + 1;
    }
    return lo;
}

// Variable Sliding Window: Longest Substring Without Repeating Characters
public int lengthOfLongestSubstring(String s) {
    Map<Character, Integer> lastSeen = new HashMap<>();
    int left = 0, best = 0;
    for (int right = 0; right < s.length(); right++) {
        char c = s.charAt(right);
        if (lastSeen.containsKey(c)) {
            left = Math.max(left, lastSeen.get(c) + 1);
        }
        lastSeen.put(c, right);
        best = Math.max(best, right - left + 1);
    }
    return best;
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** `(lo + hi) / 2` can overflow 32-bit `int`—always write `lo + (hi - lo) / 2`.
- **LeetCode / NeetCode Classics:** *Binary Search*, *Koko Eating Bananas*, *Search in Rotated Sorted Array*, *Best Time to Buy and Sell Stock*, *Longest Repeating Character Replacement*, *Minimum Window Substring*.

## Recommended Sources

- [GeeksforGeeks — Searching & Sorting Algorithms](https://www.geeksforgeeks.org/sorting-algorithms/)
- [LeetCode — Binary Search & Sliding Window Study Plans](https://leetcode.com/studyplan/)
