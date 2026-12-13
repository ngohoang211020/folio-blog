---
title: "LeetCode 56 — Merge Intervals"
topic: coding
kind: coding
difficulty: medium
tags: [sorting, intervals]
order: 40
leetcodeUrl: https://leetcode.com/problems/merge-intervals/
complexity: O(n log n) time · O(n) space
spokenAnswer: >-
  I sort the intervals by start time. Then I go through them keeping the last merged interval. If the current interval
  starts before or at the end of the last one, they overlap, so I extend the end to the max of both ends. Otherwise I start
  a new merged interval. Sorting dominates, so it's O of n log n time, and the output takes O of n space. The edge cases
  are touching intervals, like one to three and three to five, which should merge, and an interval fully contained inside
  another, which the max handles.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given an array of intervals `[start, end]`, merge all overlapping intervals and return the non-overlapping result.

```java
class Solution {
    public int[][] merge(int[][] intervals) {
        Arrays.sort(intervals, Comparator.comparingInt(a -> a[0]));
        List<int[]> out = new ArrayList<>();
        for (int[] cur : intervals) {
            if (out.isEmpty() || out.get(out.size() - 1)[1] < cur[0]) {
                out.add(cur);
            } else {
                int[] last = out.get(out.size() - 1);
                last[1] = Math.max(last[1], cur[1]);
            }
        }
        return out.toArray(new int[0][]);
    }
}
```

**Complexity:** O(n log n) time, O(n) output.

**Real-world link:** merging booking time slots, maintenance windows. **Follow-ups:** insert interval (57), meeting rooms II (253 — min-heap of end times).
