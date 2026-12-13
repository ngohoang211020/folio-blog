import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-number-of-islands",
  className: "Solution",
  starter: `class Solution {
    public int numIslands(char[][] grid) {
        // TODO: count groups of '1' connected horizontally or vertically
        return 0;
    }
}
`,
  solution: `class Solution {
    private static final int[][] DIRS = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};

    public int numIslands(char[][] grid) {
        if (grid.length == 0) return 0;
        int rows = grid.length, cols = grid[0].length, count = 0;
        ArrayDeque<int[]> queue = new ArrayDeque<>();
        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] != '1') continue;
                count++;
                grid[r][c] = '0'; // mark visited when enqueued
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
`,
  cases: [
    {
      input: `grid = [["1","1","1","1","0"],["1","1","0","1","0"],["1","1","0","0","0"],["0","0","0","0","0"]]`,
      run: `return new Solution().numIslands(H.grid("11110", "11010", "11000", "00000"));`,
      expected: "1",
    },
    {
      input: `grid = [["1","1","0","0","0"],["1","1","0","0","0"],["0","0","1","0","0"],["0","0","0","1","1"]]`,
      run: `return new Solution().numIslands(H.grid("11000", "11000", "00100", "00011"));`,
      expected: "3",
    },
    {
      input: `grid = [["0"]]`,
      run: `return new Solution().numIslands(H.grid("0"));`,
      expected: "0",
    },
    {
      input: `grid = [["1"]]`,
      run: `return new Solution().numIslands(H.grid("1"));`,
      expected: "1",
    },
    {
      input: `grid = [["1","0","1"],["0","1","0"],["1","0","1"]] (diagonals do not connect)`,
      run: `return new Solution().numIslands(H.grid("101", "010", "101"));`,
      expected: "5",
    },
    {
      input: `grid = [["1","1","1"],["0","1","0"],["1","1","1"]]`,
      run: `return new Solution().numIslands(H.grid("111", "010", "111"));`,
      expected: "1",
    },
    {
      input: `grid = [["1","0","1","1","0","1","1"]] (single row)`,
      run: `return new Solution().numIslands(H.grid("1011011"));`,
      expected: "3",
    },
    {
      input: `grid = 100 x 100 checkerboard (large)`,
      run: `char[][] g = new char[100][100];
for (int r = 0; r < 100; r++)
    for (int c = 0; c < 100; c++) g[r][c] = (r + c) % 2 == 0 ? '1' : '0';
return new Solution().numIslands(g);`,
      expected: "5000",
      hidden: true,
    },
    {
      input: `grid = 150 x 150 snake: every even row is land, odd rows connect at alternating ends`,
      run: `int n = 150;
char[][] g = new char[n][n];
for (int r = 0; r < n; r++) {
    Arrays.fill(g[r], '0');
    if (r % 2 == 0) Arrays.fill(g[r], '1');
    else if (r % 4 == 1) g[r][n - 1] = '1';
    else g[r][0] = '1';
}
return new Solution().numIslands(g);`,
      expected: "1",
      hidden: true,
    },
  ],
  hints: [
    "Think of the grid as a graph: each land cell is a node, connected to adjacent land cells. What are you really counting?",
    "Scan every cell. When you hit unvisited land, that's a new island; then visit every cell of that island so you never count it again.",
    "Flood-fill with BFS (or DFS) and mark cells as visited by setting them to '0' as you enqueue them.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "So a one is land and a zero is water, and land connects only up, down, left, and right, not diagonally. I need to count connected groups of land. Is it okay to modify the input grid? If not, I'll use a separate visited array.",
      noteVi: "Hỏi: chỉ 4 hướng, không tính đường chéo; có được sửa grid không.",
    },
    {
      title: "Brute force",
      say: "A naive idea is to check each land cell and ask whether it touches any earlier island, but merging islands that way gets messy fast. It's cleaner to see this as counting connected components in a graph.",
      noteVi: "Đây là bài đếm connected components trên đồ thị dạng lưới.",
    },
    {
      title: "Key insight",
      say: "Every time my scan hits a land cell that I haven't visited yet, it must belong to a brand new island. If I immediately flood fill that whole island and mark it visited, I'll never count it twice. So the answer is just the number of times I start a flood fill.",
      noteVi: "Mấu chốt: số lần bắt đầu flood fill = số đảo.",
    },
    {
      title: "Algorithm",
      say: "I loop over every cell. When I find a one, I increment the count, set it to zero, and push it into a queue. Then I run breadth first search: poll a cell, look at its four neighbors, and for any neighbor that is in bounds and still land, I set it to zero and push it. I mark cells when I push them, not when I poll them, so nothing gets enqueued twice.",
      code: `for (int[] d : DIRS) {
    int nr = cur[0] + d[0], nc = cur[1] + d[1];
    if (nr >= 0 && nr < rows && nc >= 0 && nc < cols && grid[nr][nc] == '1') {
        grid[nr][nc] = '0';
        queue.add(new int[]{nr, nc});
    }
}`,
    },
    {
      title: "Dry run",
      say: "Take the second example. At the top left I find land, count becomes one, and BFS sinks the two by two block. Scanning on, the next land is the single cell in the middle, count becomes two, and it sinks on its own. Finally the pair at the bottom right gives count three. Everything else is water, so the answer is three.",
      noteVi: "Chạy tay ví dụ 2: khối 2x2 → ô giữa → cặp góc dưới phải = 3 đảo.",
    },
    {
      title: "Complexity",
      say: "Each cell is scanned once and enqueued at most once, so it's O of rows times columns time. The queue for BFS stays around O of the minimum of rows and columns in practice, and at worst it's O of rows times columns.",
      noteVi: "Time O(R·C); space queue tối đa O(R·C), thường ~O(min(R,C)).",
    },
    {
      title: "Edge cases",
      say: "An empty grid or an all water grid returns zero. A grid that's all land returns one. Diagonal neighbors don't connect, so a checkerboard pattern counts every land cell separately. I chose BFS with an explicit queue because recursive DFS on a big, all land grid can overflow the Java stack.",
    },
    {
      title: "Follow-ups",
      say: "If I can't modify the input, I use a boolean visited array. If land is added one cell at a time and I need the count after each addition, that's Number of Islands Two, and I'd use union find with path compression. A close variant is max area of island, where I count cells during each flood fill.",
      noteVi: "Follow-up: không sửa input → visited[]; Islands II (305) → Union-Find; Max Area (695).",
    },
  ],
};

export default spec;
