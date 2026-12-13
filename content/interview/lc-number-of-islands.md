---
title: "LeetCode 200 — Number of Islands"
topic: coding
kind: coding
difficulty: medium
tags: [graph, bfs, dfs, union-find]
order: 60
leetcodeUrl: https://leetcode.com/problems/number-of-islands/
complexity: O(rows × cols) time and space
spokenAnswer: >-
  I treat the grid as a graph where land cells connect to adjacent land cells. I scan every cell, and when I find a land
  cell that isn't visited, I increment the island count and flood-fill the whole island with BFS or DFS, marking cells as
  visited, either by changing them to water or with a visited array if I can't mutate input. Every cell is visited a
  constant number of times, so it's O of rows times columns. I prefer BFS with an explicit queue in Java because recursive
  DFS can overflow the stack on a large grid. Union-Find is an alternative, especially for the follow-up where land is
  added dynamically.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given a 2D grid of `'1'` (land) and `'0'` (water), count islands (groups of land connected horizontally/vertically).

```java
class Solution {
    private static final int[][] DIRS = {{1,0},{-1,0},{0,1},{0,-1}};

    public int numIslands(char[][] grid) {
        int rows = grid.length, cols = grid[0].length, count = 0;
        ArrayDeque<int[]> queue = new ArrayDeque<>();
        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] != '1') continue;
                count++;
                grid[r][c] = '0';
                queue.add(new int[]{r, c});
                while (!queue.isEmpty()) {
                    int[] cur = queue.poll();
                    for (int[] d : DIRS) {
                        int nr = cur[0] + d[0], nc = cur[1] + d[1];
                        if (nr >= 0 && nr < rows && nc >= 0 && nc < cols && grid[nr][nc] == '1') {
                            grid[nr][nc] = '0';
                            queue.add(new int[]{nr, nc});
                        }
                    }
                }
            }
        }
        return count;
    }
}
```

**Complexity:** O(R·C) time, O(min(R,C)) queue worst case for BFS.

**Follow-ups:** Number of Islands II (305) → Union-Find with path compression; max area of island (695).
