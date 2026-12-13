---
title: "LeetCode 56 — Merge Intervals"
topic: coding
kind: coding
difficulty: medium
tags: [sorting, intervals, sweep-line, greedy]
order: 40
leetcodeUrl: https://leetcode.com/problems/merge-intervals/
complexity: O(n log n) time · O(n) space
spokenAnswer: >-
  The key observation is that once the intervals are sorted by start, any interval that overlaps the current merged
  block must come right after it, so I only ever compare with the last interval in my output. I sort by start using
  Integer compare, not a subtraction comparator, to avoid overflow. Then I walk through the intervals keeping a result
  list. If the result is empty, or the current interval starts strictly after the end of the last merged interval, there
  is a gap, so I append it as a new block. Otherwise they overlap and I extend the last block's end to the max of the two
  ends. The max matters because an interval can be fully contained inside the previous one, like one to ten and then two
  to three, and I must not shrink the end. Whether touching intervals such as one to three and three to five merge is a
  definition question. LeetCode treats them as overlapping, so I use less than or equal, and I would confirm that with
  the interviewer. Sorting dominates, so it is O of n log n time and O of n for the output. If the input is already
  sorted, for example from a database index, the merge itself is a single linear pass.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**Sort by start, then sweep once.** Keep the last merged interval; if the next one starts at or before its end, extend `end = max(end, next.end)`, otherwise start a new block. O(n log n) for the sort, O(n) for the sweep, O(n) output. Confirm with the interviewer whether touching intervals (`[1,3]` and `[3,5]`) count as overlapping; LeetCode says yes.

## Problem restatement

You receive a list of closed intervals, each a pair `[start, end]` with `start ≤ end`, in no particular order. Combine every group of intervals that overlap into one interval spanning the group, and return the resulting non-overlapping intervals in any order (sorted output is the natural result).

Example: `[[1,3],[2,6],[8,10],[15,18]]` → `[[1,6],[8,10],[15,18]]`. `[[1,4],[4,5]]` → `[[1,5]]`.

## Brute force to optimal

| Approach | Idea | Time | Space |
|---|---|---|---|
| Pairwise merge until stable | Repeatedly scan all pairs, merge any overlapping pair, restart | O(n³) worst | O(n) |
| Graph components | Edge between every overlapping pair, then connected components | O(n²) | O(n²) |
| **Sort + sweep** | Sort by start, compare with last merged | **O(n log n)** | O(n) |
| Counting / bitmap | When coordinates are small integers, mark a difference array | O(n + range) | O(range) |

## Intuition

After sorting by start, intervals form a left-to-right sequence. Suppose the current merged block is `[s, e]`. The next interval `[a, b]` has `a ≥ s`. Either `a ≤ e`, so it touches the block and the block grows to `max(e, b)`, or `a > e`, and then **no later interval can touch the block either**, because every later start is ≥ a > e. So the block is final and we can emit it. That is why one comparison with the last element is enough.

```mermaid
flowchart TD
    A["sort intervals by start"] --> B["for each interval cur"]
    B --> C{"out empty OR last.end < cur.start?"}
    C -- "yes, gap" --> D["append cur as a new block"]
    C -- "no, overlap" --> E["last.end = max(last.end, cur.end)"]
    D --> B
    E --> B
    B --> F["return out"]
```

## Java solution

```java
import java.util.*;

class Solution {
    public int[][] merge(int[][] intervals) {
        if (intervals.length <= 1) return intervals;

        // Integer.compare avoids the overflow bug of (a, b) -> a[0] - b[0]
        Arrays.sort(intervals, (a, b) -> Integer.compare(a[0], b[0]));

        List<int[]> out = new ArrayList<>();
        int[] last = intervals[0].clone();          // clone: do not mutate caller's arrays
        out.add(last);

        for (int i = 1; i < intervals.length; i++) {
            int[] cur = intervals[i];
            if (cur[0] <= last[1]) {                // overlap or touch
                last[1] = Math.max(last[1], cur[1]);// max handles containment
            } else {                                // gap: start a new block
                last = cur.clone();
                out.add(last);
            }
        }
        return out.toArray(new int[0][]);
    }
}
```

## Modern Java version with records

In application code I would not pass `int[]` around. A record makes the intent clear and the comparator safe:

```java
import java.util.*;

record Interval(long start, long end) {
    Interval {
        if (start > end) throw new IllegalArgumentException("start > end");
    }
    boolean overlaps(Interval o) { return o.start <= end; } // assumes sorted order
    Interval span(Interval o) { return new Interval(start, Math.max(end, o.end)); }
}

final class Intervals {
    static List<Interval> merge(Collection<Interval> input) {
        List<Interval> sorted = input.stream()
                .sorted(Comparator.comparingLong(Interval::start))
                .toList();
        Deque<Interval> out = new ArrayDeque<>();
        for (Interval cur : sorted) {
            if (!out.isEmpty() && out.peekLast().overlaps(cur)) {
                out.addLast(out.pollLast().span(cur));
            } else {
                out.addLast(cur);
            }
        }
        return List.copyOf(out);
    }
}
```

## Dry run

Input `[[8,10],[1,3],[15,18],[2,6]]`. After sort: `[1,3],[2,6],[8,10],[15,18]`.

| cur | last before | Check | Action | out |
|---|---|---|---|---|
| [1,3] | | first | seed | [1,3] |
| [2,6] | [1,3] | 2 ≤ 3 overlap | end = max(3,6) = 6 | [1,6] |
| [8,10] | [1,6] | 8 > 6 gap | append | [1,6],[8,10] |
| [15,18] | [8,10] | 15 > 10 gap | append | [1,6],[8,10],[15,18] |

Containment check: `[[1,10],[2,3]]` → at `[2,3]`, 2 ≤ 10, end = max(10, 3) = 10. Without `max` you would shrink to `[1,3]`.

## Complexity

- **Time:** O(n log n). `Arrays.sort` on an object array (`int[][]`) uses TimSort, which is stable and runs in O(n) on already sorted input.
- **Space:** O(n) for the output, plus O(n) worst case for TimSort's merge buffer. The sweep itself uses O(1) extra.

## Edge cases

- Empty or single interval: return as is.
- Touching intervals: `<=` merges them; use `<` if the domain is half-open `[start, end)` and touching blocks should stay separate. For time slots, half-open is usually the right model: a meeting 10:00 to 11:00 and another 11:00 to 12:00 do not conflict.
- Fully contained intervals: the `max` handles them.
- Identical intervals and negative coordinates: no special handling.
- Comparator overflow: `a[0] - b[0]` breaks with values near `Integer.MIN_VALUE`/`MAX_VALUE`.

## Variants and follow-ups

| Problem | Approach |
|---|---|
| 57 Insert Interval | Input already sorted: copy those ending before the new one, merge overlaps, copy the rest. O(n), no sort |
| 252 Meeting Rooms | Sort by start, check any `cur.start < prev.end` |
| 253 Meeting Rooms II | Min-heap of end times, or sweep over sorted starts and ends; answer is max concurrent |
| 435 Non-overlapping Intervals | Sort by **end**, greedy keep earliest finishing |
| 986 Interval List Intersections | Two pointers over two sorted lists |
| 352 Data Stream as Disjoint Intervals | `TreeMap` keyed by start, merge with floor/ceiling on insert |

## Common follow-ups

- **"Intervals arrive as a stream and you must query the merged set?"** Use a `TreeMap<start, end>`. On insert, look at `floorEntry` and successive `ceilingEntry`s to absorb overlaps. Each insert is O(log n) amortized.
- **"Data is too big for memory?"** External sort by start, then the sweep is a single streaming pass that needs only the current block in memory.
- **"Can you do it in place?"** Yes, overwrite `intervals[write]` with the merged block and return `Arrays.copyOf(intervals, write + 1)`.

## Production story

A scheduling service stored technician availability as many small slots coming from different sources (shift plans, manual overrides, holidays as negative slots). The availability endpoint merged them per technician in Java after loading everything, and it worked, but the original comparator was `(a, b) -> (int) (a.start - b.start)` on epoch-millisecond longs, and the cast silently overflowed for slots far apart in time, so the sort order was occasionally wrong and overlapping slots were not merged. We switched to `Comparator.comparingLong`, modeled slots as half-open `[start, end)` records so 10:00 to 11:00 and 11:00 to 12:00 stayed bookable as separate slots when required, and pushed the sort into the SQL `ORDER BY start_at` so the Java side became a pure linear sweep. PostgreSQL also has native range types (`tstzrange`) with an overlap operator and, since version 14, multiranges with `range_agg` that perform exactly this merge in the database.

## How to talk through it in the interview

1. Clarify closed versus half-open intervals and whether touching ones merge.
2. Explain why sorting by start makes a single comparison with the last block sufficient.
3. Code it with a safe comparator and the `max`.
4. Dry run including a contained interval.
5. Discuss complexity, then the Insert Interval and Meeting Rooms II variants.

## Pitfalls

- Forgetting to sort, or sorting by end for this problem.
- `last.end = cur.end` instead of `max`, breaking on containment.
- Subtraction comparators overflowing.
- Mutating the caller's arrays unexpectedly.
- Ignoring the closed versus half-open semantics, which in booking systems is a real business bug.
