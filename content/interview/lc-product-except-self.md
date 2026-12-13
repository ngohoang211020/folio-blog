---
title: "LeetCode 238 — Product of Array Except Self"
topic: coding
kind: coding
difficulty: medium
tags: [prefix-sum, array]
order: 140
leetcodeUrl: https://leetcode.com/problems/product-of-array-except-self/
complexity: O(n) time · O(1) extra space
spokenAnswer: >-
  Division is not allowed, and it would break with zeros anyway. The idea is prefix and suffix products: the answer at i is
  the product of everything to the left times everything to the right. I do one pass left to right writing the running
  prefix product into the output array, then a second pass right to left, keeping a running suffix product in a single
  variable and multiplying it in. That's O of n time and O of one extra space besides the output. It's the same prefix
  technique used for prefix sums and range queries.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Return an array where `answer[i]` equals the product of all elements except `nums[i]`, in O(n) without division.

```java
class Solution {
    public int[] productExceptSelf(int[] nums) {
        int n = nums.length;
        int[] ans = new int[n];
        ans[0] = 1;
        for (int i = 1; i < n; i++) ans[i] = ans[i - 1] * nums[i - 1];   // prefix
        int suffix = 1;
        for (int i = n - 1; i >= 0; i--) {
            ans[i] *= suffix;                                            // × suffix
            suffix *= nums[i];
        }
        return ans;
    }
}
```

**Pattern:** prefix/suffix accumulation — also Trapping Rain Water (42), Range Sum Query (303), Subarray Sum Equals K (560, prefix sums + hash map).
