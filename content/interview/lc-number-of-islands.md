---
title: "LeetCode 200 — Number of Islands"
topic: coding
kind: coding
difficulty: medium
tags: [graph, bfs, dfs, union-find, grid, connected-components]
order: 60
leetcodeUrl: https://leetcode.com/problems/number-of-islands/
complexity: O(rows × cols) time and space
spokenAnswer: >-
  I'd model the grid as an implicit graph. Every land cell is a node, and it has an edge to each land cell directly up,
  down, left or right. An island is then just a connected component, so the question becomes how many components there
  are. I scan the grid row by row. Whenever I hit a land cell I haven't visited, that must be the first cell of a new
  island, so I increment the count and flood-fill the entire island, marking every reachable land cell as visited so I
  never count it again. For marking I either flip the cell to water, if I'm allowed to mutate the input, or keep a
  boolean visited grid. Each cell is enqueued at most once and checks four neighbours, so it's O of rows times columns
  time. In Java I prefer BFS with an ArrayDeque over recursive DFS, because a 300 by 300 grid that is all land means a
  recursion depth around ninety thousand, and that can blow the default thread stack. I also mark cells when I enqueue
  them, not when I dequeue them, to avoid adding the same cell multiple times. If the follow-up is land being added one
  cell at a time, I'd switch to Union-Find with path compression and union by rank, so each addition is nearly constant
  time instead of a full rescan.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

An island is a **connected component** in an implicit 4-neighbour grid graph. Scan every cell; each time you find unvisited land, count one island and **flood-fill** it (BFS, DFS or Union-Find) so none of its cells are counted again. O(R·C) time. In Java prefer iterative BFS because recursive DFS can throw `StackOverflowError` on large all-land grids. For the online version (cells become land over time), use Union-Find.

## Problem in my own words

You get a 2D grid of characters where `'1'` is land and `'0'` is water. Land cells that touch horizontally or vertically (not diagonally) belong to the same island. The grid is surrounded by water. Return the number of islands. Grid dimensions go up to about 300 × 300.

## Brute force → optimal

There is no real quadratic-over-cells brute force worth discussing; the naive idea is "for each land cell, check whether it connects to a previously counted island", which, done properly, *is* graph traversal. The real choice is between traversal strategies:

| Approach | Time | Extra space | Mutates input? | Notes |
|---|---|---|---|---|
| Recursive DFS | O(R·C) | O(R·C) call stack worst case | Optional | Shortest code, stack overflow risk |
| **Iterative BFS** | O(R·C) | O(min(R, C)) queue typically, O(R·C) bound | Optional | Safe default in Java |
| Iterative DFS (explicit stack) | O(R·C) | O(R·C) worst | Optional | Same safety as BFS |
| Union-Find | O(R·C · α(R·C)) | O(R·C) parent array | No | Best for dynamic additions |

## Intuition

Think of painting. You sweep the map left to right, top to bottom. The first time your brush touches unpainted land, you know it's a new island, so you bump the counter and paint *everything reachable from there*. Later, when the sweep reaches other cells of that same island, they are already painted and skipped. The number of times you started painting equals the number of islands.

```mermaid
flowchart TD
    A["for each cell r, c"] --> B{"grid r c is land and unvisited ?"}
    B -- no --> A
    B -- yes --> C["count++"]
    C --> D["mark r c visited, enqueue"]
    D --> E{"queue empty ?"}
    E -- yes --> A
    E -- no --> F["poll cell"]
    F --> G["for each of 4 neighbours in bounds"]
    G --> H{"land and unvisited ?"}
    H -- yes --> I["mark visited, enqueue"]
    H -- no --> E
    I --> E
```

## Java solution: BFS, mark on enqueue

```java
import java.util.ArrayDeque;

class Solution {
    private static final int[] DR = {1, -1, 0, 0};
    private static final int[] DC = {0, 0, 1, -1};

    public int numIslands(char[][] grid) {
        if (grid == null || grid.length == 0) return 0;
        int rows = grid.length, cols = grid[0].length;
        int islands = 0;
        // Encode (r, c) as a single int r * cols + c to avoid allocating int[] per cell
        ArrayDeque<Integer> queue = new ArrayDeque<>();

        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] != '1') continue;
                islands++;
                grid[r][c] = '0';                    // mark when ENQUEUING
                queue.add(r * cols + c);
                while (!queue.isEmpty()) {
                    int cell = queue.poll();
                    int cr = cell / cols, cc = cell % cols;
                    for (int d = 0; d < 4; d++) {
                        int nr = cr + DR[d], nc = cc + DC[d];
                        if (nr >= 0 && nr < rows && nc >= 0 && nc < cols && grid[nr][nc] == '1') {
                            grid[nr][nc] = '0';
                            queue.add(nr * cols + nc);
                        }
                    }
                }
            }
        }
        return islands;
    }
}
```

**Why mark on enqueue?** If you mark when you *dequeue*, a cell with two land neighbours already in the queue can be added twice. Output is still correct, but the queue can blow up and the run gets measurably slower.

**Mutation:** flipping `'1'` to `'0'` is fine on LeetCode. In production code, mutating a caller's array is a surprising side effect; use a `boolean[][] visited` (or a `BitSet` of size R·C) instead.

### Recursive DFS (shorter, but know the risk)

```java
private void sink(char[][] g, int r, int c) {
    if (r < 0 || c < 0 || r >= g.length || c >= g[0].length || g[r][c] != '1') return;
    g[r][c] = '0';
    sink(g, r + 1, c); sink(g, r - 1, c); sink(g, r, c + 1); sink(g, r, c - 1);
}
```

A snake-shaped island in a 300 × 300 grid can drive recursion depth toward 90,000 frames. The default thread stack on 64-bit HotSpot is around 1 MB (`-Xss`), which typically holds on the order of 10,000 to 20,000 simple frames, so this can throw `StackOverflowError`. Mention it; it is a senior-level signal.

### Union-Find

```java
class UnionFind {
    private final int[] parent, rank;
    private int components;

    UnionFind(int n) {
        parent = new int[n];
        rank = new int[n];
        for (int i = 0; i < n; i++) parent[i] = i;
    }
    void addComponent() { components++; }
    int find(int x) {
        while (parent[x] != x) {
            parent[x] = parent[parent[x]];   // path halving
            x = parent[x];
        }
        return x;
    }
    void union(int a, int b) {
        int ra = find(a), rb = find(b);
        if (ra == rb) return;
        if (rank[ra] < rank[rb]) { int t = ra; ra = rb; rb = t; }
        parent[rb] = ra;
        if (rank[ra] == rank[rb]) rank[ra]++;
        components--;                        // two islands merged into one
    }
    int count() { return components; }
}
```

For the static problem: create a component per land cell, then union each land cell with its right and down land neighbours (that covers every edge once). The answer is `count()`.

## Dry run

```
1 1 0 0
1 0 0 1
0 0 1 1
```

| Scan hits | Action | Count | Cells sunk |
|---|---|---|---|
| (0,0) | new island, BFS reaches (0,1), (1,0) | 1 | 3 |
| (0,1), (1,0) | already water | 1 | |
| (1,3) | new island, BFS reaches (2,3), then (2,2) | 2 | 3 |
| rest | water | 2 | |

Answer: **2**.

## Complexity

- **Time:** O(R·C). Each cell is examined by the outer scan once and enqueued at most once; each dequeue checks 4 neighbours.
- **Space:** O(R·C) worst case for the queue or visited array. For BFS on a grid the frontier is usually proportional to the diagonal length, so practically closer to O(min(R, C)) to O(R + C), but quote O(R·C) as the safe bound.

## Edge cases

- Empty grid or zero columns: return 0 (guard `grid[0].length`).
- All water: 0. All land: 1, and this is the recursion-depth killer for DFS.
- Single row or column.
- Diagonal-only touching cells are **separate** islands under 4-connectivity; confirm with the interviewer whether 8-connectivity is intended.
- Jagged arrays: LeetCode guarantees rectangular, production input may not.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| Max Area of Island (LC 695) | Return BFS size per component, track max |
| Number of Islands II (LC 305) | Cells become land online: Union-Find, O(α) per addition |
| Number of Distinct Islands (LC 694) | Canonical shape signature (relative coordinates or path string) in a `HashSet` |
| Surrounded Regions (LC 130) | Flood-fill from the border first, flip the rest |
| Rotting Oranges (LC 994) | Multi-source BFS, count levels |
| Pacific Atlantic Water Flow (LC 417) | Reverse BFS from both oceans |
| Making a Large Island (LC 827) | Label components, then try flipping each water cell |

## Common follow-ups

- **"Grid is too big for memory?"** Process it in row strips. Union-Find over a strip plus a boundary row is enough: keep component labels for the last row only, merge with the next strip, count components that close off. This is the classic two-pass connected-component labeling used in image processing.
- **"Can you parallelize?"** Partition into tiles, label each tile independently, then union labels across tile borders. Union-Find makes the merge step natural.
- **"BFS or DFS?"** Same complexity; BFS is iterative by nature and safe in Java. Choose DFS only with an explicit stack.

## How to talk through it in the interview

1. Clarify 4- vs 8-connectivity and whether you may mutate the grid.
2. Say "this is counting connected components in an implicit graph".
3. Code BFS, highlighting mark-on-enqueue and the bounds check order.
4. Dry-run a small grid, state O(R·C).
5. Proactively mention the DFS stack risk and Union-Find for the dynamic follow-up.

## Pitfalls

- Marking on dequeue, causing duplicate enqueues.
- Bounds checks after the array access, causing `ArrayIndexOutOfBoundsException`.
- Comparing with the integer `1` instead of the char `'1'`.
- Recursive DFS on large grids in Java.
- Forgetting to decrement the component count only when two *different* roots merge in Union-Find.
