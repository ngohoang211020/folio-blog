---
title: "LeetCode 322 — Coin Change (dynamic programming)"
topic: coding
kind: coding
difficulty: medium
tags: [dynamic-programming]
order: 90
leetcodeUrl: https://leetcode.com/problems/coin-change/
complexity: O(amount × coins) time · O(amount) space
spokenAnswer: >-
  Greedy doesn't work for arbitrary coin systems, so I use dynamic programming. Let dp of a be the minimum number of
  coins to make amount a. dp of zero is zero, and for every amount from one to the target, dp of a is one plus the minimum
  of dp of a minus coin, over all coins that fit. I initialize everything to amount plus one as infinity, and at the end if
  dp of amount is still larger than amount, it's impossible, so return minus one. It's O of amount times number of coins
  time and O of amount space. I'd explain the recurrence first, maybe show the top-down memoized version, then convert to
  the bottom-up table.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given coin denominations and an `amount`, return the fewest coins needed to make that amount, or `-1` if impossible (unlimited coins of each kind).

## Recurrence
`dp[0] = 0`, `dp[a] = 1 + min(dp[a - c])` for each coin `c ≤ a`.

```java
class Solution {
    public int coinChange(int[] coins, int amount) {
        int[] dp = new int[amount + 1];
        Arrays.fill(dp, amount + 1);          // "infinity"
        dp[0] = 0;
        for (int a = 1; a <= amount; a++) {
            for (int c : coins) {
                if (c <= a) dp[a] = Math.min(dp[a], dp[a - c] + 1);
            }
        }
        return dp[amount] > amount ? -1 : dp[amount];
    }
}
```

**Complexity:** O(amount × |coins|) time, O(amount) space.

**DP interview recipe:** define state → recurrence → base case → order of evaluation → space optimization. Related: Coin Change II (518, count ways — loop coins outer), Longest Increasing Subsequence (300).
