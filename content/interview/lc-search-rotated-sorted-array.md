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
  The array started out sorted ascending, with distinct values. Then it got rotated at some unknown point. So it looks
  like two sorted runs glued together, for example four five six seven zero one two. I need to find a target in O of
  log n. So it has to be binary search, and the question is which invariant still holds. Here is the key idea. Whenever
  I split the current range at mid, at least one of the two halves is fully sorted. That is because the rotation point
  can only be in one of them. I can tell which half by comparing nums of lo with nums of mid. If nums of lo is less than
  or equal to nums of mid, the left half is sorted. Then a simple range check tells me if the target is inside it. If it
  is, I go left. Otherwise I go right. If the left half is not sorted, the right half must be, and I do the mirror
  check. Each step halves the range. So it is O of log n time and constant space. I'm careful with a few details. I use
  less than or equal for the case where lo equals mid in a two element range. I compute mid as lo plus half the
  distance. And I keep the bounds inclusive everywhere. If duplicates were allowed, that is problem 81. Then the worst
  case drops to O of n, because nums of lo, mid and hi can all be equal, and I can't tell which side is sorted.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A rotated sorted array is two ascending runs. Split any range at `mid`, and **at least one half is sorted**. Find out which with `nums[lo] <= nums[mid]`. Check if the target falls inside that sorted half's value range. Then throw away the other half. This is O(log n) time and O(1) space. With duplicates (LC 81), the worst case becomes O(n).

## Problem in my own words

You have an array of *distinct* integers. It was sorted ascending and then rotated left by some unknown amount k (maybe 0). Given a target, return its index, or -1 if it is not there. It must run in O(log n).

Example: `[4, 5, 6, 7, 0, 1, 2]` with target `0` gives index 4. Target `3` gives -1.

## Brute force → optimal

| Approach | Time | Space | Comment |
|---|---|---|---|
| Linear scan | O(n) | O(1) | Ignores the structure |
| Find the pivot with binary search, then binary search the right run | O(log n) | O(1) | Two passes, very clear, easy to get right |
| **Single modified binary search** | **O(log n)** | **O(1)** | One pass, the expected answer |

The two-pass approach is a perfectly good interview answer. Mention it if the one-pass invariant is not clicking for you.

## Intuition

Plot the values. You get a rising line, then a cliff down, then another rising line. Every value in the second run is smaller than every value in the first. Any window `[lo, hi]` either contains the cliff or it doesn't. If you cut it at `mid`, the cliff sits in at most one half. So the other half is a clean ascending segment. And in a clean ascending segment, "is the target here?" is just `nums[start] <= target < nums[end]`.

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

**Why `<=` in `nums[lo] <= nums[mid]`?** When the range has two elements, `mid == lo`. The "left half" is just the single element `nums[lo]`, which is sorted by definition. With a strict `<`, we would wrongly decide that the right half is sorted. Then we could throw away the target. Example: `[3, 1]`, target 1.

**Why `lo + (hi - lo) / 2`?** `(lo + hi) / 2` overflows when `lo + hi > Integer.MAX_VALUE`. This was a real bug in the JDK's own `Arrays.binarySearch` until it was fixed around 2006. `(lo + hi) >>> 1` is the other safe way to write it.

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

In `minIndex`, we compare with `a[hi]` (not `a[lo]`) on purpose. That way it works the same whether the array is rotated or not.

## Dry run

`nums = [4, 5, 6, 7, 0, 1, 2]`, target `0`

| lo | hi | mid | nums[mid] | sorted half | target in it? | move |
|---|---|---|---|---|---|---|
| 0 | 6 | 3 | 7 | left [4..7] | 4 <= 0? no | lo = 4 |
| 4 | 6 | 5 | 1 | left [0..1] (nums[4]=0 <= 1) | 0 <= 0 < 1 yes | hi = 4 |
| 4 | 4 | 4 | 0 | match | | return **4** |

Now target `3`. Step 1: (0,6), mid 3, left is sorted, 3 is not in [4,7), so lo=4. Step 2: (4,6), mid 5, left [0,1] is sorted, 3 is not in [0,1), so lo=6. Step 3: (6,6), mid 6, value 2, left is trivially sorted, 3 is not in [2,2), so lo=7. The loop ends and we return **-1**.

## Complexity

- **Time:** O(log n), because the range halves on every iteration.
- **Space:** O(1), since it is iterative.

## Edge cases

- A single element, whether it matches or not.
- No rotation (k = 0): the left half is always sorted, so it acts like plain binary search.
- Rotation by n - 1: `[2, 3, 4, 5, 1]`, where the cliff sits at the end.
- Two elements in both orders, such as `[3, 1]` and `[1, 3]`. These test the `<=`.
- A target smaller than all values, or larger than all: returns -1.
- Empty array: `hi = -1`, so the loop never runs and we return -1.

## Variants and follow-ups

| Problem | Change |
|---|---|
| LC 81, duplicates allowed | If `nums[lo] == nums[mid] == nums[hi]`, shrink with `lo++, hi--`; worst case O(n), e.g. `[1,1,1,1,0,1,1]` |
| LC 153, find minimum | Compare `mid` with `hi` |
| LC 154, minimum with duplicates | On equality, `hi--`; worst case O(n) |
| Find rotation count | Equals the index of the minimum |
| LC 162, find peak element | Binary search on the direction of the slope |
| LC 875, Koko eating bananas | Binary search on the *answer space* with a monotonic predicate |

## Common follow-ups

- **"Why can't you handle duplicates in O(log n)?"** Look at `[1,1,1,1,1,0,1]` and `[1,0,1,1,1,1,1]`. In both, `nums[lo]`, `nums[mid]` and `nums[hi]` are the same. Yet the cliff is on different sides. No fixed number of probes can tell them apart. So an adversary can force linear work.
- **"How do you avoid off-by-one errors in binary search in general?"** Pick one convention and stick to it. Use inclusive `[lo, hi]` with `while (lo <= hi)`, or half-open `[lo, hi)` with `while (lo < hi)`. State the loop invariant out loud. Every update must make the range strictly smaller.
- **"Does Java have a library function for this?"** `Arrays.binarySearch` and `Collections.binarySearch` expect fully sorted input. On a rotated array, their result is undefined. You would find the pivot first and then search each run on its own.

## How to talk through it in the interview

1. Restate the problem. Confirm the values are distinct and that O(log n) is required.
2. Draw the two-runs picture. State the invariant: "one half is always sorted".
3. Code the one-pass version. Explain the `<=` and the overflow-safe mid.
4. Dry-run one hit and one miss.
5. Discuss duplicates (LC 81) and why the worst case becomes linear.

## Pitfalls

- Using a strict `<` to test if the left half is sorted. This fails on two-element ranges.
- Using inclusive bounds on both ends of the range check (`target <= nums[mid]`). It does no harm only because `mid` was already tested. But it shows unclear reasoning.
- Mixing inclusive and half-open conventions, which leads to infinite loops.
- `(lo + hi) / 2` overflow on huge arrays.
- Calling `Arrays.binarySearch` on the whole rotated array.
