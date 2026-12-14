---
title: "Algorithms & LeetCode Patterns (Part 4): Dynamic Programming (1D, 2D, Knapsack & LCS)"
excerpt: "From recursive memoization to bottom-up tabulation: mastering 1D DP, 0/1 vs Unbounded Knapsack, Longest Common Subsequence, and LIS."
category: "algorithms"
tags:
  - dynamic-programming
  - knapsack
  - memoization
  - leetcode
status: "published"
series: "Algorithms & LeetCode Patterns"
part: 4
createdAt: "2026-12-03T02:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** You can use Dynamic Programming when a problem has **overlapping subproblems** and **optimal substructure**. Before you write a single loop, define three things: the state `dp[...]`, the recurrence (how one state builds on others), and the base cases.

## Top-Down Memoization vs Bottom-Up Tabulation

Every DP problem comes down to 3 questions:
1. **State**: Which variables uniquely describe a subproblem? For example, `dp[i]` = the minimum number of coins for amount `i`.
2. **Recurrence**: How do you get `dp[state]` from smaller states?
3. **Loop Direction**: In **0/1 Knapsack**, you can use each item at most once. So you loop over capacity **backwards** (`w = W..item`). In **Unbounded Knapsack** (*Coin Change*), you can reuse items. So you loop **forwards** (`w = item..W`).

```mermaid
flowchart LR
    Rec["1. Write Brute-Force Recursion"] --> Memo["2. Add Memo Cache (Top-Down)"]
    Memo --> Tab["3. Convert to Iterative Table (Bottom-Up)"]
    Tab --> Space["4. Compress 2D -> 1D Rolling Array"]
```

## Core DP Pattern Matrix

Most DP problems fit one of these patterns.

| Pattern | Typical State | Time / Space | Representative LeetCode |
| :--- | :--- | :--- | :--- |
| **1D Linear DP** | `dp[i]` | $O(n)$ / $O(1)$ after compression | *Climbing Stairs*, *House Robber*, *Decode Ways* |
| **Unbounded Knapsack** | `dp[amount]` | $O(n \cdot A)$ / $O(A)$ | *Coin Change*, *Coin Change II* |
| **0/1 Knapsack** | `dp[i][sum]` | $O(n \cdot S)$ / $O(S)$ | *Partition Equal Subset Sum*, *Target Sum* |
| **2D String / Grid DP** | `dp[i][j]` | $O(m \cdot n)$ | *Unique Paths*, *Longest Common Subsequence*, *Edit Distance* |
| **LIS** | Patience sorting + Binary Search | $O(n \log n)$ | *Longest Increasing Subsequence* |

## Practical Java Pattern: 1D Space-Optimized Coin Change & Edit Distance

```java
// Unbounded Knapsack: minimum coins to make amount
public int coinChange(int[] coins, int amount) {
    int[] dp = new int[amount + 1];
    Arrays.fill(dp, amount + 1);
    dp[0] = 0;

    for (int a = 1; a <= amount; a++) {
        for (int coin : coins) {
            if (coin <= a) {
                dp[a] = Math.min(dp[a], 1 + dp[a - coin]);
            }
        }
    }
    return dp[amount] > amount ? -1 : dp[amount];
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Don't fill `dp` with `Integer.MAX_VALUE`. When you add `+ 1` to it, the value overflows and becomes `Integer.MIN_VALUE`. Use `amount + 1` as your "infinity" value instead.
- **LeetCode / NeetCode Classics to practice:** *House Robber*, *Coin Change*, *Partition Equal Subset Sum*, *Longest Common Subsequence*, *Edit Distance*, *Longest Increasing Subsequence*.

## Recommended Sources

- [GeeksforGeeks — Dynamic Programming Guide](https://www.geeksforgeeks.org/dynamic-programming/)
- [LeetCode — Dynamic Programming Study Plan](https://leetcode.com/studyplan/dynamic-programming/)
