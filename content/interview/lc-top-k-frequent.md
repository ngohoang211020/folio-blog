---
title: "LeetCode 347 — Top K Frequent Elements"
topic: coding
kind: coding
difficulty: medium
tags: [heap, hash-map, bucket-sort, quickselect, streaming, count-min-sketch]
order: 50
leetcodeUrl: https://leetcode.com/problems/top-k-frequent-elements/
complexity: O(n log k) with heap · O(n) with buckets
spokenAnswer: >-
  I get an int array and a k. I return the k values that occur most often, in any order. The answer is guaranteed to be
  unique. Step one is always the same. I count frequencies with a HashMap, using merge with Integer sum. That is O of n.
  Then I need the k largest counts out of m distinct values, and I have three options. Sorting all entries by count is O
  of m log m, and it is simple. A better option is a min heap of size k, ordered by count. I offer each entry and poll
  whenever the size goes over k. So the smallest of the current top k gets evicted, and what remains is the answer. That
  is O of m log k time and O of k heap space. This is what I usually code, because it also works when the counts arrive
  as a stream. The best option in theory is bucket sort. No count can go above n. So I make an array of lists indexed by
  count, and I walk it from the top until I have k values. That is O of n. Quickselect is another option, O of n on
  average. Beyond the interview, top k over an endless stream, like trending hashtags, can't keep exact counts for every
  key. So I'd mention Count Min Sketch plus a small heap, or the Space Saving algorithm. I'd compute it per time window
  in something like Kafka Streams or Flink.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

1. Count with `HashMap<Integer, Integer>` (O(n)).
2. Pick the k largest counts:
   - **Min-heap of size k**: O(m log k). This is the default answer, and it works for streams.
   - **Bucket sort by count**: O(n), because counts can't be more than n.
   - **Quickselect**: O(m) on average, O(m²) in the worst case.

At internet scale, exact counting gives way to **Count-Min Sketch + heap** or **Space-Saving**, computed per time window.

## Problem in my own words

You get an integer array and an integer k. Return the k distinct values that appear most often. The output order does not matter. The problem promises that the top k is clear, with no tie at the boundary. Follow-up: can you beat O(n log n)?

Example: `[1, 1, 1, 2, 2, 3]` with k = 2 returns `[1, 2]`.

## Brute force → optimal

Let n be the array length, and m the number of distinct values (m <= n).

| Approach | Time | Extra space | When to use |
|---|---|---|---|
| Count, then sort all entries by count | O(n + m log m) | O(m) | Small inputs, quickest to write |
| **Count + min-heap of size k** | **O(n + m log k)** | O(m + k) | Default; k much smaller than m; streaming |
| Count + max-heap of all, poll k | O(n + m + k log m) | O(m) | Heapify is O(m) if built in bulk |
| **Count + bucket sort** | **O(n)** | O(n) | Strict linear bound |
| Count + quickselect | O(n) average | O(m) | Linear on average, mostly in place, trickier |

## Intuition

You can't skip counting. You can't know frequencies without reading every element once. The interesting part is "top k out of m, without a full sort".

- **Heap:** keep a small "leaderboard" of size k, with the *weakest* member on top. A newcomer only gets in if it beats the weakest, who then gets kicked out. The surprising part is that you use a min-heap, not a max-heap.
- **Buckets:** counts are integers in [1, n]. You can sort integers in a bounded range in linear time, by using them directly as indexes.

```mermaid
flowchart LR
    A["nums"] --> B["HashMap value to count, O(n)"]
    B --> C{"pick selector"}
    C --> D["min-heap size k, O(m log k)"]
    C --> E["buckets indexed by count, O(n)"]
    C --> F["quickselect, O(m) avg"]
    D --> G["k values"]
    E --> G
    F --> G
```

## Java solution: min-heap of size k

```java
import java.util.*;

class Solution {
    public int[] topKFrequent(int[] nums, int k) {
        // 1. Frequency count
        Map<Integer, Integer> freq = new HashMap<>();
        for (int x : nums) freq.merge(x, 1, Integer::sum);

        // 2. Min-heap by count: the root is the weakest of the current top k
        PriorityQueue<Map.Entry<Integer, Integer>> heap =
                new PriorityQueue<>(k + 1, Map.Entry.comparingByValue());
        for (Map.Entry<Integer, Integer> e : freq.entrySet()) {
            heap.offer(e);
            if (heap.size() > k) heap.poll();      // evict the weakest
        }

        // 3. Drain (comes out least frequent first; fill from the back for descending order)
        int[] res = new int[k];
        for (int i = k - 1; i >= 0; i--) res[i] = heap.poll().getKey();
        return res;
    }
}
```

A small speed-up: only call `offer` when `heap.size() < k`, or when the entry's count beats `heap.peek()`. That saves a push and a pop for every loser.

## Java solution: bucket sort, O(n)

```java
import java.util.*;

class SolutionBuckets {
    public int[] topKFrequent(int[] nums, int k) {
        Map<Integer, Integer> freq = new HashMap<>();
        for (int x : nums) freq.merge(x, 1, Integer::sum);

        // buckets[c] = values that occur exactly c times; c is in [1, n]
        @SuppressWarnings("unchecked")
        List<Integer>[] buckets = new List[nums.length + 1];
        freq.forEach((value, count) -> {
            if (buckets[count] == null) buckets[count] = new ArrayList<>();
            buckets[count].add(value);
        });

        int[] res = new int[k];
        int idx = 0;
        for (int c = buckets.length - 1; c > 0 && idx < k; c--) {
            if (buckets[c] == null) continue;
            for (int value : buckets[c]) {
                res[idx++] = value;
                if (idx == k) break;
            }
        }
        return res;
    }
}
```

### Streams one-liner (readable, O(m log m))

```java
return freq.entrySet().stream()
        .sorted(Map.Entry.<Integer, Integer>comparingByValue().reversed())
        .limit(k)
        .mapToInt(Map.Entry::getKey)
        .toArray();
```

This is good for production code when m is small and clarity matters most. Just be honest about its complexity.

## Dry run (heap)

`nums = [4, 4, 4, 6, 6, 7, 8, 8, 8, 8]`, k = 2. Counts: 4 to 3, 6 to 2, 7 to 1, 8 to 4.

| offer | heap (min on left) | size > k? | after poll |
|---|---|---|---|
| (4,3) | [(4,3)] | no | [(4,3)] |
| (6,2) | [(6,2), (4,3)] | no | same |
| (7,1) | [(7,1), (6,2), (4,3)] | yes | [(6,2), (4,3)] |
| (8,4) | [(6,2), (4,3), (8,4)] | yes | [(4,3), (8,4)] |

Drain into `res` from the back: `[8, 4]`. (HashMap iteration order may be different, but the final heap is the same.)

## Complexity

- **Counting:** O(n) expected time, O(m) space.
- **Heap:** O(m log k) time, O(k) heap space. When k = m, it turns into a full heap sort, O(m log m).
- **Buckets:** O(n + m) time, O(n) space for the bucket array.
- **Quickselect:** O(m) on average. O(m²) in the worst case without random pivots.

## Edge cases

- k equals the number of distinct values: return all of them.
- All elements are the same, and k = 1.
- Negative numbers: fine as map keys. Bucket sort indexes by *count*, not by value.
- Ties at the k-th position: LeetCode rules them out. In real life, you must define a tie-breaker (for example, lexicographic value, as in LC 692 Top K Frequent Words) and build it into the comparator.

## Variants and follow-ups

| Problem | Change |
|---|---|
| Top K Frequent Words (LC 692) | Tie-break by lexicographic order; comparator must reverse for the min-heap |
| Kth Largest Element (LC 215) | Same heap / quickselect on values |
| K Closest Points (LC 973) | Max-heap of size k by distance |
| Sort Characters by Frequency (LC 451) | Buckets over counts |
| Find K Pairs with Smallest Sums (LC 373) | Heap over a frontier |

## Common follow-ups

- **"The data is a stream of billions of events. Show the top 10 hashtags per minute."** Exact counts for every key don't fit in memory. Use a **Count-Min Sketch** to estimate counts. It is a few rows of hashed counters. It can overestimate, but it never underestimates. Pair it with a min-heap of the current top k candidates. Or use **Space-Saving / Misra-Gries**. These keep only about k/ε counters and give a bounded error. Partition by key in Kafka. Aggregate per tumbling window in Kafka Streams or Flink. Then merge the partial top-k lists from each partition.
- **"Can you merge partial top-k results from shards?"** Only roughly. A value can be 11th on every shard and still be 1st globally. To fix this, have each shard send more than k candidates. Or, in a second round, ask for counts for a candidate set.
- **"Why a min-heap for the top-k largest?"** Because you need fast access to the element you would evict. That is the smallest among the leaders.
- **"How does Redis do it?"** A sorted set with `ZINCRBY` and `ZREVRANGE 0 k-1` gives an exact top-k when the number of keys is moderate. RedisBloom also ships a Count-Min Sketch and a TopK structure.

## How to talk through it in the interview

1. Ask about output order, ties, and how big k is compared with n.
2. Do the counting step. Then say, "now it's a selection problem".
3. Explain the min-heap of size k, and code it.
4. Mention bucket sort as the O(n) answer to the follow-up. Code it if asked.
5. Close with the streaming and system design angle in two sentences.

## Pitfalls

- Using a max-heap with all m entries and calling it O(n log k).
- Writing the comparator as `a.getValue() - b.getValue()`. It is fine for counts, but it is a bad habit (it overflows for arbitrary ints).
- Sizing the bucket array `n` instead of `n + 1`. Then an element that appears n times goes past the end.
- Forgetting that `HashMap` iteration order is unspecified, when tests expect a specific output order.
