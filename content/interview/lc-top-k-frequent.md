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
  I'm given an int array and a k, and I return the k values that occur most often, in any order, and the answer is
  guaranteed to be unique. Step one is always the same, count frequencies with a HashMap, using merge with Integer sum.
  That's O of n. Then I need the k largest counts out of m distinct values, and I have three options. Sorting all
  entries by count is O of m log m and simple. Better, a min heap of size k ordered by count: I offer each entry and poll
  whenever the size exceeds k, so the smallest of the current top k gets evicted, and what remains is the answer, in O of
  m log k time and O of k heap space. That's what I usually code, because it also works when the counts arrive as a
  stream. The theoretically optimal option is bucket sort, because no count can exceed n, so I make an array of lists
  indexed by count and walk it from the top until I have k values, which is O of n. Quickselect is another O of n average
  option. Beyond the interview, top k over an unbounded stream like trending hashtags can't keep exact counts for every
  key, so I'd mention Count Min Sketch plus a small heap, or the Space Saving algorithm, computed per time window in
  something like Kafka Streams or Flink.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

1. Count with `HashMap<Integer, Integer>` (O(n)).
2. Select the k largest counts:
   - **Min-heap of size k**: O(m log k), the default answer, works for streams.
   - **Bucket sort by count**: O(n), since counts are bounded by n.
   - **Quickselect**: O(m) average, O(m²) worst.

At internet scale, exact counting is replaced by **Count-Min Sketch + heap** or **Space-Saving**, computed per time window.

## Problem in my own words

Given an integer array and an integer k, return the k distinct values that appear most frequently. Output order does not matter, and the problem guarantees the top k is unambiguous (no tie at the boundary). Follow-up: beat O(n log n).

Example: `[1, 1, 1, 2, 2, 3]`, k = 2 returns `[1, 2]`.

## Brute force → optimal

Let n = array length, m = number of distinct values (m <= n).

| Approach | Time | Extra space | When to use |
|---|---|---|---|
| Count, then sort all entries by count | O(n + m log m) | O(m) | Small inputs, quickest to write |
| **Count + min-heap of size k** | **O(n + m log k)** | O(m + k) | Default; k much smaller than m; streaming |
| Count + max-heap of all, poll k | O(n + m + k log m) | O(m) | Heapify is O(m) if built in bulk |
| **Count + bucket sort** | **O(n)** | O(n) | Strict linear bound |
| Count + quickselect | O(n) average | O(m) | Linear average, in-place-ish, trickier |

## Intuition

Counting is unavoidable: you can't know frequencies without reading every element once. The interesting part is "top k out of m without fully sorting".

- **Heap:** keep a small "leaderboard" of size k with the *weakest* member on top. A newcomer only enters if it beats the weakest, who gets evicted. Using a min-heap (not a max-heap) is the non-obvious part.
- **Buckets:** counts are integers in [1, n]. Integers in a bounded range can be sorted in linear time by indexing on them directly.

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

A micro-optimization: only `offer` when `heap.size() < k` or the entry's count beats `heap.peek()`; it saves a push/pop pair for losers.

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

Good for production code where m is small and clarity wins; say its complexity honestly.

## Dry run (heap)

`nums = [4, 4, 4, 6, 6, 7, 8, 8, 8, 8]`, k = 2. Counts: 4 to 3, 6 to 2, 7 to 1, 8 to 4.

| offer | heap (min on left) | size > k? | after poll |
|---|---|---|---|
| (4,3) | [(4,3)] | no | [(4,3)] |
| (6,2) | [(6,2), (4,3)] | no | same |
| (7,1) | [(7,1), (6,2), (4,3)] | yes | [(6,2), (4,3)] |
| (8,4) | [(6,2), (4,3), (8,4)] | yes | [(4,3), (8,4)] |

Drain into `res` from the back: `[8, 4]`. (HashMap iteration order may differ, but the final heap is the same.)

## Complexity

- **Counting:** O(n) expected time, O(m) space.
- **Heap:** O(m log k) time, O(k) heap space. With k = m it degrades to a full heap sort, O(m log m).
- **Buckets:** O(n + m) time, O(n) space for the bucket array.
- **Quickselect:** O(m) average, O(m²) worst without randomized pivots.

## Edge cases

- k equals the number of distinct values: return all of them.
- All elements identical, k = 1.
- Negative numbers: fine as map keys; bucket sort indexes by *count*, not value.
- Ties at the k-th position: excluded by LeetCode, but in real life you must define a tie-breaker (for example lexicographic value, as in LC 692 Top K Frequent Words) and bake it into the comparator.

## Variants and follow-ups

| Problem | Change |
|---|---|
| Top K Frequent Words (LC 692) | Tie-break by lexicographic order; comparator must reverse for the min-heap |
| Kth Largest Element (LC 215) | Same heap / quickselect on values |
| K Closest Points (LC 973) | Max-heap of size k by distance |
| Sort Characters by Frequency (LC 451) | Buckets over counts |
| Find K Pairs with Smallest Sums (LC 373) | Heap over a frontier |

## Common follow-ups

- **"The data is a stream of billions of events, show the top 10 hashtags per minute."** Exact counts for every key don't fit in memory. Use a **Count-Min Sketch** (a few rows of counters, hashed; overestimates but never underestimates) to estimate counts, plus a min-heap of the current top k candidates. Or **Space-Saving / Misra-Gries**, which keep only about k/ε counters and give bounded error. Partition by key in Kafka, aggregate per tumbling window in Kafka Streams or Flink, then merge partial top-k lists from each partition.
- **"Can you merge partial top-k results from shards?"** Only approximately: a value can be 11th on every shard yet 1st globally. Fix by having each shard send more than k candidates, or send counts for a candidate set in a second round.
- **"Why a min-heap for top-k largest?"** Because you need fast access to the element you would evict, which is the smallest among the leaders.
- **"How does Redis do it?"** A sorted set with `ZINCRBY` and `ZREVRANGE 0 k-1` gives exact top-k for moderate cardinality; RedisBloom also ships Count-Min Sketch and a TopK structure.

## How to talk through it in the interview

1. Clarify ordering of output, ties, and size of k relative to n.
2. Counting step, then say "now it's a selection problem".
3. Explain min-heap of size k and code it.
4. Mention bucket sort as the O(n) answer to the follow-up, and code it if asked.
5. Close with the streaming / system-design angle in two sentences.

## Pitfalls

- Using a max-heap with all m entries and calling it O(n log k).
- Comparator written as `a.getValue() - b.getValue()`, which is fine for counts but a bad habit (overflow for arbitrary ints).
- Bucket array sized `n` instead of `n + 1`, so an element appearing n times overflows the index.
- Forgetting that `HashMap` iteration order is unspecified when tests expect a particular output order.
