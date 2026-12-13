---
title: "LeetCode 1 — Two Sum"
topic: coding
kind: coding
difficulty: easy
tags: [hash-map, array, two-pointers, complement-lookup]
order: 10
leetcodeUrl: https://leetcode.com/problems/two-sum/
complexity: O(n) time · O(n) space
spokenAnswer: >-
  Let me restate it first. I get an int array and a target, and I return the indices of two different positions whose
  values add up to the target, and I'm told exactly one answer exists. The brute force checks every pair, which is O of n
  squared, fine for a hundred elements but not for a million. The key observation is that for each number x I don't need
  to search for anything, I know exactly what partner I need, which is target minus x. So I walk the array once and keep
  a HashMap from value to index of everything I've already seen. For each element I first look up its complement; if it
  is there I return the stored index and the current one. Only after the lookup do I put the current value in, which is
  what stops me pairing an element with itself, for example target 6 with a single 3. That's O of n time and O of n
  space. Duplicates are fine because I check before overwriting. If the input were already sorted, or memory mattered
  more than the index positions, I'd switch to two pointers from both ends for O of one extra space. And I'd mention that
  target minus x can overflow int in theory, so in a production API I'd compute it as a long.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

For every element `x` the partner you need is fully determined: `target - x`. Instead of *searching* for it, **remember what you have already seen** in a `HashMap<value, index>` and do an O(1) lookup. One pass, check-before-insert, O(n) time and O(n) space. If the array is sorted (or you can afford to sort and lose original indices), two pointers give O(1) extra space.

## Problem in my own words

You receive an integer array and a target integer. Find two *distinct positions* `i != j` such that the values at those positions sum to the target, and return the two positions. The problem guarantees exactly one valid pair, and the order of the returned indices does not matter. Constraints are on the order of 10^4 elements with values up to about ±10^9, so a quadratic solution is borderline and the interviewer is explicitly asking for something better.

## Brute force → optimal

| Approach | Time | Extra space | Keeps original indices? | Notes |
|---|---|---|---|---|
| Check every pair | O(n²) | O(1) | Yes | Correct, simple, too slow at scale |
| Sort + two pointers | O(n log n) | O(n) to keep index pairs | Only if you sort `(value, index)` pairs | Great when input is already sorted |
| Sort + binary search per element | O(n log n) | O(n) | Same caveat | Strictly worse than two pointers |
| **One-pass hash map** | **O(n)** | **O(n)** | Yes | The expected answer |

The brute force is worth stating out loud in 10 seconds because it shows you understand the problem, then move on.

## Intuition

The brute force asks for each `i`: "is there a `j` with `nums[j] == target - nums[i]`?" That inner question is a **membership test**, and membership tests are exactly what hash tables make O(1) on average. So we trade memory for time: keep a map of values already visited and their positions.

Why one pass instead of two? If the pair is `(i, j)` with `i < j`, then when the loop reaches `j`, `nums[i]` is already in the map. So we never need to pre-populate it. Checking *before* inserting the current element automatically guarantees `i != j`.

```mermaid
flowchart TD
    A["i = 0"] --> B{"i < n ?"}
    B -- no --> Z["no pair found"]
    B -- yes --> C["need = target - nums[i]"]
    C --> D{"map contains need ?"}
    D -- yes --> E["return map.get(need), i"]
    D -- no --> F["map.put(nums[i], i)"]
    F --> G["i++"]
    G --> B
```

## Java solution (one pass)

```java
import java.util.HashMap;
import java.util.Map;

class Solution {
    public int[] twoSum(int[] nums, int target) {
        // Presize to avoid rehashing: capacity / 0.75 load factor
        Map<Integer, Integer> seen = new HashMap<>(nums.length * 4 / 3 + 1);
        for (int i = 0; i < nums.length; i++) {
            int need = target - nums[i];          // the exact partner we need
            Integer j = seen.get(need);           // null if not seen yet
            if (j != null) {
                return new int[]{j, i};           // j < i always
            }
            seen.put(nums[i], i);                 // insert AFTER the lookup
        }
        throw new IllegalArgumentException("no two elements sum to " + target);
    }
}
```

Notes a senior candidate can drop in passing:

- `HashMap<Integer, Integer>` boxes every value. Integers in [-128, 127] come from the `Integer` cache, everything else allocates. For a hot path over primitives you would reach for a primitive map (Eclipse Collections `IntIntHashMap`, fastutil `Int2IntOpenHashMap`) to avoid allocation and pointer chasing. In an interview, `HashMap` is the right call; just show you know the cost.
- Presizing avoids the resize-and-rehash steps as the map grows past `capacity * 0.75`.
- Since Java 8, `HashMap` buckets degrade to red-black trees after 8 collisions (when the table has at least 64 buckets), so the worst case for adversarial keys is O(log n) per op rather than O(n).

## Alternative: two pointers on a sorted copy

```java
import java.util.Arrays;

class SolutionSorted {
    public int[] twoSum(int[] nums, int target) {
        int n = nums.length;
        // Sort indices by value so we can recover original positions
        Integer[] idx = new Integer[n];
        for (int i = 0; i < n; i++) idx[i] = i;
        Arrays.sort(idx, (a, b) -> Integer.compare(nums[a], nums[b]));

        int lo = 0, hi = n - 1;
        while (lo < hi) {
            long sum = (long) nums[idx[lo]] + nums[idx[hi]]; // long: avoid overflow
            if (sum == target) return new int[]{idx[lo], idx[hi]};
            if (sum < target) lo++;   // need a bigger sum: move left pointer right
            else hi--;                // need a smaller sum: move right pointer left
        }
        throw new IllegalArgumentException("no solution");
    }
}
```

Why two pointers is correct: if `nums[lo] + nums[hi] < target`, then `nums[lo]` paired with *anything* at or left of `hi` is also too small, so `lo` can be discarded forever. Symmetric argument for `hi`. Each step eliminates one candidate, so O(n) after the sort.

## Dry run

`nums = [3, 8, 11, 4, 5]`, `target = 9`

| i | nums[i] | need | map before | found? | map after |
|---|---|---|---|---|---|
| 0 | 3 | 6 | {} | no | {3:0} |
| 1 | 8 | 1 | {3:0} | no | {3:0, 8:1} |
| 2 | 11 | -2 | {3:0, 8:1} | no | {3:0, 8:1, 11:2} |
| 3 | 4 | 5 | {...} | no | {..., 4:3} |
| 4 | 5 | 4 | {..., 4:3} | **yes, j = 3** | return `[3, 4]` |

Self-pair check: `nums = [3, 2, 4]`, `target = 6`. At `i = 0`, need is 3, map is empty, so we do **not** return `[0, 0]`. Then 3 goes in. Eventually `2 + 4` is found at `i = 2`. Correct.

Duplicate check: `nums = [3, 3]`, `target = 6`. At `i = 1`, need 3 is in the map at index 0, returns `[0, 1]`.

## Complexity

- **Time:** O(n) expected. Each element does one `get` and at most one `put`.
- **Space:** O(n) for the map in the worst case (pair found at the very end).
- Two-pointer variant: O(n log n) time for the sort, O(1) extra if the input is already sorted and you only need values (LeetCode 167).

## Edge cases

- **Same element twice:** handled by lookup-before-insert.
- **Duplicates in the array:** `put` overwrites the older index; still fine because any valid answer is accepted and the check happened first.
- **Negative numbers and zero:** nothing special; the complement math works.
- **Overflow:** with values near `Integer.MAX_VALUE`, `target - nums[i]` can overflow. LeetCode's constraints keep it safe, but in production code compute in `long` or use `Math.subtractExact`.
- **No solution:** the problem guarantees one, but returning `null` silently is a smell. Throw, or return `Optional` / an empty array per your API contract.

## Variants and follow-ups

| Variant | Approach |
|---|---|
| Input sorted, 1-indexed (LC 167) | Two pointers, O(1) space |
| Return all unique value pairs | Sort + two pointers, skip duplicates |
| 3Sum (LC 15) | Sort, fix one element, two pointers on the rest: O(n²) |
| 4Sum / kSum | Recursive reduction to 2Sum, O(n^(k-1)) |
| Two Sum on a BST (LC 653) | In-order iterator from both ends, or a hash set |
| Data structure with `add` and `find` (LC 170) | Count map; trade off which operation is O(1) |
| Count pairs with sum = target | Map of value to count, accumulate as you go |
| Pairs whose difference is k | Same idea, look up `x - k` and `x + k` |

## Common follow-ups

- **"What if the array doesn't fit in memory?"** Partition both values and complements by hash into buckets on disk so that `x` and `target - x` land in comparable partitions, or sort externally and two-pointer the sorted runs. In a data system this is literally a hash join.
- **"What if numbers arrive as a stream?"** Keep the map as long-lived state. To bound memory, add a time window and evict old entries.
- **"Why not sort first?"** Sorting loses original indices unless you sort index pairs, and costs O(n log n). It wins only when memory is tight or the data is already sorted.
- **"Is HashMap lookup really O(1)?"** Expected O(1) with a good hash spread. Java's treeified bins bound the worst case to O(log n) per bucket.

## How to talk through it in the interview

1. Restate the problem and confirm: exactly one answer, can't reuse an element, return indices.
2. State the O(n²) brute force in one sentence.
3. Name the insight: "the partner is determined, so this is a lookup problem."
4. Code the one-pass map, narrating the check-before-insert ordering.
5. Dry-run a tiny example including the `[3, 2, 4], 6` self-pair trap.
6. Give complexity, then volunteer the sorted two-pointer alternative and the overflow note.

## Pitfalls

- Inserting before looking up, which lets `target = 2 * x` match an element with itself.
- Pre-filling the map in a first pass, then forgetting to check `j != i`.
- Sorting the array in place and returning indices from the sorted order.
- Using `int` arithmetic where the complement can overflow in a real system.
- Returning `new int[0]` or `null` when no pair exists without stating the contract.
