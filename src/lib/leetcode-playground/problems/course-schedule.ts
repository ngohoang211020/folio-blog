import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-course-schedule",
  className: "Solution",
  starter: `class Solution {
    public boolean canFinish(int numCourses, int[][] prerequisites) {
        // TODO: return true if all courses can be finished (no cycle)
        return false;
    }
}
`,
  solution: `class Solution {
    public boolean canFinish(int numCourses, int[][] prerequisites) {
        List<List<Integer>> graph = new ArrayList<>();
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        int[] indegree = new int[numCourses];
        for (int[] p : prerequisites) {
            graph.get(p[1]).add(p[0]); // b -> a: take b before a
            indegree[p[0]]++;
        }

        ArrayDeque<Integer> queue = new ArrayDeque<>();
        for (int i = 0; i < numCourses; i++) if (indegree[i] == 0) queue.add(i);

        int taken = 0;
        while (!queue.isEmpty()) {
            int course = queue.poll();
            taken++;
            for (int next : graph.get(course)) {
                if (--indegree[next] == 0) queue.add(next);
            }
        }
        return taken == numCourses;
    }
}
`,
  cases: [
    {
      input: "numCourses = 2, prerequisites = [[1,0]]",
      run: "return new Solution().canFinish(2, new int[][]{{1, 0}});",
      expected: "true",
    },
    {
      input: "numCourses = 2, prerequisites = [[1,0],[0,1]]",
      run: "return new Solution().canFinish(2, new int[][]{{1, 0}, {0, 1}});",
      expected: "false",
    },
    {
      input: "numCourses = 1, prerequisites = []",
      run: "return new Solution().canFinish(1, new int[0][]);",
      expected: "true",
    },
    {
      input: "numCourses = 3, prerequisites = [[0,0]] (self-loop)",
      run: "return new Solution().canFinish(3, new int[][]{{0, 0}});",
      expected: "false",
    },
    {
      input: "numCourses = 4, prerequisites = [[1,0],[2,0],[3,1],[3,2]] (diamond)",
      run: "return new Solution().canFinish(4, new int[][]{{1, 0}, {2, 0}, {3, 1}, {3, 2}});",
      expected: "true",
    },
    {
      input: "numCourses = 5, prerequisites = [[1,0],[2,1],[3,2],[1,3],[4,0]] (cycle 1-2-3)",
      run: "return new Solution().canFinish(5, new int[][]{{1, 0}, {2, 1}, {3, 2}, {1, 3}, {4, 0}});",
      expected: "false",
    },
    {
      input: "numCourses = 6, prerequisites = [[1,0],[3,2],[5,4],[1,0]] (disconnected, duplicate edge)",
      run: "return new Solution().canFinish(6, new int[][]{{1, 0}, {3, 2}, {5, 4}, {1, 0}});",
      expected: "true",
    },
    {
      input: "numCourses = 10000, chain 0 -> 1 -> ... -> 9999",
      run: `int n = 10000;
int[][] pre = new int[n - 1][];
for (int i = 1; i < n; i++) pre[i - 1] = new int[]{i, i - 1};
return new Solution().canFinish(n, pre);`,
      expected: "true",
      hidden: true,
    },
    {
      input: "numCourses = 10000, chain 0 -> ... -> 9999 plus edge 9999 -> 5000",
      run: `int n = 10000;
int[][] pre = new int[n][];
for (int i = 1; i < n; i++) pre[i - 1] = new int[]{i, i - 1};
pre[n - 1] = new int[]{5000, 9999};
return new Solution().canFinish(n, pre);`,
      expected: "false",
      hidden: true,
    },
  ],
  hints: [
    "Model courses as nodes and prerequisites as directed edges. When is it impossible to finish everything?",
    "You can finish all courses exactly when the graph has no cycle. Which courses can you take right away?",
    "Kahn's algorithm: count in-degrees, start a queue with in-degree 0 courses, and 'take' them one by one, decrementing neighbors. If you take all numCourses, there is no cycle.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "So each pair a, b means I must take b before a, and I just return whether all courses can be finished. Can there be duplicate pairs or a course that requires itself? Okay, a self requirement means it's impossible, and duplicates should still work.",
      noteVi: "Xác nhận chiều cạnh: [a, b] nghĩa là học b trước a.",
    },
    {
      title: "Brute force",
      say: "A naive approach is to repeatedly scan the whole list for any course whose prerequisites are all done, take it, and repeat. That's correct but it rescans everything each round, so it can be O of V times E. Let me make that idea efficient.",
      noteVi: "Brute force: quét lặp lại tìm course đủ điều kiện, chậm O(V·E).",
    },
    {
      title: "Key insight",
      say: "Courses and prerequisites form a directed graph, and I can finish everything only if that graph has no cycle. Instead of rescanning, I track an in degree for each course, which is how many prerequisites are still missing. A course is ready exactly when its in degree drops to zero.",
      noteVi: "Mấu chốt: hoàn thành được ⇔ đồ thị có hướng không có cycle; dùng in-degree.",
    },
    {
      title: "Algorithm",
      say: "This is Kahn's topological sort. I build an adjacency list from b to a and count in degrees. I put every course with in degree zero in a queue. Then I repeatedly poll a course, count it as taken, and decrement each neighbor's in degree, pushing any that hit zero. At the end I return whether taken equals the number of courses.",
      code: `while (!queue.isEmpty()) {
    int course = queue.poll();
    taken++;
    for (int next : graph.get(course)) {
        if (--indegree[next] == 0) queue.add(next);
    }
}
return taken == numCourses;`,
    },
    {
      title: "Dry run",
      say: "Take four courses where one and two need zero, and three needs both one and two. In degrees are zero, one, one, two. I start with zero, take it, and one and two drop to zero. I take one, and three drops to one. I take two, and three drops to zero. I take three, so I've taken all four and return true. If there were a cycle, those courses would never reach zero, and taken would come up short.",
      noteVi: "Chạy tay: 0 → 1, 2 → 3; taken = 4 = numCourses → true.",
    },
    {
      title: "Complexity",
      say: "Building the graph is O of V plus E, and each course and each edge is processed once in the queue loop, so the total is O of V plus E time. The adjacency list and in degree array take O of V plus E space.",
      noteVi: "Time và space đều O(V + E).",
    },
    {
      title: "Edge cases",
      say: "No prerequisites means every course is ready immediately, so it's true. A self loop gives that course an in degree that never drops to zero, so it's false. Disconnected groups are fine because I seed the queue with every zero in degree course. Duplicate pairs add the edge twice and also decrement twice, so they stay consistent.",
    },
    {
      title: "Follow-ups",
      say: "If I need the actual order, that's Course Schedule Two, and I just record courses as I poll them. An alternative is DFS with three colors, where hitting a gray node means a back edge and a cycle. In real systems this is how build tools and workflow engines resolve dependencies, or how you'd detect circular dependencies between services.",
      noteVi: "Follow-up: Course Schedule II (210) trả về thứ tự; DFS 3 màu để phát hiện cycle.",
    },
  ],
};

export default spec;
