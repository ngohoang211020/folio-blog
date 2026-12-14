---
title: "Algorithms & LeetCode Patterns (Part 2): Two Pointers, Backtracking & Greedy"
excerpt: "Sorted two-pointer convergence, recursion decision trees with pruning (Backtracking), and greedy local-choice proofs for interviews."
category: "algorithms"
tags:
  - two-pointers
  - backtracking
  - greedy
  - recursion
  - leetcode
status: "published"
series: "Algorithms & LeetCode Patterns"
part: 2
createdAt: "2026-12-03T02:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Two Pointers lets you skip the extra hash map memory when the input is sorted. Backtracking walks a decision tree in a clean way (`choose -> explore -> unchoose`). Greedy works only when the best local choice also keeps the global answer optimal.

## Pattern Intuition

- **Two Pointers**: You put the pointers at opposite ends (`left = 0, right = n - 1`). Or you move them in the same direction (`slow`, `fast`). Either way, you remove an inner loop. For example, `3Sum` drops from $O(n^3)$ to $O(n^2)$.
- **Backtracking**: This is DFS over a space of choices. You prune invalid branches early. The cost is usually exponential: $O(2^n)$ for subsets and $O(n!)$ for permutations.
- **Greedy**: You pick the best step right now, and you never go back. Always check the **greedy choice property** first. Sometimes a greedy step traps you. Take Coin Change with coins `[1, 3, 4]` and target `6`. Greedy picks `4 + 1 + 1` (3 coins), but `3 + 3` needs only 2. In that case, you need **Dynamic Programming** instead!

```mermaid
flowchart TD
    Root["Backtracking Node (Current Path)"] --> Choose["1. Choose Candidate"]
    Choose --> Recurse["2. Recurse Deeper"]
    Recurse --> Undo["3. Undo Choice (Backtrack)"]
    Undo --> Next["Try Next Candidate"]
```

## Practical Java Pattern: Backtracking Template (Subsets / Combinations)

```java
public List<List<Integer>> subsets(int[] nums) {
    List<List<Integer>> result = new ArrayList<>();
    backtrack(0, nums, new ArrayList<>(), result);
    return result;
}

private void backtrack(int idx, int[] nums, List<Integer> path, List<List<Integer>> out) {
    out.add(new ArrayList<>(path)); // snapshot current path!
    for (int i = idx; i < nums.length; i++) {
        path.add(nums[i]);
        backtrack(i + 1, nums, path, out);
        path.remove(path.size() - 1);
    }
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Don't write `out.add(path)`. Write `out.add(new ArrayList<>(path))`. The first one saves a reference to the same mutable list. As you backtrack, that list changes, and in the end it is empty!
- **LeetCode / NeetCode Classics to practice:** *3Sum*, *Container With Most Water*, *Subsets*, *Combination Sum*, *Permutations*, *N-Queens*, *Maximum Subarray (Kadane's)*, *Jump Game*, *Merge Intervals*.

## Recommended Sources

- [GeeksforGeeks — Backtracking & Greedy Algorithms](https://www.geeksforgeeks.org/backtracking-algorithms/)
- [LeetCode — Backtracking Tag](https://leetcode.com/tag/backtracking/)
