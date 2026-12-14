---
title: "LeetCode 98 — Validate Binary Search Tree"
topic: coding
kind: coding
difficulty: medium
tags: [tree, dfs, recursion, bst, inorder-traversal]
order: 160
leetcodeUrl: https://leetcode.com/problems/validate-binary-search-tree/
complexity: O(n) time · O(h) space
spokenAnswer: >-
  The trap in this problem is checking each node only against its own children. A tree can pass that local check and
  still be invalid. For example, take root five, right child six, and six has a left child of four. Four is fine next
  to six. But it sits in five's right subtree, so it must be greater than five. The BST rule is global. Every node must
  sit strictly inside an open interval set by its ancestors. So I do a DFS that carries a lower bound and an upper bound.
  The root has no bounds. When I go left, the upper bound becomes the current value. When I go right, the lower bound
  becomes the current value. If any node falls outside its interval, I return false. To handle values equal to Integer
  min or max, I use long bounds or nullable Integer bounds, not the int sentinels. That is O of n time, since I visit
  every node once. It is O of h space for the recursion. That is log n for a balanced tree, but n for a skewed one. The
  other option is an in order traversal. For a valid BST, it must produce a strictly increasing sequence. So I only need
  to remember the previous value. For very deep trees, I'd write that traversal iteratively with an explicit stack, to
  avoid a StackOverflowError.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The BST rule is **global**. It is not just about parent and child. Pass an open interval `(low, high)` down the recursion. When you go left, tighten `high` to the node's value. When you go right, tighten `low`. Any node outside its interval fails. Use `long` or nullable bounds, so nodes with `Integer.MIN_VALUE` / `MAX_VALUE` still work. An equal approach: an in-order traversal must be **strictly increasing**. O(n) time, O(h) space.

## Problem in my own words

You get the root of a binary tree of `int` values. Decide if it follows the binary search tree definition used here. For every node, *all* values in its left subtree are strictly smaller. *All* values in its right subtree are strictly larger. And both subtrees are BSTs too. So duplicates are invalid. The tree has up to about 10^4 nodes, and values cover the full `int` range.

## Brute force → optimal

| Approach | Time | Space | Correct? |
|---|---|---|---|
| Compare each node with its direct children | O(n) | O(h) | **No**, misses violations deeper down |
| For each node, scan its whole left subtree for the max and right subtree for the min | O(n²) worst (skewed) | O(h) | Yes, slow |
| Post-order returning (min, max, valid) per subtree | O(n) | O(h) | Yes |
| **Top-down bounds** | **O(n)** | **O(h)** | Yes, simplest |
| **In-order, strictly increasing** | **O(n)** | **O(h)** | Yes, elegant |
| Morris in-order traversal | O(n) | O(1) | Yes, changes the tree for a while |

## Intuition

Each node inherits limits from every ancestor where the path turned. Walk from the root to a node. Each "went left at value v" means "must be < v". Each "went right at value v" means "must be > v". Only the tightest limit of each kind matters. So two numbers, `low` and `high`, sum up the whole path.

```mermaid
flowchart TD
    R["5 : (-inf, +inf)"] --> A["3 : (-inf, 5)"]
    R --> B["8 : (5, +inf)"]
    A --> C["1 : (-inf, 3)"]
    A --> D["4 : (3, 5)"]
    B --> E["6 : (5, 8)"]
    B --> F["9 : (8, +inf)"]
```

Here is a counterexample for the local check. Root 5 has right child 6, and 6 has left child 4. Node 4 inherits the interval (5, 6), so it fails, even though 4 < 6 locally.

## Java solution: recursive bounds

```java
class Solution {
    public boolean isValidBST(TreeNode root) {
        return valid(root, Long.MIN_VALUE, Long.MAX_VALUE);
    }

    // Node value must lie in the OPEN interval (low, high)
    private boolean valid(TreeNode node, long low, long high) {
        if (node == null) return true;                     // empty subtree is a BST
        if (node.val <= low || node.val >= high) return false;
        return valid(node.left, low, node.val)             // left: tighten upper bound
            && valid(node.right, node.val, high);          // right: tighten lower bound
    }
}
```

**Why `long`?** Say you used `Integer.MIN_VALUE` as the starting lower bound. Then a node with value `Integer.MIN_VALUE` would fail `val <= low`, even though it is legal. Widening to `long` puts the sentinels out of reach. Another option, which works for any comparable type, is nullable bounds:

```java
private boolean valid(TreeNode node, Integer low, Integer high) {
    if (node == null) return true;
    if ((low != null && node.val <= low) || (high != null && node.val >= high)) return false;
    return valid(node.left, low, node.val) && valid(node.right, node.val, high);
}
```

That version extends to `T extends Comparable<T>`. It is what you'd write for a generic BST library.

## Java solution: iterative in-order

```java
import java.util.ArrayDeque;
import java.util.Deque;

class SolutionInorder {
    public boolean isValidBST(TreeNode root) {
        Deque<TreeNode> stack = new ArrayDeque<>();
        TreeNode cur = root;
        Integer prev = null;                       // null until the first visited node
        while (cur != null || !stack.isEmpty()) {
            while (cur != null) {                  // go as far left as possible
                stack.push(cur);
                cur = cur.left;
            }
            cur = stack.pop();                     // visit
            if (prev != null && cur.val <= prev) return false; // must strictly increase
            prev = cur.val;
            cur = cur.right;                       // then the right subtree
        }
        return true;
    }
}
```

The iterative traversal keeps its stack in heap memory. So a degenerate tree of 10^5 nodes (basically a linked list) won't hit `StackOverflowError`. It also exits early at the first inversion.

## Dry run

Tree: root 5, left 1, right 6. Node 6 has children 4 (left) and 7 (right).

| Call | val | interval | in range? | next |
|---|---|---|---|---|
| root | 5 | (-inf, +inf) | yes | left with (-inf, 5) |
| left | 1 | (-inf, 5) | yes | children null, true |
| right | 6 | (5, +inf) | yes | left with (5, 6) |
| 6.left | 4 | (5, 6) | **no, 4 <= 5** | return false |

The short-circuit `&&` means we never visit 7. The in-order version would produce `1, 5, 4, ...` and fail at 4 <= 5.

## Complexity

- **Time:** O(n), since each node is checked once.
- **Space:** O(h) for the recursion or the explicit stack. That is O(log n) for a balanced tree and O(n) for a skewed one. Morris traversal gets to O(1) by threading right pointers for a while. The cost is that it changes the tree during the walk, which is not safe if other threads read it.

## Edge cases

- Empty tree: valid by convention.
- A single node with value `Integer.MIN_VALUE` or `Integer.MAX_VALUE`: valid. This is the test that the `int` sentinel version fails.
- Duplicates: `[2, 2, 2]` is invalid under the strict definition. Confirm with the interviewer. Some definitions allow duplicates on one side, which changes `<=` to `<` on that side.
- Skewed trees: valid but deep, which affects recursion depth.

## Variants and follow-ups

| Problem | Relation |
|---|---|
| Recover Binary Search Tree (LC 99) | In-order, find the two swapped nodes, swap them back |
| Kth Smallest Element in a BST (LC 230) | In-order, stop at k |
| Largest BST Subtree (LC 333) | Post-order returning (isBst, min, max, size) |
| Lowest Common Ancestor of a BST (LC 235) | Use the ordering to pick a direction |
| Inorder Successor in BST (LC 285) | Walk with bounds |
| Convert Sorted Array to BST (LC 108) | Build a balanced tree from the middle |

## Common follow-ups

- **"Why is the in-order approach correct?"** In-order visits the left subtree, then the node, then the right subtree. By induction, a tree is a BST if and only if that sequence is strictly increasing.
- **"Where does this matter in real Java code?"** `TreeMap` is a red-black tree. Its correctness depends on a consistent comparator. Say a comparator breaks transitivity, or a key changes after insertion. That breaks the BST invariant, and lookups silently miss entries. The validator above is how you'd write a debug assertion for a custom tree.
- **"Can you do it bottom-up?"** Yes. Return `(valid, min, max)` from each subtree and check `left.max < node.val < right.min`. This helps when you need subtree info anyway (largest BST subtree).
- **"What about very large trees in production?"** Use iterative traversal. Or validate subtrees in parallel with a `ForkJoinPool`, because the left and right checks are independent once you know their bounds.

## How to talk through it in the interview

1. Restate the problem and confirm it is strict (duplicates are invalid).
2. Give the 5 / 6 / 4 counterexample to show the local check is wrong.
3. Explain the interval idea. Code the recursive version with `long` bounds.
4. Dry-run the failing example.
5. Offer in-order as an alternative, plus the iterative version for deep trees.

## Pitfalls

- Comparing only with direct children.
- Using `Integer.MIN_VALUE` / `MAX_VALUE` as sentinels.
- Using `<` instead of `<=` in the bound check, which accepts duplicates.
- Starting `prev` at `Integer.MIN_VALUE` in the in-order version. It fails on a tree whose smallest value is exactly that.
- Deep recursion on degenerate trees without thinking about stack size.
