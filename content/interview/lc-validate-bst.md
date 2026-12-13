---
title: "LeetCode 98 — Validate Binary Search Tree"
topic: coding
kind: coding
difficulty: medium
tags: [tree, dfs, recursion]
order: 160
leetcodeUrl: https://leetcode.com/problems/validate-binary-search-tree/
complexity: O(n) time · O(h) space
spokenAnswer: >-
  The common mistake is only comparing each node with its direct children; a node deep in the left subtree must still be
  smaller than every ancestor where we went left. So I pass down a valid range: each node must be strictly between a lower
  and an upper bound. Going left, the upper bound becomes the current value; going right, the lower bound becomes the
  current value. I use long or nullable bounds so values equal to Integer min or max work. That's O of n time and O of h
  stack for the recursion. An alternative is an in-order traversal, which must produce strictly increasing values.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Determine whether a binary tree is a valid BST: left subtree < node < right subtree, recursively, strictly.

```java
class Solution {
    public boolean isValidBST(TreeNode root) {
        return valid(root, Long.MIN_VALUE, Long.MAX_VALUE);
    }

    private boolean valid(TreeNode node, long low, long high) {
        if (node == null) return true;
        if (node.val <= low || node.val >= high) return false;
        return valid(node.left, low, node.val) && valid(node.right, node.val, high);
    }
}
```

**Alternative:** iterative in-order traversal tracking the previous value (must strictly increase). **Deep trees:** iterative version avoids `StackOverflowError`.
