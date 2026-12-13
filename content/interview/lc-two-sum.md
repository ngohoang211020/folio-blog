---
title: "LeetCode 1 — Two Sum"
topic: coding
kind: coding
difficulty: easy
tags: [hash-map, array]
order: 10
leetcodeUrl: https://leetcode.com/problems/two-sum/
complexity: O(n) time · O(n) space
spokenAnswer: >-
  Brute force checks every pair, which is O of n squared. Better: walk the array once with a hash map from value to
  index. For each number, compute the complement, target minus the number. If the complement is already in the map, I've
  found the pair and return both indices. Otherwise I put the current number and index into the map. That's one pass, O of
  n time and O of n space. I insert after checking so I don't use the same element twice. If the array were sorted, I'd use
  two pointers instead for O of one extra space.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given an integer array `nums` and an integer `target`, return the indices of the two numbers that add up to `target`. Exactly one solution exists; an element can't be used twice.

## Approach
One pass with `HashMap<value, index>`: for each `x`, look up `target - x` before inserting `x`.

```java
class Solution {
    public int[] twoSum(int[] nums, int target) {
        Map<Integer, Integer> seen = new HashMap<>();
        for (int i = 0; i < nums.length; i++) {
            Integer j = seen.get(target - nums[i]);
            if (j != null) return new int[]{j, i};
            seen.put(nums[i], i);
        }
        throw new IllegalArgumentException("no solution");
    }
}
```

**Complexity:** O(n) time, O(n) space.

**Follow-ups:** sorted input → two pointers O(1) space; return all unique pairs (3Sum style) → sort + skip duplicates; stream of numbers → keep the map as state.
