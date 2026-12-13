---
title: "LeetCode 102 — Binary Tree Level Order Traversal"
topic: coding
kind: coding
difficulty: medium
tags: [tree, bfs, queue, level-order, dfs]
order: 150
leetcodeUrl: https://leetcode.com/problems/binary-tree-level-order-traversal/
complexity: O(n) time · O(width) space
spokenAnswer: >-
  The problem wants the node values grouped by depth, top to bottom and left to right inside each depth, so the natural
  tool is breadth-first search with a queue. I push the root, then loop while the queue is not empty. At the start of
  each iteration I snapshot the queue size, because that number is exactly how many nodes belong to the current level.
  I poll that many nodes, collect their values into a level list, and enqueue their non-null children, which all belong
  to the next level. When the inner loop ends I append the level list to the result. Every node is enqueued and dequeued
  once, so time is O of n, and the queue holds at most one full level plus part of the next, so space is O of the
  maximum width, which is about n over two for a complete tree. I would also mention the DFS alternative, where I pass
  the depth down the recursion and append to result at that index, which uses O of height stack instead. The
  level-size snapshot is the reusable trick, and the same template solves right side view, zigzag order, level
  averages and minimum depth with a one-line change.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Use **BFS with an `ArrayDeque`** and take a **snapshot of `queue.size()`** at the start of every outer iteration. That snapshot is the number of nodes on the current level; poll exactly that many, collect their values, and enqueue their children. O(n) time, O(w) extra space where w is the widest level. A **DFS that carries the depth** is the equally valid alternative and is worth mentioning, because it trades O(width) queue memory for O(height) stack memory.

## Problem restatement

You get the root of a binary tree. Return a list of lists: the first inner list holds the root's value, the second holds the values of the root's children from left to right, the third the grandchildren, and so on. An empty tree returns an empty list.

Example: the tree `3 → (9, 20)`, `20 → (15, 7)` produces `[[3], [9, 20], [15, 7]]`.

## Brute force to optimal

| Approach | Idea | Time | Extra space | Notes |
|---|---|---|---|---|
| Height + per-level DFS | Compute height h, then for each depth d run a DFS that collects nodes at depth d | O(n·h), O(n²) on a skewed tree | O(h) | Classic textbook version, wasteful |
| BFS with marker | Enqueue a sentinel after each level | O(n) | O(w) | Works, but sentinel handling is fiddly |
| **BFS with size snapshot** | Read `queue.size()` before processing a level | O(n) | O(w) | Cleanest, what interviewers expect |
| DFS with depth index | Preorder recursion, `result.get(depth).add(val)` | O(n) | O(h) stack | Good for wide trees, risks stack overflow on very deep ones |

## Intuition

A FIFO queue processes nodes in the order they were discovered. If you start with only the root, then everything you enqueue while processing level d is on level d+1, and all of it lands behind the remaining level-d nodes. So at the moment you begin a level, the queue contains **exactly** that level and nothing else. Reading the size at that instant gives you a clean boundary without any sentinel.

```mermaid
flowchart TD
    A["Start: queue = [root]"] --> B{"queue empty?"}
    B -- yes --> Z["return result"]
    B -- no --> C["size = queue.size()"]
    C --> D["poll size nodes"]
    D --> E["add each value to level list"]
    E --> F["enqueue non-null left and right"]
    F --> G["result.add(level)"]
    G --> B
```

## Java solution (BFS)

```java
import java.util.*;

class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        List<List<Integer>> result = new ArrayList<>();
        if (root == null) return result;               // empty tree edge case

        Deque<TreeNode> queue = new ArrayDeque<>();    // circular array, no per-element node allocation
        queue.offer(root);

        while (!queue.isEmpty()) {
            int size = queue.size();                   // nodes on the current level
            List<Integer> level = new ArrayList<>(size);
            for (int i = 0; i < size; i++) {
                TreeNode node = queue.poll();
                level.add(node.val);
                if (node.left != null)  queue.offer(node.left);
                if (node.right != null) queue.offer(node.right);
            }
            result.add(level);
        }
        return result;
    }
}
```

Why `ArrayDeque` and not `LinkedList`? It is a circular array, so it avoids allocating a node object per element and has better cache locality. It also rejects `null`, which is a feature here: we only enqueue non-null children, so a stray null would be a bug that should fail fast.

## Java solution (DFS with depth)

```java
class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        List<List<Integer>> result = new ArrayList<>();
        dfs(root, 0, result);
        return result;
    }

    private void dfs(TreeNode node, int depth, List<List<Integer>> result) {
        if (node == null) return;
        if (depth == result.size()) result.add(new ArrayList<>()); // first visit to this depth
        result.get(depth).add(node.val);
        dfs(node.left, depth + 1, result);   // left before right keeps left-to-right order
        dfs(node.right, depth + 1, result);
    }
}
```

Preorder visits the left subtree before the right one, so within any given depth, values are appended left to right even though the recursion jumps between levels.

## Dry run

Tree: `3 → (9, 20)`, `20 → (15, 7)`.

| Iteration | Queue at start | size | Polled | Enqueued | level | result |
|---|---|---|---|---|---|---|
| 1 | [3] | 1 | 3 | 9, 20 | [3] | [[3]] |
| 2 | [9, 20] | 2 | 9, 20 | 15, 7 (from 20) | [9, 20] | [[3], [9, 20]] |
| 3 | [15, 7] | 2 | 15, 7 | none | [15, 7] | [[3], [9, 20], [15, 7]] |
| 4 | [] | loop exits | | | | |

## Complexity

- **Time:** O(n). Each node is offered once and polled once, each O(1) amortized for `ArrayDeque`.
- **Space:** O(w) for the queue, where w is the maximum width. For a complete binary tree the last level holds about n/2 nodes, so the worst case is O(n). For a skewed tree w = 1. The output itself is O(n) but is usually not counted as extra space.
- **DFS variant:** O(n) time, O(h) recursion stack. h is about log n for a balanced tree and n for a skewed one.

## Edge cases

- `root == null` returns `[]`, not `[[]]`.
- Single node returns `[[val]]`.
- Fully skewed tree (every node only has a right child): each level has one element. BFS is fine; recursive DFS on around 10⁵ nodes can throw `StackOverflowError` with a default thread stack, so mention that.
- Negative or duplicate values do not matter; we never compare values.

## Variants and follow-ups

The size snapshot template solves a whole family of problems with small changes:

| Problem | Change to the template |
|---|---|
| 107 Level Order II (bottom-up) | Reverse the result at the end (avoid `add(0, …)` on `ArrayList`, which shifts every time) |
| 103 Zigzag | Alternate a flag; use a `Deque` per level and `addFirst` on odd levels |
| 199 Right Side View | Record only the value when `i == size - 1` |
| 637 Average of Levels | Sum as `long` to avoid overflow, divide by `size` |
| 111 Minimum Depth | Return depth at the first leaf you poll; BFS stops early, DFS cannot |
| 515 Largest per row | Track a max instead of a list |
| 116 Populating Next Pointers | Link `prev.next = node` within the level |
| 429 N-ary tree | Loop over `node.children` instead of left/right |

## Common follow-ups

- **"Can you do it without the size variable?"** Yes, with two lists (current and next) swapped each level, or with a sentinel marker. Both are O(n); the snapshot is just the cleanest.
- **"BFS or DFS, which do you prefer?"** BFS maps directly to the definition and never overflows the stack. DFS uses less memory on wide, shallow trees. In Java production code on untrusted, possibly deep structures, I prefer iterative BFS.
- **"What if the tree does not fit in memory?"** Then it is really a graph stored somewhere, like an org chart in a database. You do level-by-level queries: fetch children of all IDs on level d in one `WHERE parent_id = ANY(?)` batch, which is the same BFS but with one round trip per level instead of per node. PostgreSQL's `WITH RECURSIVE` CTE performs a similar breadth-first expansion server-side.
- **"Return levels lazily?"** Implement an `Iterator<List<Integer>>` that keeps the queue as state and produces one level per `next()` call.

## Production story

On an internal admin tool we rendered a company org chart from an `employees` table with a `manager_id` column. The first version loaded each manager's reports with a separate query inside a recursive DFS, which generated thousands of queries for large departments and was painfully slow. Rewriting it as a level-order BFS changed it to one query per level: collect all IDs on the current level, `SELECT ... WHERE manager_id = ANY(?)`, and those rows form the next level. An org of a few thousand people is only around eight to ten levels deep, so thousands of round trips became about ten, and the UI got natural "expand to level N" behavior for free. Same size-snapshot idea, with the queue replaced by a batch of IDs.

## How to talk through it in the interview

1. Restate: values grouped by depth, left to right.
2. Say "level by level means BFS", and name the key trick, the size snapshot, before coding.
3. Code the BFS, calling out the null root check and `ArrayDeque`.
4. Dry run on the example tree, showing the queue contents per level.
5. State complexity, being precise that space is O(width), not O(height).
6. Offer the DFS alternative and the variant table to show pattern recognition.

## Pitfalls

- Using `queue.size()` directly in the `for` condition: the size changes as you enqueue children, so you mix levels. Snapshot it first.
- Forgetting the null root check and returning `[[]]` or throwing an NPE.
- Enqueuing null children into a `LinkedList` (which allows nulls) and then dereferencing them.
- Using `result.add(0, level)` in a loop for the bottom-up variant, which quietly adds quadratic shifting.
- Claiming space is O(log n): that is the height, not the width. A complete tree's last level is about n/2 nodes.
