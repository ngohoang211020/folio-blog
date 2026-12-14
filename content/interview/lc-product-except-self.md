---
title: "LeetCode 238 — Product of Array Except Self"
topic: coding
kind: coding
difficulty: medium
tags: [prefix-sum, array, prefix-product, suffix-product]
order: 140
leetcodeUrl: https://leetcode.com/problems/product-of-array-except-self/
complexity: O(n) time · O(1) extra space
spokenAnswer: >-
  For each position, I need the product of every other element. I must do it in linear time and without division.
  Division is banned. It is also fragile. A single zero makes total divided by nums of i blow up, and two zeros make
  everything zero. The key idea is that the product of everything except i splits cleanly into two parts. One part is
  the product of everything to the left of i. The other is the product of everything to the right. Both are prefix
  computations. A simple version builds a left array and a right array and multiplies them. That is O of n time and O
  of n extra space. To get constant extra space, I reuse the output array. In the first pass, left to right, I write the
  running left product into answer of i, starting from one. In the second pass, right to left, I keep the running right
  product in one variable. I multiply it into answer of i, then fold nums of i into it. Zeros take care of themselves,
  with no special cases. On LeetCode the products are guaranteed to fit in an int. But in a real system I'd point out
  overflow and use long or Math multiply exact. It is the same prefix and suffix pattern you see in trapping rain water
  and in range queries.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`answer[i] = (product of nums[0..i-1]) × (product of nums[i+1..n-1])`. First, compute the left products in a forward pass, written straight into the output array. Then sweep backward with a single running right product. This is O(n) time and O(1) extra space (the output array doesn't count). There is no division, and zeros need no special handling.

## Problem in my own words

You get an integer array of length n (at least 2). Build a new array of the same length. Each slot holds the product of all the *other* elements. It must run in O(n), and you may not use division. The problem promises that every prefix and suffix product fits in a 32-bit int. Follow-up: can you do it with constant extra space, not counting the output?

## Brute force → optimal

| Approach | Time | Extra space | Problem |
|---|---|---|---|
| For each i, multiply all j != i | O(n²) | O(1) | Too slow for n = 10^5 |
| Total product, then divide | O(n) | O(1) | Not allowed; breaks on zeros |
| Left array × right array | O(n) | O(n) | Correct, but uses two extra arrays |
| **Output as left array + running suffix** | **O(n)** | **O(1)** | The expected answer |

### Why division is a trap even if allowed

- One zero at index z: the total is 0. So `total / nums[i]` gives 0 everywhere. But `answer[z]` should be the product of the rest. And dividing by `nums[z]` throws `ArithmeticException`.
- Two or more zeros: everything is 0. The division version gets this right only by luck.
- To handle it properly, you need a count of zeros plus a product of the non-zeros. You can do it, but it is more fiddly than prefix and suffix. Mention it, but don't code it.

## Intuition

Lay out the array and draw a hole at i. Everything left of the hole is a prefix. Everything right of it is a suffix. Prefix products build on each other: `left[i] = left[i-1] * nums[i-1]`. Suffixes work the same way, going the other direction.

```mermaid
flowchart LR
    subgraph Pass1["pass 1, left to right"]
        L0["ans 0 = 1"] --> L1["ans 1 = n0"] --> L2["ans 2 = n0 n1"] --> L3["ans 3 = n0 n1 n2"]
    end
    subgraph Pass2["pass 2, right to left, suffix var"]
        R3["ans 3 times 1"] --> R2["ans 2 times n3"] --> R1["ans 1 times n3 n2"] --> R0["ans 0 times n3 n2 n1"]
    end
    Pass1 --> Pass2
```

## Java solution: O(1) extra space

```java
class Solution {
    public int[] productExceptSelf(int[] nums) {
        int n = nums.length;
        int[] ans = new int[n];

        // Pass 1: ans[i] = product of everything strictly LEFT of i
        ans[0] = 1;                                // empty product
        for (int i = 1; i < n; i++) {
            ans[i] = ans[i - 1] * nums[i - 1];
        }

        // Pass 2: multiply in the product of everything strictly RIGHT of i
        int suffix = 1;                            // empty product
        for (int i = n - 1; i >= 0; i--) {
            ans[i] *= suffix;                      // use suffix BEFORE including nums[i]
            suffix *= nums[i];
        }
        return ans;
    }
}
```

The order inside pass 2 is the whole trick. First, multiply `ans[i]` by the suffix that *excludes* i. Then extend the suffix with `nums[i]`, ready for the next index to the left.

### Readable O(n) space version (good first step on a whiteboard)

```java
int[] left = new int[n], right = new int[n], ans = new int[n];
left[0] = 1;
for (int i = 1; i < n; i++) left[i] = left[i - 1] * nums[i - 1];
right[n - 1] = 1;
for (int i = n - 2; i >= 0; i--) right[i] = right[i + 1] * nums[i + 1];
for (int i = 0; i < n; i++) ans[i] = left[i] * right[i];
```

If you feel nervous, write this one first. Then say, "I can fold `right` into a variable and `left` into `ans`".

### Production version with overflow detection

```java
static long[] productExceptSelfChecked(int[] nums) {
    int n = nums.length;
    long[] ans = new long[n];
    ans[0] = 1L;
    for (int i = 1; i < n; i++) ans[i] = Math.multiplyExact(ans[i - 1], (long) nums[i - 1]);
    long suffix = 1L;
    for (int i = n - 1; i >= 0; i--) {
        ans[i] = Math.multiplyExact(ans[i], suffix);   // throws ArithmeticException on overflow
        suffix = Math.multiplyExact(suffix, (long) nums[i]);
    }
    return ans;
}
```

Silent `int` overflow wraps around with no error. That is the worst kind of bug in financial or metrics code. If you truly need results with no limit, `BigInteger` works, but it costs a lot more per operation.

## Dry run

`nums = [2, 3, 0, 4]`

Pass 1 (prefix into `ans`):

| i | ans[i] | meaning |
|---|---|---|
| 0 | 1 | empty |
| 1 | 2 | 2 |
| 2 | 6 | 2·3 |
| 3 | 0 | 2·3·0 |

Pass 2 (suffix variable):

| i | suffix before | ans[i] after | suffix after |
|---|---|---|---|
| 3 | 1 | 0·1 = **0** | 4 |
| 2 | 4 | 6·4 = **24** | 0 |
| 1 | 0 | 2·0 = **0** | 0 |
| 0 | 0 | 1·0 = **0** | 0 |

The result is `[0, 0, 24, 0]`. Let's check. Index 2 excludes the zero, so 2·3·4 = 24. Every other index includes the zero. We needed no special case for zeros.

## Complexity

- **Time:** O(n), two linear passes.
- **Space:** O(1) beyond the output array (one `int` variable). The O(n) version uses two helper arrays.

## Edge cases

- **n = 2:** `[a, b]` returns `[b, a]`. The general code handles it.
- **One zero:** only the zero's slot is non-zero.
- **Two or more zeros:** all zeros.
- **Negative numbers:** multiplication handles the sign on its own.
- **Overflow:** LeetCode promises it won't happen. In production, it is real.

## Variants and follow-ups

| Problem | Same idea |
|---|---|
| Trapping Rain Water (LC 42) | Prefix max and suffix max per index |
| Range Sum Query, immutable (LC 303) | Prefix sums, `sum(i, j) = P[j+1] - P[i]` |
| Subarray Sum Equals K (LC 560) | Prefix sums + hash map of counts |
| Maximum Product Subarray (LC 152) | Track running max and min, because negatives flip the sign |
| Candy (LC 135) | Left pass and right pass, take the max |
| Find Pivot Index (LC 724) | Prefix sum compared with total minus prefix |

## Common follow-ups

- **"Can you parallelize it?"** Yes. A prefix product is a *scan* over an associative operation. So `Arrays.parallelPrefix(arr, (a, b) -> a * b)` computes inclusive prefixes in parallel. Run it on a shifted copy for the left side and on a reversed copy for the right side. Then combine. This only pays off for very large arrays.
- **"What if the data is a stream, and you need the product of the last k elements except one?"** Prefix tricks need division to "remove" elements. Without division, use a two-stack queue that holds running aggregates, or a segment tree.
- **"Why doesn't the output array count as extra space?"** It is a convention, because you must return it anyway. Say this out loud so the interviewer knows you know.

## How to talk through it in the interview

1. Restate the problem. Explain why division is banned, and why it is also fragile with zeros.
2. Sketch "left part times right part" with a hole in the array.
3. Code the two-array version, or go straight to the O(1) version. Narrate the "use suffix before you extend it" order.
4. Dry-run an array that has a zero.
5. State the complexity. Mention overflow and `Math.multiplyExact`.

## Pitfalls

- Starting the prefix from `nums[0]` instead of the empty product 1. That shifts everything by one.
- Updating `suffix` before multiplying it into `ans[i]`. Then `nums[i]` ends up in its own answer.
- Special-casing zeros with division logic and getting the one-zero case wrong.
- Ignoring silent integer overflow outside the LeetCode guarantee.
