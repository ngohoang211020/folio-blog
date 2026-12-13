---
title: "LeetCode 33 — Search in Rotated Sorted Array"
topic: coding
kind: coding
difficulty: medium
tags: [binary-search, array, invariants, rotated-array]
order: 120
leetcodeUrl: https://leetcode.com/problems/search-in-rotated-sorted-array/
complexity: O(log n) time · O(1) space
spokenAnswer: >-
  The array started out sorted ascending with distinct values, then got rotated at some unknown point, so it looks like
  two sorted runs glued together, for example four five six seven zero one two. I need to find a target in O of log n,
  so it has to be binary search, and the question is what invariant still holds. The insight is that whenever I split
  the current range at mid, at least one of the two halves is fully sorted, because the rotation point can only be in
  one of them. I can tell which by comparing nums of lo with nums of mid. If nums of lo is less than or equal to nums of
  mid, the left half is sorted, and then a simple range check tells me whether the target is inside it. If it is, I go
  left, otherwise right. If the left half isn't sorted, then the right half must be, and I do the mirror check. Each
  iteration halves the range, so it's O of log n time and constant space. The details I'm careful with are the less than
  or equal when lo equals mid in a two element range, computing mid as lo plus half the distance, and keeping the bounds
  inclusive consistently. If duplicates were allowed, that's problem 81, and the worst case degrades to O of n because
  nums of lo, mid and hi can all be equal and I can't tell which side is sorted.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A rotated sorted array is two ascending runs. Split any range at `mid` and **at least one half is sorted**. Identify it with `nums[lo] <= nums[mid]`, check whether the target falls inside that sorted half's value range, and discard the other half. O(log n), O(1). With duplicates (LC 81) the worst case becomes O(n).

## Problem in my own words

You have an array of *distinct* integers that was sorted ascending and then rotated left by some unknown amount k (possibly 0). Given a target, return its index or -1. Required: O(log n).

Example: `[4, 5, 6, 7, 0, 1, 2]`, target `0` gives index 4; target `3` gives -1.

## Brute force → optimal

| Approach | Time | Space | Comment |
|---|---|---|---|
| Linear scan | O(n) | O(1) | Ignores the structure |
| Find pivot with binary search, then binary search the correct run | O(log n) | O(1) | Two passes, very clear, easy to get right |
| **Single modified binary search** | **O(log n)** | **O(1)** | One pass, the expected answer |

The two-pass approach is a perfectly respectable interview answer; mention it if the one-pass invariant isn't clicking.

## Intuition

Plot the values: a rising line, a cliff down, another rising line, with every value in the second run smaller than every value in the first. Any window `[lo, hi]` either contains the cliff or not. If you cut it at `mid`, the cliff is in at most one half, so the other half is a clean ascending segment, and in a clean ascending segment "is the target here?" is just `nums[start] <= target < nums[end]`.

```mermaid
flowchart TD
    A["lo = 0, hi = n - 1"] --> B{"lo <= hi ?"}
    B -- no --> R["return -1"]
    B -- yes --> C["mid = lo + (hi - lo) / 2"]
    C --> D{"nums mid == target ?"}
    D -- yes --> F["return mid"]
    D -- no --> E{"nums lo <= nums mid ?"}
    E -- "yes, left sorted" --> G{"nums lo <= target < nums mid ?"}
    G -- yes --> H["hi = mid - 1"]
    G -- no --> I["lo = mid + 1"]
    E -- "no, right sorted" --> J{"nums mid < target <= nums hi ?"}
    J -- yes --> I
    J -- no --> H
    H --> B
    I --> B
```

## Java solution: one pass

```java
class Solution {
    public int search(int[] nums, int target) {
        int lo = 0, hi = nums.length - 1;              // inclusive bounds
        while (lo <= hi) {
            int mid = lo + (hi - lo) / 2;              // or (lo + hi) >>> 1
            if (nums[mid] == target) return mid;

            if (nums[lo] <= nums[mid]) {
                // Left half [lo..mid] is sorted (<= handles lo == mid)
                if (nums[lo] <= target && target < nums[mid]) {
                    hi = mid - 1;                      // target inside sorted left half
                } else {
                    lo = mid + 1;
                }
            } else {
                // Right half [mid..hi] is sorted
                if (nums[mid] < target && target <= nums[hi]) {
                    lo = mid + 1;                      // target inside sorted right half
                } else {
                    hi = mid - 1;
                }
            }
        }
        return -1;
    }
}
```

**Why `<=` in `nums[lo] <= nums[mid]`?** When the range has two elements, `mid == lo`. The "left half" is the single element `nums[lo]`, trivially sorted. With a strict `<`, we would wrongly conclude the right half is sorted and could discard the target. Example: `[3, 1]`, target 1.

**Why `lo + (hi - lo) / 2`?** `(lo + hi) / 2` overflows when `lo + hi > Integer.MAX_VALUE`. This was a real bug in the JDK's own `Arrays.binarySearch` until it was fixed around 2006. `(lo + hi) >>> 1` is the other safe idiom.

## Alternative: find the pivot, then search

```java
class SolutionTwoPass {
    public int search(int[] nums, int target) {
        int n = nums.length;
        int pivot = minIndex(nums);                    // index of smallest element
        // Choose which sorted run can contain target
        if (target >= nums[pivot] && target <= nums[n - 1]) {
            return binarySearch(nums, pivot, n - 1, target);
        }
        return binarySearch(nums, 0, pivot - 1, target);
    }

    // LC 153: Find Minimum in Rotated Sorted Array
    private int minIndex(int[] a) {
        int lo = 0, hi = a.length - 1;
        while (lo < hi) {
            int mid = (lo + hi) >>> 1;
            if (a[mid] > a[hi]) lo = mid + 1;          // min is strictly right of mid
            else hi = mid;                             // min is at mid or left
        }
        return lo;
    }

    private int binarySearch(int[] a, int lo, int hi, int t) {
        while (lo <= hi) {
            int mid = (lo + hi) >>> 1;
            if (a[mid] == t) return mid;
            if (a[mid] < t) lo = mid + 1; else hi = mid - 1;
        }
        return -1;
    }
}
```

Comparing with `a[hi]` (not `a[lo]`) in `minIndex` is deliberate: it works uniformly whether or not the array is rotated.

## Dry run

`nums = [4, 5, 6, 7, 0, 1, 2]`, target `0`

| lo | hi | mid | nums[mid] | sorted half | target in it? | move |
|---|---|---|---|---|---|---|
| 0 | 6 | 3 | 7 | left [4..7] | 4 <= 0? no | lo = 4 |
| 4 | 6 | 5 | 1 | left [0..1] (nums[4]=0 <= 1) | 0 <= 0 < 1 yes | hi = 4 |
| 4 | 4 | 4 | 0 | match | | return **4** |

Target `3`: (0,6,mid 3, left sorted, 3 not in [4,7) so lo=4), (4,6,mid 5, left [0,1] sorted, 3 not in [0,1) so lo=6), (6,6,mid 6, value 2, left sorted trivially, 3 not in [2,2) so lo=7), loop ends, **-1**.

## Complexity

- **Time:** O(log n), the range halves every iteration.
- **Space:** O(1), iterative.

## Edge cases

- Single element, match or not.
- No rotation (k = 0): left half is always sorted, behaves like plain binary search.
- Rotation by n - 1: `[2, 3, 4, 5, 1]`, the cliff sits at the end.
- Two elements in both orders, e.g. `[3, 1]` and `[1, 3]`, exercising the `<=`.
- Target smaller than all or larger than all: returns -1.
- Empty array: `hi = -1`, loop never runs, returns -1.

## Variants and follow-ups

| Problem | Change |
|---|---|
| LC 81, duplicates allowed | If `nums[lo] == nums[mid] == nums[hi]`, shrink with `lo++, hi--`; worst case O(n), e.g. `[1,1,1,1,0,1,1]` |
| LC 153, find minimum | Compare `mid` with `hi` |
| LC 154, minimum with duplicates | On equality, `hi--`; worst case O(n) |
| Find rotation count | Equals the index of the minimum |
| LC 162, find peak element | Binary search on slope direction |
| LC 875, Koko eating bananas | Binary search on the *answer space* with a monotonic predicate |

## Common follow-ups

- **"Why can't duplicates be handled in O(log n)?"** With `[1,1,1,1,1,0,1]` and `[1,0,1,1,1,1,1]`, `nums[lo]`, `nums[mid]` and `nums[hi]` are identical, yet the cliff is on different sides. No constant number of probes distinguishes them, so an adversary forces linear work.
- **"How do you avoid off-by-one errors in binary search generally?"** Pick one convention (inclusive `[lo, hi]` with `while (lo <= hi)`, or half-open `[lo, hi)` with `while (lo < hi)`) and state the loop invariant out loud. Every update must strictly shrink the range.
- **"Does Java have a library function?"** `Arrays.binarySearch` and `Collections.binarySearch` assume fully sorted input; on a rotated array their result is undefined. You would search each run separately after finding the pivot.

## How to talk through it in the interview

1. Restate, confirm distinct values and the O(log n) requirement.
2. Draw the two-runs picture and state the invariant "one half is always sorted".
3. Code the one-pass version, explaining `<=` and the overflow-safe mid.
4. Dry-run a hit and a miss.
5. Discuss duplicates (LC 81) and why the worst case becomes linear.

## Pitfalls

- Strict `<` when testing if the left half is sorted, failing on two-element ranges.
- Using inclusive bounds on both ends of the range check (`target <= nums[mid]`), harmless only because `mid` was already tested, but a sign of unclear reasoning.
- Mixing inclusive and half-open conventions, leading to infinite loops.
- `(lo + hi) / 2` overflow on huge arrays.
- Calling `Arrays.binarySearch` on the whole rotated array.
