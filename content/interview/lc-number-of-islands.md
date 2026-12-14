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
  I'd model the grid as a hidden graph. Every land cell is a node. It has an edge to each land cell directly up, down,
  left or right. An island is then just a connected component. So the question becomes how many components there are. I
  scan the grid row by row. When I hit a land cell I have not visited, it must be the first cell of a new island. So I
  add one to the count. Then I flood fill the whole island and mark every reachable land cell as visited, so I never
  count it again. To mark a cell, I either flip it to water, if I may change the input, or I keep a boolean visited
  grid. Each cell goes into the queue at most once and checks four neighbors. So the time is O of rows times columns. In
  Java I prefer BFS with an ArrayDeque over recursive DFS. A 300 by 300 grid that is all land means a recursion depth of
  about ninety thousand, and that can blow the default thread stack. I also mark cells when I add them to the queue, not
  when I take them out. That stops the same cell from being added many times. If the follow up is land being added one
  cell at a time, I'd switch to Union Find with path compression and union by rank. Then each addition is nearly
  constant time instead of a full rescan.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

An island is a **connected component** in a hidden grid graph, where each cell links to its 4 neighbors. Scan every cell. Each time you find unvisited land, count one island and **flood-fill** it (with BFS, DFS, or Union-Find). That way, none of its cells get counted again. Time is O(R·C). In Java, prefer iterative BFS, because recursive DFS can throw `StackOverflowError` on large all-land grids. For the online version, where cells turn into land over time, use Union-Find.

## Problem in my own words

You get a 2D grid of characters. `'1'` is land and `'0'` is water. Land cells that touch horizontally or vertically (not diagonally) belong to the same island. Water surrounds the grid. Return the number of islands. The grid can be up to about 300 × 300.

## Brute force → optimal

There is no real brute force here that is worth talking about. The naive idea is "for each land cell, check if it connects to an island you already counted". Done properly, that *is* graph traversal. So the real choice is which traversal to use:

| Approach | Time | Extra space | Mutates input? | Notes |
|---|---|---|---|---|
| Recursive DFS | O(R·C) | O(R·C) call stack worst case | Optional | Shortest code, risk of stack overflow |
| **Iterative BFS** | O(R·C) | O(min(R, C)) queue typically, O(R·C) bound | Optional | Safe default in Java |
| Iterative DFS (explicit stack) | O(R·C) | O(R·C) worst | Optional | Same safety as BFS |
| Union-Find | O(R·C · α(R·C)) | O(R·C) parent array | No | Best when cells are added over time |

## Intuition

Think of painting. You sweep the map left to right, top to bottom. The first time your brush touches unpainted land, you know it's a new island. So you add one to the counter and paint *everything you can reach from there*. Later, the sweep reaches other cells of that same island. They are already painted, so you skip them. The number of times you started painting is the number of islands.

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

**Why mark on enqueue?** Say you mark when you *dequeue* instead. Then a cell with two land neighbors already in the queue can be added twice. The answer is still correct. But the queue can grow a lot, and the run gets clearly slower.

**Mutation:** flipping `'1'` to `'0'` is fine on LeetCode. In production code, changing the caller's array is a surprising side effect. Use a `boolean[][] visited` (or a `BitSet` of size R·C) instead.

### Recursive DFS (shorter, but know the risk)

```java
private void sink(char[][] g, int r, int c) {
    if (r < 0 || c < 0 || r >= g.length || c >= g[0].length || g[r][c] != '1') return;
    g[r][c] = '0';
    sink(g, r + 1, c); sink(g, r - 1, c); sink(g, r, c + 1); sink(g, r, c - 1);
}
```

Picture a snake-shaped island in a 300 × 300 grid. It can push the recursion depth toward 90,000 frames. The default thread stack on 64-bit HotSpot is about 1 MB (`-Xss`). That usually holds somewhere around 10,000 to 20,000 simple frames. So this can throw `StackOverflowError`. Mention it. It shows senior-level thinking.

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

For the static problem, create one component per land cell. Then union each land cell with its right and down land neighbors. That covers every edge once. The answer is `count()`.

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

- **Time:** O(R·C). The outer scan looks at each cell once. Each cell is enqueued at most once. Each dequeue checks 4 neighbors.
- **Space:** O(R·C) in the worst case, for the queue or the visited array. For BFS on a grid, the frontier is usually about as long as the diagonal. So in practice it is closer to O(min(R, C)) to O(R + C). Still, quote O(R·C) as the safe bound.

## Edge cases

- Empty grid or zero columns: return 0 (guard `grid[0].length`).
- All water: 0. All land: 1. All land is also the case that kills DFS with deep recursion.
- A single row or a single column.
- Cells that touch only diagonally are **separate** islands under 4-connectivity. Ask the interviewer if they meant 8-connectivity.
- Jagged arrays: LeetCode promises a rectangle, but production input may not.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| Max Area of Island (LC 695) | Return the BFS size of each component, track the max |
| Number of Islands II (LC 305) | Cells become land online: Union-Find, O(α) per addition |
| Number of Distinct Islands (LC 694) | Store a canonical shape signature (relative coordinates or path string) in a `HashSet` |
| Surrounded Regions (LC 130) | Flood-fill from the border first, then flip the rest |
| Rotting Oranges (LC 994) | Multi-source BFS, count the levels |
| Pacific Atlantic Water Flow (LC 417) | Reverse BFS from both oceans |
| Making a Large Island (LC 827) | Label components, then try flipping each water cell |

## Common follow-ups

- **"The grid is too big for memory?"** Process it in strips of rows. Union-Find over one strip plus a boundary row is enough. Keep component labels only for the last row. Merge with the next strip, and count the components that close off. This is the classic two-pass connected-component labeling from image processing.
- **"Can you parallelize?"** Split the grid into tiles. Label each tile on its own. Then union the labels across tile borders. Union-Find makes this merge step easy.
- **"BFS or DFS?"** Both have the same complexity. BFS is iterative by nature, so it is safe in Java. Pick DFS only with an explicit stack.

## How to talk through it in the interview

1. Ask about 4- vs 8-connectivity, and whether you may change the grid.
2. Say "this is counting connected components in a hidden graph".
3. Code BFS. Point out mark-on-enqueue and the order of the bounds checks.
4. Dry-run a small grid and state O(R·C).
5. Bring up the DFS stack risk on your own, plus Union-Find for the dynamic follow-up.

## Pitfalls

- Marking on dequeue, which causes duplicate enqueues.
- Doing bounds checks after the array access, which causes `ArrayIndexOutOfBoundsException`.
- Comparing with the integer `1` instead of the char `'1'`.
- Using recursive DFS on large grids in Java.
- In Union-Find, forgetting to decrement the component count only when two *different* roots merge.
