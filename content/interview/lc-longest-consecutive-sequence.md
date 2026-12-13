---
title: "LeetCode 128 — Longest Consecutive Sequence"
topic: coding
kind: coding
difficulty: medium
tags: [hash-set, array]
order: 130
leetcodeUrl: https://leetcode.com/problems/longest-consecutive-sequence/
complexity: O(n) time · O(n) space
spokenAnswer: >-
  Sorting gives O of n log n, but the problem asks for linear time. I put all numbers into a HashSet. Then for each number,
  I only start counting if number minus one is not in the set, meaning it's the start of a sequence. From there I count
  upward while number plus one exists. Each number is visited at most twice, once in the outer loop and once while
  extending a sequence, so the total is O of n. The trick is the start-of-sequence check, without it the solution becomes
  quadratic. I iterate over the set rather than the array to skip duplicates.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given an unsorted integer array, return the length of the longest run of consecutive integers (e.g. `[100,4,200,1,3,2]` → 4 for `1,2,3,4`). Must run in O(n).

```java
class Solution {
    public int longestConsecutive(int[] nums) {
        Set<Integer> set = new HashSet<>();
        for (int n : nums) set.add(n);
        int best = 0;
        for (int n : set) {
            if (set.contains(n - 1)) continue;          // not a sequence start
            int len = 1;
            while (set.contains(n + len)) len++;
            best = Math.max(best, len);
        }
        return best;
    }
}
```

**Follow-up:** Union-Find alternative; streaming input → union-find with interval merging.
