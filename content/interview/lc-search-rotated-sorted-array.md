---
title: "LeetCode 33 — Search in Rotated Sorted Array"
topic: coding
kind: coding
difficulty: medium
tags: [binary-search, array]
order: 120
leetcodeUrl: https://leetcode.com/problems/search-in-rotated-sorted-array/
complexity: O(log n) time · O(1) space
spokenAnswer: >-
  The array was sorted and then rotated, so at any midpoint at least one half is still sorted. I run binary search: compare
  the middle with the left end. If the left half is sorted and the target lies within its range, I search left, otherwise
  right. If instead the right half is sorted, I check whether the target lies in that range and move accordingly. Each step
  discards half, so it's O of log n. The edge cases are equal elements at boundaries, which is why I use less-than-or-equal
  when checking whether the left half is sorted, and computing mid as left plus right minus left over two to avoid overflow.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
A sorted array of distinct integers has been rotated at an unknown pivot. Return the index of `target`, or `-1`, in O(log n).

```java
class Solution {
    public int search(int[] nums, int target) {
        int lo = 0, hi = nums.length - 1;
        while (lo <= hi) {
            int mid = lo + (hi - lo) / 2;
            if (nums[mid] == target) return mid;
            if (nums[lo] <= nums[mid]) {                       // left half sorted
                if (nums[lo] <= target && target < nums[mid]) hi = mid - 1;
                else lo = mid + 1;
            } else {                                           // right half sorted
                if (nums[mid] < target && target <= nums[hi]) lo = mid + 1;
                else hi = mid - 1;
            }
        }
        return -1;
    }
}
```

**Binary search template tips:** `lo + (hi - lo) / 2`; decide inclusive/exclusive bounds once; related: Find Minimum in Rotated Sorted Array (153), search on answer space (Koko Eating Bananas 875).
