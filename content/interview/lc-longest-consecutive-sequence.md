---
title: "LeetCode 128 — Longest Consecutive Sequence"
topic: coding
kind: coding
difficulty: medium
tags: [hash-set, array, union-find, amortized-analysis]
order: 130
leetcodeUrl: https://leetcode.com/problems/longest-consecutive-sequence/
complexity: O(n) time · O(n) space
spokenAnswer: >-
  The obvious solution is to sort, then scan for runs while you skip duplicates. That is O of n log n. The problem asks
  for linear time, so I use a HashSet instead. I load every number into the set. Then I loop over the set. For each
  number, I first check whether number minus one is also there. If it is, this number sits in the middle of some run,
  so I skip it. If it is not, this number starts a run. Only then do I count upward, while number plus one, plus two,
  and so on are in the set. I track the best length. The start check is what makes it linear. The outer loop touches
  every number once. And each number is touched at most once more, as part of the single run that contains it. So the
  total is O of n expected time, with O of n space. Without that check, a long run gets counted again from every
  element, and it becomes quadratic. I loop over the set, not the original array, so duplicates are not processed
  again. I also mention that a HashSet of Integer boxes the values. So for very large inputs, sorting a primitive array
  can actually be faster in practice.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Put all values in a `HashSet`. Only start counting from numbers `x` where `x - 1` is **not** in the set. These are the starts of sequences. From each start, walk `x + 1, x + 2, ...` while they are present. Each value is visited O(1) times overall. So the algorithm is **O(n) expected time, O(n) space**. Sorting is the O(n log n) baseline. Union-find also works, but it is heavier.

## Problem restatement

You get an unsorted array of integers. It may have duplicates and negatives. Return the length of the longest set of values that form an unbroken run of consecutive integers. Their positions in the array do not matter. The goal is linear time.

Example: `[100, 4, 200, 1, 3, 2]` returns 4, from the values 1, 2, 3, 4. An empty array returns 0.

## Brute force to optimal

| Approach | Idea | Time | Space |
|---|---|---|---|
| Naive | For each x, check x+1, x+2 ... by scanning the array each time | O(n³) | O(1) |
| Naive + set | For each x, walk upward using the set | O(n²) worst case (a long run is counted again from every element) | O(n) |
| Sort + scan | Sort, then count runs, skipping equal neighbors | O(n log n) | O(1) to O(log n) |
| **Set + start check** | Only walk from the starts of sequences | **O(n)** expected | O(n) |
| Union-find | Union x with x±1 if present, track component sizes | ~O(n · α(n)) | O(n) |

## Intuition

Picture the values as dots on a number line. The consecutive runs are islands. Every island has exactly one leftmost dot: the one whose left neighbor is empty. If you only start walking from leftmost dots, you walk every island exactly once. So the total walking is bounded by the number of distinct values.

```mermaid
flowchart TD
    A["for x in set"] --> B{"set contains x - 1?"}
    B -- yes --> C["skip: x is inside a run"]
    B -- no --> D["x starts a run, len = 1"]
    D --> E{"set contains x + len?"}
    E -- yes --> F["len++"]
    F --> E
    E -- no --> G["best = max(best, len)"]
    C --> A
    G --> A
```

## Java solution (HashSet)

```java
import java.util.*;

class Solution {
    public int longestConsecutive(int[] nums) {
        // Pre-size to avoid rehashing: HashSet default load factor is 0.75
        Set<Integer> set = new HashSet<>((int) (nums.length / 0.75f) + 1);
        for (int x : nums) set.add(x);

        int best = 0;
        for (int x : set) {                    // iterate set, not array, to skip duplicates
            if (set.contains(x - 1)) continue; // not the start of a run
            int len = 1;
            while (set.contains(x + len)) len++;
            best = Math.max(best, len);
        }
        return best;
    }
}
```

On Java 19+, you can write `HashSet.newHashSet(nums.length)`. It computes the right capacity for you.

A note on integer overflow: with `x = Integer.MAX_VALUE`, `x + len` wraps around to `Integer.MIN_VALUE`. In theory, that could wrongly extend a run if `MIN_VALUE` is present. With LeetCode limits (values within ±10⁹), it cannot happen. But in production code, compute with `long` or stop at `MAX_VALUE`.

## Java solution (sort, the practical baseline)

```java
import java.util.Arrays;

class Solution {
    public int longestConsecutive(int[] nums) {
        if (nums.length == 0) return 0;
        int[] a = nums.clone();
        Arrays.sort(a);                        // primitive sort, no boxing
        int best = 1, cur = 1;
        for (int i = 1; i < a.length; i++) {
            if (a[i] == a[i - 1]) continue;    // duplicate, run unchanged
            if (a[i] == a[i - 1] + 1) cur++;
            else cur = 1;
            best = Math.max(best, cur);
        }
        return best;
    }
}
```

This is O(n log n) in theory. But in Java, it often beats the HashSet version on wall clock time. It does not allocate an `Integer` per element, and it avoids chasing pointers through hash buckets. If you say that out loud, you show that you understand constant factors, not just Big O.

## Java solution (union-find, for completeness)

```java
import java.util.*;

class Solution {
    public int longestConsecutive(int[] nums) {
        Map<Integer, Integer> parent = new HashMap<>(), size = new HashMap<>();
        for (int x : nums) { parent.putIfAbsent(x, x); size.putIfAbsent(x, 1); }
        int best = nums.length == 0 ? 0 : 1;
        for (int x : parent.keySet()) {
            if (parent.containsKey(x + 1)) best = Math.max(best, union(parent, size, x, x + 1));
        }
        return best;
    }

    private int find(Map<Integer, Integer> p, int x) {
        while (p.get(x) != x) { p.put(x, p.get(p.get(x))); x = p.get(x); } // path halving
        return x;
    }

    private int union(Map<Integer, Integer> p, Map<Integer, Integer> s, int a, int b) {
        int ra = find(p, a), rb = find(p, b);
        if (ra == rb) return s.get(ra);
        if (s.get(ra) < s.get(rb)) { int t = ra; ra = rb; rb = t; }      // union by size
        p.put(rb, ra);
        s.put(ra, s.get(ra) + s.get(rb));
        return s.get(ra);
    }
}
```

Union-find is at its best in the **online** version. There, numbers arrive one at a time, and you must report the current longest run after each insert.

## Dry run (HashSet)

Input `[100, 4, 200, 1, 3, 2]`, set = {100, 4, 200, 1, 3, 2}.

| x | x-1 in set? | Action | len | best |
|---|---|---|---|---|
| 100 | 99 no | walk: 101 no | 1 | 1 |
| 4 | 3 yes | skip | | 1 |
| 200 | 199 no | walk: 201 no | 1 | 1 |
| 1 | 0 no | walk: 2, 3, 4 yes, 5 no | 4 | 4 |
| 3 | 2 yes | skip | | 4 |
| 2 | 1 yes | skip | | 4 |

Total `contains` calls: about 2n. That is the amortized argument in concrete form.

## Complexity

- **Time:** O(n) expected. The outer loop does one `contains` per distinct value. The inner `while` only runs from starts, and all inner runs together cover each value once. Hash operations are O(1) expected. Since Java 8, a `HashMap` bucket with many collisions turns into a red-black tree. That limits the bad case to O(log n) per lookup.
- **Space:** O(n) for the set. Each boxed `Integer` plus its hash node costs tens of bytes. So 10⁵ elements take a few megabytes.

## Edge cases

- Empty array: return 0 (the set loop never runs, so `best` stays 0).
- All duplicates `[7, 7, 7]`: the answer is 1.
- Negatives and zero: `[-1, 0, 1]` gives 3. Nothing special here.
- Values near `Integer.MAX_VALUE`: see the overflow note above.

## Variants and follow-ups

- **Return the sequence itself:** remember the start of the best run. Then emit `start..start+best-1`.
- **Streaming inserts:** use union-find, or a `TreeMap` of intervals that merges neighbors on insert, as in LeetCode 352 (Data Stream as Disjoint Intervals).
- **Longest consecutive path in a binary tree (298):** the same idea of "extend if the value is parent plus one", done with DFS.
- **Distributed data:** sort-based approaches parallelize well (sort, then fix the runs that cross partition boundaries). Hash sets do not.

## Common follow-ups

- **"Why iterate over the set instead of the array?"** With heavy duplicates like `[1,1,1,...,2,3,...]`, looping over the array would check the same start many times. It is still bounded, but looping over the set is cleaner and avoids the extra work.
- **"Is HashSet really O(1)?"** It is expected O(1) with a decent hash. `Integer.hashCode` is the value itself, and `HashMap` spreads the high bits. So for integers it behaves well.
- **"When would you choose sorting in production?"** When the data is already sorted (for example from an index), when memory is tight, or when n is moderate and you care more about real latency than about asymptotics.

## Production story

We had a job that found gaps in event sequence numbers for each device. It decided whether a device needed to resync. The first version loaded sequence numbers into a `HashSet<Long>`. Then it did a "start of run" walk exactly like this to compute contiguous ranges. It worked, but with millions of rows it caused heavy allocation. The numbers came from PostgreSQL anyway, so we moved the logic into SQL with the classic gaps-and-islands trick. `seq - ROW_NUMBER() OVER (PARTITION BY device ORDER BY seq)` stays constant inside a consecutive run. So a `GROUP BY` on that expression gives you each island and its length. Same insight, one query, and the database used the existing index for ordering.

## How to talk through it in the interview

1. Clarify duplicates, negatives, and that the order in the array does not matter.
2. Give sort plus scan as the baseline.
3. Introduce the set and the "only start from run starts" rule. Then explain the amortized O(n).
4. Code it, dry run the example, and mention the boxing cost compared to sorting.
5. Mention union-find for the streaming follow-up.

## Pitfalls

- Missing the start check, and quietly writing an O(n²) solution.
- Not handling the empty input.
- Counting duplicates as part of the run in the sort-based version.
- Overflow with `x + 1` at `Integer.MAX_VALUE` in production code.
- Claiming worst-case O(n) for hashing. It is expected O(n).
