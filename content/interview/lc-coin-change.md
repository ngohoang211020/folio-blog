---
title: "LeetCode 322 — Coin Change (dynamic programming)"
topic: coding
kind: coding
difficulty: medium
tags: [dynamic-programming, unbounded-knapsack, bfs, memoization]
order: 90
leetcodeUrl: https://leetcode.com/problems/coin-change/
complexity: O(amount × coins) time · O(amount) space
spokenAnswer: >-
  My first instinct might be greedy, always take the biggest coin, but that only works for canonical coin systems like
  real currencies. With coins one, three and four and amount six, greedy picks four plus one plus one, three coins,
  while three plus three is two. So I use dynamic programming. I define dp of a as the minimum number of coins needed to
  make amount a. The base case is dp of zero equals zero. For every amount from one up to the target, dp of a is one plus
  the minimum of dp of a minus c, over every coin c that is not larger than a. I fill the array with amount plus one as a
  safe infinity, since no answer can need more than amount coins, which also avoids integer overflow from adding one to
  max value. At the end, if dp of amount is still above amount, it is unreachable and I return minus one. Time is O of
  amount times the number of coins and space is O of amount. In the interview I would state the recurrence first, maybe
  sketch the top-down memoized version, then show the bottom-up table, and mention that you can also see it as a
  shortest path, so BFS over amounts works too.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

This is an **unbounded knapsack / shortest path** problem. Greedy fails for non-canonical coin sets, so define `dp[a]` = fewest coins summing to `a`, with `dp[0] = 0` and `dp[a] = 1 + min(dp[a - c])` over coins `c ≤ a`. Fill bottom-up with `amount + 1` as infinity. O(amount × k) time, O(amount) space, where k is the number of coin types.

## Problem restatement

You are given a list of coin denominations, with an unlimited supply of each, and a target amount. Return the smallest number of coins whose values add up exactly to the target. If no combination works, return -1. A target of 0 needs 0 coins.

Examples: coins `[1, 2, 5]`, amount `11` gives `3` (5 + 5 + 1). Coins `[2]`, amount `3` gives `-1`.

## Why greedy fails

| Coins | Amount | Greedy (largest first) | Optimal |
|---|---|---|---|
| 1, 5, 10, 25 | 30 | 25 + 5 = 2 coins | 2 coins (greedy happens to work) |
| 1, 3, 4 | 6 | 4 + 1 + 1 = 3 coins | 3 + 3 = 2 coins |
| 2, 5 | 6 | 5, then stuck at 1 → fails | 2 + 2 + 2 = 3 coins |

Greedy is only correct for **canonical** coin systems, and the problem gives arbitrary ones. Showing a counterexample quickly is the best way to justify DP to the interviewer.

## Brute force to optimal

1. **Plain recursion:** `f(a) = 1 + min(f(a - c))`. It recomputes the same sub-amounts over and over, exponential in the worst case (roughly k^(amount / minCoin)).
2. **Top-down memoization:** cache `f(a)`. Each amount is solved once, each solve tries k coins: O(amount × k). Recursion depth can reach `amount` (e.g. coin 1, amount 10⁴), which is a real stack overflow risk in Java.
3. **Bottom-up tabulation:** same complexity, iterative, no stack risk. This is the version to code.
4. **BFS over amounts:** nodes are amounts 0..target, an edge `a → a + c` costs one coin. The fewest coins is the shortest path in an unweighted graph, so BFS finds it and can stop early when it hits the target.

## Intuition

Look at the **last coin** used in an optimal solution for amount `a`. Whatever it is, say `c`, the remaining coins must form an optimal solution for `a - c` (otherwise you could swap in a better one). So the answer for `a` is one coin plus the best of the sub-answers, and the sub-answers are all for smaller amounts, which gives a natural left-to-right fill order.

```mermaid
flowchart LR
    A["dp[11]"] --> B["dp[10] + 1 (coin 1)"]
    A --> C["dp[9] + 1 (coin 2)"]
    A --> D["dp[6] + 1 (coin 5)"]
    D --> E["dp[1] + 1 (coin 5)"]
    E --> F["dp[0] + 1 (coin 1)"]
    F --> G["dp[0] = 0"]
```

## Java solution (bottom-up)

```java
import java.util.Arrays;

class Solution {
    public int coinChange(int[] coins, int amount) {
        // dp[a] = fewest coins to make a; amount + 1 acts as infinity.
        // It is safe because the answer can never exceed amount (smallest coin is at least 1),
        // and unlike Integer.MAX_VALUE it does not overflow when we add 1.
        int[] dp = new int[amount + 1];
        Arrays.fill(dp, amount + 1);
        dp[0] = 0;

        for (int a = 1; a <= amount; a++) {
            for (int c : coins) {
                if (c <= a) {
                    dp[a] = Math.min(dp[a], dp[a - c] + 1);
                }
            }
        }
        return dp[amount] > amount ? -1 : dp[amount];
    }
}
```

Swapping the loops (coins outer, amounts inner) gives the same answer for the minimum-count problem, because the min does not care about the order in which combinations are discovered. Coins-outer is slightly more cache friendly, and it is the order you need for the counting variant below.

## Java solution (top-down, for discussion)

```java
import java.util.Arrays;

class Solution {
    private int[] memo;

    public int coinChange(int[] coins, int amount) {
        memo = new int[amount + 1];
        Arrays.fill(memo, -2);            // -2 = not computed yet
        return solve(coins, amount);
    }

    private int solve(int[] coins, int a) {
        if (a == 0) return 0;
        if (a < 0) return -1;
        if (memo[a] != -2) return memo[a];
        int best = Integer.MAX_VALUE;
        for (int c : coins) {
            int sub = solve(coins, a - c);
            if (sub >= 0) best = Math.min(best, sub + 1);
        }
        return memo[a] = (best == Integer.MAX_VALUE) ? -1 : best;
    }
}
```

## Dry run

Coins `[1, 2, 5]`, amount `11`. INF = 12.

| a | candidates (c → dp[a-c]+1) | dp[a] |
|---|---|---|
| 0 | base | 0 |
| 1 | 1 → 1 | 1 |
| 2 | 1 → 2, 2 → 1 | 1 |
| 3 | 1 → 2, 2 → 2 | 2 |
| 4 | 1 → 3, 2 → 2 | 2 |
| 5 | 1 → 3, 2 → 3, 5 → 1 | 1 |
| 6 | 1 → 2, 2 → 3, 5 → 2 | 2 |
| 7 | 1 → 3, 2 → 2, 5 → 2 | 2 |
| 8 | 1 → 3, 2 → 3, 5 → 3 | 3 |
| 9 | 1 → 4, 2 → 3, 5 → 3 | 3 |
| 10 | 1 → 4, 2 → 4, 5 → 2 | 2 |
| 11 | 1 → 3, 2 → 4, 5 → 3 | **3** |

## Complexity

- **Time:** O(amount × k). With LeetCode limits (amount up to 10⁴, up to 12 coins) that is about 120,000 operations.
- **Space:** O(amount) for the table. You cannot reduce it to O(1) the way Fibonacci can, because `dp[a]` depends on `dp[a - c]` for arbitrary `c`, not just the previous cell.
- This is **pseudo-polynomial**: polynomial in the numeric value of `amount`, exponential in its bit length. Worth saying if the interviewer asks "what if amount is 10¹²?". The general problem is NP-hard.

## Edge cases

- `amount == 0` returns 0, even if `coins` is weird.
- No coin fits (`coins = [5]`, `amount = 3`) returns -1.
- Coins larger than the amount are simply skipped by the `c <= a` check.
- Using `Integer.MAX_VALUE` as infinity then doing `+ 1` overflows to a negative number and corrupts the min. That is why `amount + 1` is used.
- Duplicate coins are harmless; dedupe if you want a tiny speedup.

## Variants and follow-ups

| Problem | Twist | Key change |
|---|---|---|
| 518 Coin Change II | Count the number of combinations | `dp[a] += dp[a - c]`, **coins outer loop** so each combination is counted once regardless of order |
| 377 Combination Sum IV | Count ordered sequences | Amounts outer loop, so permutations are counted separately |
| Bounded coins | Each coin limited to n uses | 0/1 knapsack with iterating amount downwards, or binary splitting of counts |
| Reconstruct the coins | Return which coins | Keep `parent[a] = c` when `dp[a]` improves, then walk back from `amount` |
| 279 Perfect Squares | Coins are 1, 4, 9, ... | Same DP, or BFS |

## Common follow-ups

- **"Why is the loop order irrelevant here but important for 518?"** Minimum is order-insensitive. For counting, amount-outer counts `1+2` and `2+1` as different paths to 3, which is the permutation count; coin-outer only allows coins in a fixed order, giving combinations.
- **"BFS vs DP?"** BFS explores amounts in order of number of coins, so it can stop as soon as it reaches the target, which is faster when the answer is small. DP always fills the whole table but has simpler, cache friendly loops.
- **"How would you return the actual coins?"** Store the coin that produced each improved `dp[a]` and backtrack.

## Production story

A payments team I worked with needed to split a payout into the fewest transfers across a set of fixed-value prepaid voucher denominations a partner supported. The first implementation was greedy, which worked for years because the denominations were canonical (10, 20, 50, 100). When the partner added a 30 unit voucher, some amounts started failing or using more vouchers than needed, for example 60 became 50 + 10 instead of 30 + 30. We replaced it with this exact DP plus a parent array to reconstruct the vouchers, capped by the maximum payout, and added a property-based test comparing DP against brute force for small amounts. The lesson I bring to interviews: greedy correctness depends on the input set, and inputs change.

## How to talk through it in the interview

1. Restate, and immediately offer the `[1, 3, 4]`, 6 counterexample to rule out greedy.
2. Define the state in words: "dp of a is the fewest coins for amount a."
3. Give the recurrence and base case, then say the fill order (small to large).
4. Code bottom-up, explaining the `amount + 1` infinity.
5. Dry run a few cells, state complexity and the pseudo-polynomial nuance.
6. Mention Coin Change II and the loop-order difference to show depth.

## Pitfalls

- Defaulting to greedy.
- `Integer.MAX_VALUE + 1` overflow.
- Returning `dp[amount]` without converting the sentinel to -1.
- Recursive memoization without considering stack depth for large amounts.
- Confusing combinations and permutations when moving to the counting variant.
