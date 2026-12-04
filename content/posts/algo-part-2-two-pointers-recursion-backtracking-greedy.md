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
> **TL;DR:** Two Pointers eliminates extra hash memory on sorted inputs; Backtracking explores decision trees cleanly (`choose -> explore -> unchoose`); Greedy works only when local choices preserve global optimality.

## Pattern Intuition

- **Two Pointers**: Place pointers at opposite ends (`left = 0, right = n - 1`) or same direction (`slow`, `fast`) to eliminate inner loops (`3Sum` drops from $O(n^3)$ to $O(n^2)$).
- **Backtracking**: DFS over a choice space where invalid branches are pruned early. Complexity is typically exponential ($O(2^n)$ for subsets, $O(n!)$ for permutations).
- **Greedy**: Pick the best immediate step without backtracking. Always verify the **greedy choice property**—if local greed can trap you (like Coin Change with coins `[1, 3, 4]` for target `6`), you need **Dynamic Programming** instead!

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

- **Pitfall:** Adding `out.add(path)` instead of `out.add(new ArrayList<>(path))` saves a mutable reference that ends up empty!
- **LeetCode / NeetCode Classics:** *3Sum*, *Container With Most Water*, *Subsets*, *Combination Sum*, *Permutations*, *N-Queens*, *Maximum Subarray (Kadane's)*, *Jump Game*, *Merge Intervals*.

## Recommended Sources

- [GeeksforGeeks — Backtracking & Greedy Algorithms](https://www.geeksforgeeks.org/backtracking-algorithms/)
- [LeetCode — Backtracking Tag](https://leetcode.com/tag/backtracking/)
