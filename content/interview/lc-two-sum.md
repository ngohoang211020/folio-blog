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
  Let me restate it first. I get an int array and a target. I return the indices of two different positions whose
  values add up to the target. I'm told exactly one answer exists. The brute force checks every pair. That is O of n
  squared. It is fine for a hundred elements, but not for a million. Here is the key idea. For each number x, I don't
  need to search for anything. I know exactly which partner I need. It is target minus x. So I walk the array once. I
  keep a HashMap from value to index for everything I've already seen. For each element, I first look up its
  complement. If it is there, I return the stored index and the current one. Only after the lookup do I put the current
  value in. That order stops me from pairing an element with itself, for example target six with a single three. This
  is O of n time and O of n space. Duplicates are fine, because I check before I overwrite. If the input were already
  sorted, or if memory mattered more than the index positions, I'd switch to two pointers from both ends. That uses O of
  one extra space. I'd also mention that target minus x can overflow an int in theory. So in a production API I'd
  compute it as a long.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

For every element `x`, the partner you need is fixed: `target - x`. So don't *search* for it. Instead, **remember what you've already seen** in a `HashMap<value, index>` and do an O(1) lookup. One pass, check before insert, O(n) time and O(n) space. If the array is sorted (or you can sort it and lose the original indices), two pointers give you O(1) extra space.

## Problem in my own words

You get an integer array and a target integer. Find two *distinct positions* `i != j` whose values add up to the target. Return those two positions. The problem promises exactly one valid pair. The order of the returned indices does not matter. Inputs can have around 10^4 elements, with values up to about ±10^9. So a quadratic solution is borderline, and the interviewer is clearly asking for something better.

## Brute force → optimal

| Approach | Time | Extra space | Keeps original indices? | Notes |
|---|---|---|---|---|
| Check every pair | O(n²) | O(1) | Yes | Correct, simple, too slow at scale |
| Sort + two pointers | O(n log n) | O(n) to keep index pairs | Only if you sort `(value, index)` pairs | Great when input is already sorted |
| Sort + binary search per element | O(n log n) | O(n) | Same caveat | Always worse than two pointers |
| **One-pass hash map** | **O(n)** | **O(n)** | Yes | The expected answer |

Spend 10 seconds stating the brute force out loud. It shows you understand the problem. Then move on.

## Intuition

For each `i`, the brute force asks: "is there a `j` with `nums[j] == target - nums[i]`?" That inner question is a **membership test**. Hash tables make membership tests O(1) on average. So we trade memory for time. We keep a map of the values we've visited and their positions.

Why one pass instead of two? Say the pair is `(i, j)` with `i < j`. When the loop reaches `j`, `nums[i]` is already in the map. So we never need to fill the map in advance. And checking *before* we insert the current element makes sure `i != j`, for free.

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

A few notes a senior candidate can mention in passing:

- `HashMap<Integer, Integer>` boxes every value. Integers in [-128, 127] come from the `Integer` cache. Everything else allocates. For a hot path over primitives, you would pick a primitive map (Eclipse Collections `IntIntHashMap`, fastutil `Int2IntOpenHashMap`). That avoids allocation and pointer chasing. In an interview, `HashMap` is the right call. Just show that you know the cost.
- Presizing skips the resize-and-rehash steps that happen when the map grows past `capacity * 0.75`.
- Since Java 8, a `HashMap` bucket turns into a red-black tree after 8 collisions (when the table has at least 64 buckets). So with hostile keys, the worst case is O(log n) per operation, not O(n).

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

Why are two pointers correct? If `nums[lo] + nums[hi] < target`, then `nums[lo]` paired with *anything* at or left of `hi` is also too small. So you can drop `lo` forever. The same logic works for `hi` in the other direction. Each step removes one candidate. So it is O(n) after the sort.

## Dry run

`nums = [3, 8, 11, 4, 5]`, `target = 9`

| i | nums[i] | need | map before | found? | map after |
|---|---|---|---|---|---|
| 0 | 3 | 6 | {} | no | {3:0} |
| 1 | 8 | 1 | {3:0} | no | {3:0, 8:1} |
| 2 | 11 | -2 | {3:0, 8:1} | no | {3:0, 8:1, 11:2} |
| 3 | 4 | 5 | {...} | no | {..., 4:3} |
| 4 | 5 | 4 | {..., 4:3} | **yes, j = 3** | return `[3, 4]` |

Self-pair check: `nums = [3, 2, 4]`, `target = 6`. At `i = 0`, need is 3 and the map is empty. So we do **not** return `[0, 0]`. Then 3 goes into the map. Later, `2 + 4` is found at `i = 2`. Correct.

Duplicate check: `nums = [3, 3]`, `target = 6`. At `i = 1`, need 3 is in the map at index 0. We return `[0, 1]`.

## Complexity

- **Time:** O(n) expected. Each element does one `get` and at most one `put`.
- **Space:** O(n) for the map in the worst case (when the pair is found at the very end).
- Two-pointer version: O(n log n) time for the sort. It needs O(1) extra space if the input is already sorted and you only need values (LeetCode 167).

## Edge cases

- **Same element twice:** handled by doing the lookup before the insert.
- **Duplicates in the array:** `put` overwrites the older index. That is still fine, because any valid answer is accepted and the check came first.
- **Negative numbers and zero:** nothing special. The complement math works.
- **Overflow:** with values near `Integer.MAX_VALUE`, `target - nums[i]` can overflow. LeetCode's limits keep it safe. In production code, compute in `long` or use `Math.subtractExact`.
- **No solution:** the problem promises one. But silently returning `null` is a code smell. Throw, or return `Optional` or an empty array, based on your API contract.

## Variants and follow-ups

| Variant | Approach |
|---|---|
| Input sorted, 1-indexed (LC 167) | Two pointers, O(1) space |
| Return all unique value pairs | Sort + two pointers, skip duplicates |
| 3Sum (LC 15) | Sort, fix one element, two pointers on the rest: O(n²) |
| 4Sum / kSum | Reduce recursively to 2Sum, O(n^(k-1)) |
| Two Sum on a BST (LC 653) | In-order iterator from both ends, or a hash set |
| Data structure with `add` and `find` (LC 170) | Count map; choose which operation is O(1) |
| Count pairs with sum = target | Map of value to count, add up as you go |
| Pairs whose difference is k | Same idea, look up `x - k` and `x + k` |

## Common follow-ups

- **"What if the array doesn't fit in memory?"** Partition values and complements by hash into buckets on disk. That way `x` and `target - x` land in matching partitions. Or sort externally and run two pointers over the sorted runs. In a data system, this is literally a hash join.
- **"What if numbers arrive as a stream?"** Keep the map as long-lived state. To limit memory, add a time window and evict old entries.
- **"Why not sort first?"** Sorting loses the original indices unless you sort index pairs. It also costs O(n log n). It only wins when memory is tight or the data is already sorted.
- **"Is HashMap lookup really O(1)?"** It is expected O(1) when the hash spreads keys well. Java's treeified bins cap the worst case at O(log n) per bucket.

## How to talk through it in the interview

1. Restate the problem and confirm: exactly one answer, you can't reuse an element, and you return indices.
2. State the O(n²) brute force in one sentence.
3. Name the key idea: "the partner is fixed, so this is a lookup problem."
4. Code the one-pass map. Explain the check-before-insert order as you go.
5. Dry-run a tiny example, including the `[3, 2, 4], 6` self-pair trap.
6. Give the complexity. Then offer the sorted two-pointer option and the overflow note.

## Pitfalls

- Inserting before looking up. Then `target = 2 * x` matches an element with itself.
- Filling the map in a first pass, then forgetting to check `j != i`.
- Sorting the array in place and returning indices from the sorted order.
- Using `int` math where the complement can overflow in a real system.
- Returning `new int[0]` or `null` when no pair exists, without stating the contract.
