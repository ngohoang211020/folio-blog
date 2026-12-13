---
title: "LeetCode 239 — Sliding Window Maximum"
topic: coding
kind: coding
difficulty: hard
tags: [sliding-window, monotonic-deque, deque, heap, amortized-analysis]
order: 170
leetcodeUrl: https://leetcode.com/problems/sliding-window-maximum/
complexity: O(n) time · O(k) space
spokenAnswer: >-
  I have an array and a window of size k sliding one step at a time, and I need the maximum of every window. Brute force
  rescans each window, which is O of n times k, and with n around a hundred thousand and k large that's too slow. A
  max heap of value and index pairs gets me to O of n log n, as long as I lazily discard heap tops whose index has fallen
  out of the window. The optimal solution is a monotonic deque that stores indices whose values are strictly decreasing
  from front to back. When a new element arrives, I pop from the back every index whose value is less than or equal to
  it, because those elements are both older and not bigger, so they can never be a maximum again while the new one is
  around. Then I push the new index. I also pop from the front if that index has slid out of the window. After that the
  front of the deque is always the maximum of the current window, and once I've seen k elements I record it every step.
  Each index enters and leaves the deque at most once, so the total work is O of n amortized, and the deque never holds
  more than k entries. In Java I use an int array as a circular buffer or ArrayDeque of Integer. The same monotonic idea
  powers sliding window rate statistics and stock span style problems.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Keep a **deque of indices with strictly decreasing values**. On each new element: evict the front if it fell out of the window, pop from the back every value `<=` the newcomer (they can never be the max again), push the newcomer. The front is the current window's maximum. Every index is pushed and popped at most once: **O(n) amortized**, O(k) space. A heap gives O(n log n) and is a fine stepping stone.

## Problem in my own words

Given an integer array and a window length k (1 <= k <= n), slide the window from the left edge to the right edge one position at a time and report the largest value inside the window at each position. There are n - k + 1 windows. n can be up to 10^5.

Example: `[1, 3, -1, -3, 5, 3, 6, 7]`, k = 3 gives `[3, 3, 5, 5, 6, 7]`.

## Brute force → optimal

| Approach | Time | Space | Notes |
|---|---|---|---|
| Rescan each window | O(n·k) | O(1) | 10^5 × 10^5 = 10^10, too slow |
| `TreeMap<value, count>` multiset | O(n log k) | O(k) | Supports remove-by-value cleanly |
| Max-heap with lazy deletion | O(n log n) | O(n) | Stale entries removed only when they surface |
| Block decomposition (left/right max arrays) | O(n) | O(n) | Clever, no deque |
| **Monotonic deque** | **O(n)** | **O(k)** | The expected answer |

## Intuition

Imagine people entering a queue in order of arrival, each with a height. You only care who is the tallest among the last k arrivals. When a tall person arrives, everyone behind them in line who is shorter is *irrelevant forever*: they are older (will leave the window sooner) and shorter (can never beat the newcomer). So drop them. What survives is a line of decreasing heights, and the tallest is always at the front. The only other reason to remove someone is that they aged out of the window, and that only ever happens at the front, since the front is the oldest.

```mermaid
flowchart TD
    A["read nums i"] --> B{"front index <= i - k ?"}
    B -- yes --> C["pollFirst, expired"]
    C --> D
    B -- no --> D{"back value <= nums i ?"}
    D -- yes --> E["pollLast, dominated"]
    E --> D
    D -- no --> F["offerLast i"]
    F --> G{"i >= k - 1 ?"}
    G -- yes --> H["record nums at front"]
    G -- no --> A
    H --> A
```

## Java solution: monotonic deque

```java
import java.util.ArrayDeque;
import java.util.Deque;

class Solution {
    public int[] maxSlidingWindow(int[] nums, int k) {
        int n = nums.length;
        int[] result = new int[n - k + 1];
        Deque<Integer> dq = new ArrayDeque<>(k + 1); // indices; values strictly decreasing

        for (int i = 0; i < n; i++) {
            // 1. Expire: front index is outside window [i - k + 1, i]
            if (!dq.isEmpty() && dq.peekFirst() <= i - k) {
                dq.pollFirst();                      // at most one expires per step
            }
            // 2. Dominate: smaller-or-equal elements behind us are useless
            while (!dq.isEmpty() && nums[dq.peekLast()] <= nums[i]) {
                dq.pollLast();
            }
            // 3. Push the newcomer
            dq.offerLast(i);
            // 4. Record once the first full window is formed
            if (i >= k - 1) {
                result[i - k + 1] = nums[dq.peekFirst()];
            }
        }
        return result;
    }
}
```

Store **indices**, not values: you need the index to know when an element expires, and you can always read the value from `nums`. Storing values alone breaks with duplicates.

### Primitive int buffer (no boxing)

```java
int[] dq = new int[n];          // simple array-backed deque; head/tail only move forward
int head = 0, tail = 0;         // elements live in dq[head..tail)
for (int i = 0; i < n; i++) {
    if (head < tail && dq[head] <= i - k) head++;
    while (head < tail && nums[dq[tail - 1]] <= nums[i]) tail--;
    dq[tail++] = i;
    if (i >= k - 1) result[i - k + 1] = nums[dq[head]];
}
```

Because `tail` only exceeds `head` by at most k and both are bounded by n, an array of size n needs no wraparound. This avoids `Integer` allocation for indices above 127, which matters in a tight loop.

### Heap alternative (what to code if you blank on the deque)

```java
PriorityQueue<int[]> pq = new PriorityQueue<>((a, b) -> Integer.compare(b[0], a[0])); // max by value
for (int i = 0; i < n; i++) {
    pq.offer(new int[]{nums[i], i});
    while (pq.peek()[1] <= i - k) pq.poll();        // lazy delete expired tops
    if (i >= k - 1) result[i - k + 1] = pq.peek()[0];
}
```

Use `Integer.compare`, not `b[0] - a[0]`, which overflows for values near the int limits.

## Dry run

`nums = [1, 3, -1, -3, 5, 3, 6, 7]`, k = 3. Deque shown as `index(value)`, front on the left.

| i | nums[i] | expire? | pop back | deque after | output |
|---|---|---|---|---|---|
| 0 | 1 | | | 0(1) | |
| 1 | 3 | | 0(1) | 1(3) | |
| 2 | -1 | | | 1(3) 2(-1) | **3** |
| 3 | -3 | | | 1(3) 2(-1) 3(-3) | **3** |
| 4 | 5 | 1 expires | 3, 2 | 4(5) | **5** |
| 5 | 3 | | | 4(5) 5(3) | **5** |
| 6 | 6 | | 5, 4 | 6(6) | **6** |
| 7 | 7 | | 6 | 7(7) | **7** |

Output `[3, 3, 5, 5, 6, 7]`.

## Complexity

- **Time:** O(n). The `while` loop looks nested, but across the whole run each index is popped from the back at most once, so total pops are at most n. That is amortized analysis: the aggregate is linear even if one step pops many.
- **Space:** O(k) for the deque (it holds only in-window indices), plus O(n - k + 1) for the output.

## Edge cases

- k = 1: output equals input.
- k = n: a single window, the global max.
- Strictly increasing input: every push pops everything before it; deque size stays 1.
- Strictly decreasing input: nothing is popped from the back; the front expires each step; deque size stays k.
- Duplicates: popping with `<=` keeps the newest copy, which lives longest. Using `<` also works but keeps redundant entries.
- Negative values: no special handling.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| Sliding window minimum | Flip comparison: increasing deque |
| Shortest Subarray with Sum at Least K (LC 862) | Monotonic deque over prefix sums |
| Longest subarray with max - min <= limit (LC 1438) | Two deques (max and min) with a variable window |
| Constrained Subsequence Sum (LC 1425) | DP with a sliding window max over dp values |
| Jump Game VI (LC 1696) | Same DP + deque pattern |
| Sliding Window Median (LC 480) | Two heaps or two `TreeMap`s, no monotonic trick |
| Daily Temperatures (LC 739), Next Greater Element | Monotonic **stack** cousin |

## Common follow-ups

- **"What if the data is a stream?"** The deque algorithm is already online: it only needs the next element and outputs one max per step. Memory stays O(k).
- **"What about a time-based window, like max latency over the last 60 seconds?"** Store `(timestamp, value)` in the deque and expire by timestamp instead of index. That's how you build a rolling max for metrics without keeping every sample sorted.
- **"Can you support arbitrary range-max queries?"** Use a sparse table (O(1) query, O(n log n) build, static data) or a segment tree (O(log n) query and update).
- **"Why not a TreeMap?"** It works in O(n log k) and handles deletions cleanly, but the constant factors (red-black tree nodes, boxing) are heavy compared with an int array.

## How to talk through it in the interview

1. Restate with the example and count of windows.
2. Brute force O(n·k), then heap O(n log n) with lazy deletion.
3. Introduce the "dominated elements are useless" insight, leading to the decreasing deque.
4. Code it in the four steps (expire, dominate, push, record).
5. Dry-run the first five indices, then explain amortized O(n).

## Pitfalls

- Storing values instead of indices, so you can't expire correctly.
- Recording output before the first full window (`i >= k - 1`).
- Using `b[0] - a[0]` comparators in the heap version.
- Expiring with `<` instead of `<=` in `dq.peekFirst() <= i - k`, keeping one stale index.
- Claiming O(n·k) for the deque because of the nested `while`; explain the amortized bound.
