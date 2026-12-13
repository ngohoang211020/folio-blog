---
title: "LeetCode 239 — Sliding Window Maximum"
topic: coding
kind: coding
difficulty: hard
tags: [sliding-window, monotonic-deque, deque]
order: 170
leetcodeUrl: https://leetcode.com/problems/sliding-window-maximum/
complexity: O(n) time · O(k) space
spokenAnswer: >-
  A heap gives O of n log k, but the optimal solution uses a monotonic deque of indices whose values are decreasing from
  front to back. For each new element, I pop from the back every index whose value is smaller or equal, because those can
  never be the maximum while the new element is in the window. I push the new index, and pop from the front if that index
  has slid out of the window. The front is always the maximum of the current window, so once the first window is full I
  record it. Each index is pushed and popped at most once, giving O of n. This monotonic queue idea is also used in
  rate-limiting style sliding window computations and stock span problems.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given an array and window size `k`, return the maximum of each window as it slides from left to right.

```java
class Solution {
    public int[] maxSlidingWindow(int[] nums, int k) {
        int n = nums.length;
        int[] result = new int[n - k + 1];
        ArrayDeque<Integer> dq = new ArrayDeque<>();      // indices, values decreasing
        for (int i = 0; i < n; i++) {
            while (!dq.isEmpty() && dq.peekFirst() <= i - k) dq.pollFirst();   // out of window
            while (!dq.isEmpty() && nums[dq.peekLast()] <= nums[i]) dq.pollLast(); // useless smaller ones
            dq.offerLast(i);
            if (i >= k - 1) result[i - k + 1] = nums[dq.peekFirst()];
        }
        return result;
    }
}
```

**Pattern:** monotonic stack/deque — Daily Temperatures (739), Next Greater Element (496), Largest Rectangle in Histogram (84).
