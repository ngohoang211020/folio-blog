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
  I have an array and a window of size k that slides one step at a time. I need the maximum of every window. Brute
  force scans each window again, which is O of n times k. With n around a hundred thousand and a large k, that is too
  slow. A max heap of value and index pairs gets me to O of n log n. I just lazily throw away heap tops whose index has
  left the window. The best solution is a monotonic deque. It stores indices whose values strictly decrease from front
  to back. When a new element arrives, I pop from the back every index whose value is less than or equal to it. Those
  elements are older and not bigger, so they can never be a maximum again while the new one is around. Then I push the
  new index. I also pop from the front if that index has slid out of the window. After that, the front of the deque is
  always the maximum of the current window. Once I've seen k elements, I record it on every step. Each index enters and
  leaves the deque at most once. So the total work is O of n amortized, and the deque never holds more than k entries.
  In Java I use an int array as a buffer, or an ArrayDeque of Integer. The same monotonic idea powers sliding window
  rate statistics and stock span style problems.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Keep a **deque of indices whose values strictly decrease**. For each new element, do three things. Evict the front if it fell out of the window. Pop from the back every value `<=` the newcomer, because those can never be the max again. Push the newcomer. The front is now the current window's maximum. Every index is pushed and popped at most once. That gives **O(n) amortized** time and O(k) space. A heap gives O(n log n), and it is a fine stepping stone.

## Problem in my own words

You get an integer array and a window length k (1 <= k <= n). Slide the window from the left edge to the right edge, one position at a time. At each position, report the largest value inside the window. There are n - k + 1 windows. n can be up to 10^5.

Example: `[1, 3, -1, -3, 5, 3, 6, 7]` with k = 3 gives `[3, 3, 5, 5, 6, 7]`.

## Brute force → optimal

| Approach | Time | Space | Notes |
|---|---|---|---|
| Rescan each window | O(n·k) | O(1) | 10^5 × 10^5 = 10^10, too slow |
| `TreeMap<value, count>` multiset | O(n log k) | O(k) | Supports remove-by-value cleanly |
| Max-heap with lazy deletion | O(n log n) | O(n) | Stale entries are removed only when they reach the top |
| Block decomposition (left/right max arrays) | O(n) | O(n) | Clever, no deque |
| **Monotonic deque** | **O(n)** | **O(k)** | The expected answer |

## Intuition

Imagine people joining a line in order of arrival. Each person has a height. You only care who is the tallest among the last k people. Now a tall person arrives. Everyone behind them in line who is shorter is *useless forever*. They are older, so they will leave the window sooner. And they are shorter, so they can never beat the newcomer. So drop them. What's left is a line of decreasing heights, and the tallest is always at the front. The only other reason to remove someone is that they aged out of the window. That only ever happens at the front, because the front is the oldest.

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

Store **indices**, not values. You need the index to know when an element expires. You can always read the value from `nums`. If you store only values, it breaks with duplicates.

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

`tail` is at most k ahead of `head`, and both stay within n. So an array of size n needs no wraparound. This also avoids allocating an `Integer` for indices above 127. In a tight loop, that matters.

### Heap alternative (what to code if you blank on the deque)

```java
PriorityQueue<int[]> pq = new PriorityQueue<>((a, b) -> Integer.compare(b[0], a[0])); // max by value
for (int i = 0; i < n; i++) {
    pq.offer(new int[]{nums[i], i});
    while (pq.peek()[1] <= i - k) pq.poll();        // lazy delete expired tops
    if (i >= k - 1) result[i - k + 1] = pq.peek()[0];
}
```

Use `Integer.compare`, not `b[0] - a[0]`. The subtraction overflows for values near the int limits.

## Dry run

`nums = [1, 3, -1, -3, 5, 3, 6, 7]`, k = 3. The deque is shown as `index(value)`, with the front on the left.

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

The output is `[3, 3, 5, 5, 6, 7]`.

## Complexity

- **Time:** O(n). The `while` loop looks nested. But over the whole run, each index is popped from the back at most once. So the total number of pops is at most n. This is amortized analysis: the total is linear, even if one single step pops many items.
- **Space:** O(k) for the deque, since it holds only in-window indices. Plus O(n - k + 1) for the output.

## Edge cases

- k = 1: the output equals the input.
- k = n: there is a single window, so the answer is the global max.
- Strictly increasing input: every push pops everything before it. The deque size stays at 1.
- Strictly decreasing input: nothing is popped from the back. The front expires on each step. The deque size stays at k.
- Duplicates: popping with `<=` keeps the newest copy, which lives the longest. Using `<` also works, but it keeps extra entries.
- Negative values: no special handling needed.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| Sliding window minimum | Flip the comparison: increasing deque |
| Shortest Subarray with Sum at Least K (LC 862) | Monotonic deque over prefix sums |
| Longest subarray with max - min <= limit (LC 1438) | Two deques (max and min) with a variable window |
| Constrained Subsequence Sum (LC 1425) | DP with a sliding window max over dp values |
| Jump Game VI (LC 1696) | Same DP + deque pattern |
| Sliding Window Median (LC 480) | Two heaps or two `TreeMap`s, no monotonic trick |
| Daily Temperatures (LC 739), Next Greater Element | The monotonic **stack** cousin |

## Common follow-ups

- **"What if the data is a stream?"** The deque algorithm already works online. It only needs the next element, and it outputs one max per step. Memory stays at O(k).
- **"What about a time-based window, like max latency over the last 60 seconds?"** Store `(timestamp, value)` in the deque. Expire by timestamp instead of by index. That is how you build a rolling max for metrics without keeping every sample sorted.
- **"Can you support any range-max query?"** Use a sparse table (O(1) query, O(n log n) build, static data). Or use a segment tree (O(log n) query and update).
- **"Why not a TreeMap?"** It works in O(n log k) and handles deletions cleanly. But the constant factors are heavy (red-black tree nodes, boxing) compared with an int array.

## How to talk through it in the interview

1. Restate the problem with the example and the number of windows.
2. Give brute force at O(n·k), then the heap at O(n log n) with lazy deletion.
3. Introduce the idea that "dominated elements are useless". That leads you to the decreasing deque.
4. Code it in four steps: expire, dominate, push, record.
5. Dry-run the first five indices. Then explain the amortized O(n).

## Pitfalls

- Storing values instead of indices, so you can't expire correctly.
- Recording output before the first full window (`i >= k - 1`).
- Using `b[0] - a[0]` comparators in the heap version.
- Expiring with `<` instead of `<=` in `dq.peekFirst() <= i - k`. That keeps one stale index.
- Claiming O(n·k) for the deque because of the nested `while`. Explain the amortized bound instead.
