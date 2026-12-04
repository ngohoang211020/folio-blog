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
> **TL;DR:** Dynamic Programming applies whenever a problem has **overlapping subproblems** and **optimal substructure**. Define the state `dp[...]`, the recurrence transition, and base cases before writing a single loop.

## Top-Down Memoization vs Bottom-Up Tabulation

Every DP problem boils down to 3 questions:
1. **State**: What variables uniquely identify a subproblem? (e.g., `dp[i]` = min coins for amount `i`).
2. **Recurrence**: How does `dp[state]` transition from smaller states?
3. **Loop Direction**: In **0/1 Knapsack** (use each item at most once) iterate capacity **backwards** (`w = W..item`); in **Unbounded Knapsack** (*Coin Change*) iterate **forwards** (`w = item..W`).

```mermaid
flowchart LR
    Rec["1. Write Brute-Force Recursion"] --> Memo["2. Add Memo Cache (Top-Down)"]
    Memo --> Tab["3. Convert to Iterative Table (Bottom-Up)"]
    Tab --> Space["4. Compress 2D -> 1D Rolling Array"]
```

## Core DP Pattern Matrix

| Pattern | Typical State | Time / Space | Representative LeetCode |
| :--- | :--- | :--- | :--- |
| **1D Linear DP** | `dp[i]` | $O(n)$ / $O(1)$ compressed | *Climbing Stairs*, *House Robber*, *Decode Ways* |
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

- **Pitfall:** Initializing `dp` with `Integer.MAX_VALUE` and adding `+ 1` causes integer overflow to `Integer.MIN_VALUE`; use `amount + 1` as sentinel infinity.
- **LeetCode / NeetCode Classics:** *House Robber*, *Coin Change*, *Partition Equal Subset Sum*, *Longest Common Subsequence*, *Edit Distance*, *Longest Increasing Subsequence*.

## Recommended Sources

- [GeeksforGeeks — Dynamic Programming Guide](https://www.geeksforgeeks.org/dynamic-programming/)
- [LeetCode — Dynamic Programming Study Plan](https://leetcode.com/studyplan/dynamic-programming/)
