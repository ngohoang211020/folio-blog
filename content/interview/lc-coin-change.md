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
  My first instinct might be greedy: always take the biggest coin. But that only works for canonical coin systems,
  like real currencies. Take coins one, three, and four, and an amount of six. Greedy picks four plus one plus one,
  which is three coins. But three plus three is only two. So I use dynamic programming. I define dp of a as the
  minimum number of coins needed to make amount a. The base case is dp of zero equals zero. For every amount from one
  up to the target, dp of a is one plus the minimum of dp of a minus c. I take that minimum over every coin c that is
  not larger than a. I fill the array with amount plus one as a safe infinity. No answer can need more than amount
  coins. It also avoids integer overflow from adding one to max value. At the end, if dp of amount is still above
  amount, it is unreachable, and I return minus one. Time is O of amount times the number of coins. Space is O of
  amount. In the interview, I would state the recurrence first. Maybe I would sketch the top down memoized version.
  Then I would show the bottom up table. I would also mention that you can see it as a shortest path, so BFS over
  amounts works too.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

This is an **unbounded knapsack / shortest path** problem. Greedy fails for non-canonical coin sets. So define `dp[a]` as the fewest coins that sum to `a`. Set `dp[0] = 0` and `dp[a] = 1 + min(dp[a - c])` over coins `c ≤ a`. Fill it bottom-up, with `amount + 1` as infinity. It runs in O(amount × k) time and O(amount) space, where k is the number of coin types.

## Problem restatement

You get a list of coin values, with an unlimited supply of each, and a target amount. Return the smallest number of coins whose values add up exactly to the target. If no combination works, return -1. A target of 0 needs 0 coins.

Examples: coins `[1, 2, 5]` and amount `11` give `3` (5 + 5 + 1). Coins `[2]` and amount `3` give `-1`.

## Why greedy fails

| Coins | Amount | Greedy (largest first) | Optimal |
|---|---|---|---|
| 1, 5, 10, 25 | 30 | 25 + 5 = 2 coins | 2 coins (greedy happens to work) |
| 1, 3, 4 | 6 | 4 + 1 + 1 = 3 coins | 3 + 3 = 2 coins |
| 2, 5 | 6 | 5, then stuck at 1 → fails | 2 + 2 + 2 = 3 coins |

Greedy is only correct for **canonical** coin systems, and the problem gives you any coin set. The best way to justify DP to the interviewer is to show a counterexample quickly.

## Brute force to optimal

1. **Plain recursion:** `f(a) = 1 + min(f(a - c))`. It computes the same sub-amounts again and again. In the worst case it is exponential (roughly k^(amount / minCoin)).
2. **Top-down memoization:** cache `f(a)`. Each amount is solved once, and each solve tries k coins. That gives O(amount × k). But the recursion depth can reach `amount` (for example coin 1, amount 10⁴). That is a real stack overflow risk in Java.
3. **Bottom-up tabulation:** the same complexity, but iterative, with no stack risk. This is the version to code.
4. **BFS over amounts:** the nodes are the amounts 0..target. An edge `a → a + c` costs one coin. The fewest coins is the shortest path in an unweighted graph. So BFS finds it, and it can stop early when it hits the target.

## Intuition

Look at the **last coin** used in an optimal solution for amount `a`. Call it `c`. The other coins must form an optimal solution for `a - c`. If they did not, you could swap in a better one. So the answer for `a` is one coin plus the best of the sub-answers. All the sub-answers are for smaller amounts. That gives you a natural fill order, from left to right.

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

You can swap the loops (coins outer, amounts inner) and get the same answer for the minimum-count problem. Why? The min does not care in which order you find the combinations. Coins-outer is a bit more cache friendly. It is also the order you need for the counting variant below.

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

- **Time:** O(amount × k). With LeetCode limits (amount up to 10⁴, up to 12 coins), that is about 120,000 operations.
- **Space:** O(amount) for the table. You cannot cut it to O(1) like you can with Fibonacci. `dp[a]` depends on `dp[a - c]` for any `c`, not just the previous cell.
- This is **pseudo-polynomial**. It is polynomial in the numeric value of `amount`, but exponential in its bit length. Say this if the interviewer asks "what if amount is 10¹²?". The general problem is NP-hard.

## Edge cases

- `amount == 0` returns 0, even if `coins` is strange.
- No coin fits (`coins = [5]`, `amount = 3`): return -1.
- Coins larger than the amount are simply skipped by the `c <= a` check.
- If you use `Integer.MAX_VALUE` as infinity and then do `+ 1`, it overflows to a negative number and breaks the min. That is why we use `amount + 1`.
- Duplicate coins do no harm. Remove them if you want a tiny speedup.

## Variants and follow-ups

| Problem | Twist | Key change |
|---|---|---|
| 518 Coin Change II | Count the number of combinations | `dp[a] += dp[a - c]`, with the **coins as the outer loop**, so each combination is counted once, whatever the order |
| 377 Combination Sum IV | Count ordered sequences | Amounts as the outer loop, so permutations are counted separately |
| Bounded coins | Each coin can be used at most n times | 0/1 knapsack with the amount going downwards, or binary splitting of the counts |
| Reconstruct the coins | Return which coins you used | Keep `parent[a] = c` when `dp[a]` improves, then walk back from `amount` |
| 279 Perfect Squares | The coins are 1, 4, 9, ... | Same DP, or BFS |

## Common follow-ups

- **"Why is the loop order irrelevant here but important for 518?"** A minimum does not care about order. For counting, amount-outer counts `1+2` and `2+1` as different paths to 3. That is the permutation count. Coin-outer only allows coins in a fixed order, so it gives combinations.
- **"BFS vs DP?"** BFS explores amounts in order of the number of coins. So it can stop as soon as it reaches the target, which is faster when the answer is small. DP always fills the whole table, but its loops are simpler and cache friendly.
- **"How would you return the actual coins?"** Store the coin that produced each improved `dp[a]`, then backtrack.

## Production story

A payments team I worked with had to split a payout into the fewest transfers. They used a set of fixed-value prepaid voucher values that a partner supported. The first version was greedy. It worked for years, because the values were canonical (10, 20, 50, 100). Then the partner added a 30 unit voucher. Some amounts started to fail or to use more vouchers than needed. For example, 60 became 50 + 10 instead of 30 + 30. We replaced it with this exact DP, plus a parent array to rebuild the vouchers, capped by the maximum payout. We also added a property-based test that compares the DP against brute force for small amounts. The lesson I bring to interviews: whether greedy is correct depends on the input set, and inputs change.

## How to talk through it in the interview

1. Restate the problem, and right away offer the `[1, 3, 4]`, 6 counterexample to rule out greedy.
2. Define the state in words: "dp of a is the fewest coins for amount a."
3. Give the recurrence and the base case. Then say the fill order (small to large).
4. Code the bottom-up version, and explain the `amount + 1` infinity.
5. Dry run a few cells. State the complexity and the pseudo-polynomial detail.
6. Mention Coin Change II and the loop-order difference to show depth.

## Pitfalls

- Going with greedy by default.
- The `Integer.MAX_VALUE + 1` overflow.
- Returning `dp[amount]` without turning the sentinel into -1.
- Recursive memoization without thinking about stack depth for large amounts.
- Mixing up combinations and permutations when you move to the counting variant.
