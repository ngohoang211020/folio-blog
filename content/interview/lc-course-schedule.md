---
title: "LeetCode 207 — Course Schedule (cycle detection / topological sort)"
topic: coding
kind: coding
difficulty: medium
tags: [graph, topological-sort, bfs]
order: 70
leetcodeUrl: https://leetcode.com/problems/course-schedule/
complexity: O(V + E) time and space
spokenAnswer: >-
  Courses and prerequisites form a directed graph, and I can finish all courses only if the graph has no cycle. I use
  Kahn's algorithm: build an adjacency list and an in-degree count for each course, put all courses with in-degree zero in
  a queue, and repeatedly take one, count it as taken, and decrement the in-degree of its neighbors, adding any that drop to
  zero. If at the end I've taken all courses, there's no cycle. It's O of V plus E. The same algorithm gives a valid order,
  which is Course Schedule Two, and it's exactly how build tools or workflow engines resolve task dependencies, or how
  you'd detect circular dependencies between Spring beans or microservices.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
There are `numCourses` courses labeled `0..n-1` and pairs `[a, b]` meaning you must take `b` before `a`. Return whether you can finish all courses.

```java
class Solution {
    public boolean canFinish(int numCourses, int[][] prerequisites) {
        List<List<Integer>> graph = new ArrayList<>();
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        int[] indegree = new int[numCourses];
        for (int[] p : prerequisites) {
            graph.get(p[1]).add(p[0]);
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
```

**Complexity:** O(V + E).

**Alternative:** DFS with 3 colors (white/gray/black) — a gray→gray edge is a cycle.
