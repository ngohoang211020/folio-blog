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
  The problem wants the node values grouped by depth. They go top to bottom, and left to right inside each depth. So
  the natural tool is breadth-first search with a queue. I push the root, then loop while the queue is not empty. At
  the start of each round, I take a snapshot of the queue size. That number is exactly how many nodes belong to the
  current level. I poll that many nodes and collect their values into a level list. I also add their non-null children
  to the queue, and those all belong to the next level. When the inner loop ends, I add the level list to the result.
  Every node goes into the queue once and out once, so time is O of n. The queue holds at most one full level plus part
  of the next. So space is O of the maximum width, which is about n over two for a complete tree. I would also mention
  the DFS option. There I pass the depth down the recursion and add to the result at that index. It uses O of height
  stack instead. The level size snapshot is the trick you can reuse. The same template solves right side view, zigzag
  order, level averages, and minimum depth with a one line change.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Use **BFS with an `ArrayDeque`**, and take a **snapshot of `queue.size()`** at the start of every outer round. That snapshot is the number of nodes on the current level. Poll exactly that many, collect their values, and enqueue their children. You get O(n) time and O(w) extra space, where w is the widest level. A **DFS that carries the depth** is an equally valid option, and it is worth mentioning. It trades O(width) queue memory for O(height) stack memory.

## Problem restatement

You get the root of a binary tree. Return a list of lists. The first inner list holds the root's value. The second holds the values of the root's children, from left to right. The third holds the grandchildren, and so on. An empty tree returns an empty list.

Example: the tree `3 → (9, 20)`, `20 → (15, 7)` gives `[[3], [9, 20], [15, 7]]`.

## Brute force to optimal

| Approach | Idea | Time | Extra space | Notes |
|---|---|---|---|---|
| Height + per-level DFS | Compute the height h, then for each depth d run a DFS that collects the nodes at depth d | O(n·h), O(n²) on a skewed tree | O(h) | Classic textbook version, wasteful |
| BFS with marker | Enqueue a sentinel after each level | O(n) | O(w) | Works, but handling the sentinel is fiddly |
| **BFS with size snapshot** | Read `queue.size()` before you process a level | O(n) | O(w) | Cleanest, and what interviewers expect |
| DFS with depth index | Preorder recursion, `result.get(depth).add(val)` | O(n) | O(h) stack | Good for wide trees, but can overflow the stack on very deep ones |

## Intuition

A FIFO queue handles nodes in the order you found them. Say you start with only the root. Then everything you enqueue while you process level d is on level d+1. And all of it lands behind the level-d nodes that are still waiting. So when you begin a level, the queue holds **exactly** that level and nothing else. If you read the size at that moment, you get a clean boundary. No sentinel needed.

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

Why `ArrayDeque` and not `LinkedList`? It is a circular array. So it does not allocate a node object per element, and it has better cache locality. It also rejects `null`, which is actually helpful here. We only enqueue non-null children, so a stray null would be a bug, and it should fail fast.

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

Preorder visits the left subtree before the right one. So inside any depth, values are added left to right, even though the recursion jumps between levels.

## Dry run

Tree: `3 → (9, 20)`, `20 → (15, 7)`.

| Iteration | Queue at start | size | Polled | Enqueued | level | result |
|---|---|---|---|---|---|---|
| 1 | [3] | 1 | 3 | 9, 20 | [3] | [[3]] |
| 2 | [9, 20] | 2 | 9, 20 | 15, 7 (from 20) | [9, 20] | [[3], [9, 20]] |
| 3 | [15, 7] | 2 | 15, 7 | none | [15, 7] | [[3], [9, 20], [15, 7]] |
| 4 | [] | loop exits | | | | |

## Complexity

- **Time:** O(n). Each node is offered once and polled once. Each of those is O(1) amortized for `ArrayDeque`.
- **Space:** O(w) for the queue, where w is the maximum width. In a complete binary tree, the last level holds about n/2 nodes, so the worst case is O(n). In a skewed tree, w = 1. The output itself is O(n), but people usually do not count it as extra space.
- **DFS variant:** O(n) time and O(h) recursion stack. h is about log n for a balanced tree and n for a skewed one.

## Edge cases

- `root == null` returns `[]`, not `[[]]`.
- A single node returns `[[val]]`.
- A fully skewed tree (every node only has a right child): each level has one element. BFS is fine. But recursive DFS on around 10⁵ nodes can throw `StackOverflowError` with a default thread stack, so mention that.
- Negative or duplicate values do not matter. We never compare values.

## Variants and follow-ups

The size snapshot template solves a whole family of problems with small changes:

| Problem | Change to the template |
|---|---|
| 107 Level Order II (bottom-up) | Reverse the result at the end (avoid `add(0, …)` on `ArrayList`, which shifts everything each time) |
| 103 Zigzag | Flip a flag each level; use a `Deque` per level and `addFirst` on odd levels |
| 199 Right Side View | Record the value only when `i == size - 1` |
| 637 Average of Levels | Sum as a `long` to avoid overflow, then divide by `size` |
| 111 Minimum Depth | Return the depth at the first leaf you poll; BFS stops early, DFS cannot |
| 515 Largest per row | Track a max instead of a list |
| 116 Populating Next Pointers | Link `prev.next = node` inside the level |
| 429 N-ary tree | Loop over `node.children` instead of left/right |

## Common follow-ups

- **"Can you do it without the size variable?"** Yes. You can use two lists (current and next) and swap them each level. Or you can use a sentinel marker. Both are O(n). The snapshot is just the cleanest.
- **"BFS or DFS, which do you prefer?"** BFS maps directly to the definition, and it never overflows the stack. DFS uses less memory on wide, shallow trees. In Java production code on untrusted structures that may be deep, I prefer iterative BFS.
- **"What if the tree does not fit in memory?"** Then it is really a graph stored somewhere, like an org chart in a database. You run level-by-level queries. Fetch the children of all IDs on level d in one `WHERE parent_id = ANY(?)` batch. It is the same BFS, but with one round trip per level instead of one per node. PostgreSQL's `WITH RECURSIVE` CTE does a similar breadth-first expansion on the server.
- **"Return levels lazily?"** Write an `Iterator<List<Integer>>` that keeps the queue as its state and produces one level per `next()` call.

## Production story

On an internal admin tool, we drew a company org chart from an `employees` table with a `manager_id` column. The first version loaded each manager's reports with a separate query inside a recursive DFS. For large departments, that meant thousands of queries, and it was painfully slow. We rewrote it as a level-order BFS, which made it one query per level. You collect all IDs on the current level and run `SELECT ... WHERE manager_id = ANY(?)`. Those rows form the next level. An org of a few thousand people is only about eight to ten levels deep. So thousands of round trips became about ten. And the UI got natural "expand to level N" behavior for free. It is the same size-snapshot idea, with the queue replaced by a batch of IDs.

## How to talk through it in the interview

1. Restate it: values grouped by depth, left to right.
2. Say "level by level means BFS", and name the key trick (the size snapshot) before you code.
3. Code the BFS, and point out the null root check and `ArrayDeque`.
4. Dry run on the example tree, and show the queue contents for each level.
5. State the complexity. Be precise that space is O(width), not O(height).
6. Offer the DFS option and the variant table, to show you recognize the pattern.

## Pitfalls

- Using `queue.size()` directly in the `for` condition. The size changes as you enqueue children, so you mix levels. Take the snapshot first.
- Forgetting the null root check, and then returning `[[]]` or throwing an NPE.
- Enqueuing null children into a `LinkedList` (which allows nulls) and then dereferencing them.
- Using `result.add(0, level)` in a loop for the bottom-up variant. That quietly adds quadratic shifting.
- Claiming space is O(log n). That is the height, not the width. A complete tree's last level has about n/2 nodes.
