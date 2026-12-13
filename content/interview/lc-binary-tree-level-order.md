---
title: "LeetCode 102 — Binary Tree Level Order Traversal"
topic: coding
kind: coding
difficulty: medium
tags: [tree, bfs, queue]
order: 150
leetcodeUrl: https://leetcode.com/problems/binary-tree-level-order-traversal/
complexity: O(n) time · O(width) space
spokenAnswer: >-
  This is a breadth-first search with a queue. I push the root, then loop while the queue isn't empty: I record the queue
  size, which is the number of nodes in the current level, poll exactly that many nodes, add their values to a level list,
  and push their non-null children. After the inner loop I add the level list to the result. Every node is enqueued and
  dequeued once, so O of n time, and the queue holds at most one level, O of the tree width. The level-size snapshot is the
  key trick, and the same template solves right side view, zigzag order and minimum depth.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Return the values of a binary tree level by level, left to right.

```java
class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        List<List<Integer>> result = new ArrayList<>();
        if (root == null) return result;
        ArrayDeque<TreeNode> queue = new ArrayDeque<>();
        queue.add(root);
        while (!queue.isEmpty()) {
            int size = queue.size();                      // nodes in this level
            List<Integer> level = new ArrayList<>(size);
            for (int i = 0; i < size; i++) {
                TreeNode node = queue.poll();
                level.add(node.val);
                if (node.left != null) queue.add(node.left);
                if (node.right != null) queue.add(node.right);
            }
            result.add(level);
        }
        return result;
    }
}
```

**Same template:** Right Side View (199), Zigzag (103), Minimum Depth (111), Average of Levels (637).
