---
title: "Algorithms & LeetCode Patterns (Part 3): Graph BFS, DFS, Topo Sort, Dijkstra & MST"
excerpt: "Unweighted shortest paths with BFS, grid DFS, Kahn's topological sort for DAG dependencies, Dijkstra for weighted paths, and Kruskal's MST."
category: "algorithms"
tags:
  - graph-algorithms
  - bfs
  - dfs
  - dijkstra
  - topological-sort
  - leetcode
status: "published"
series: "Algorithms & LeetCode Patterns"
part: 3
createdAt: "2026-12-03T02:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Use BFS for shortest paths when edges have no weights. Use DFS for connectivity and cycle checks. Use Kahn's algorithm to schedule tasks in a DAG. Use Dijkstra ($O((V+E)\log V)$) when edge weights are zero or positive.

## Selecting the Right Graph Algorithm

Here is a quick guide. Find your goal on the left, then read across.

| Problem Goal | Algorithm | Complexity | Core Condition |
| :--- | :--- | :--- | :--- |
| **Connected components / Grid islands** | DFS or BFS | $O(V + E)$ | In BFS, mark a node `visited` when you **enqueue** it |
| **Shortest path (unweighted)** | BFS | $O(V + E)$ | Going level by level gives you the fewest hops |
| **Dependency order (DAG)** | Kahn's Topological Sort | $O(V + E)$ | Add nodes with `inDegree == 0` to the queue; it also finds cycles |
| **Shortest path (weighted >= 0)** | Dijkstra (Min-Heap) | $O((V + E)\log V)$ | **Breaks with negative edges** (use Bellman-Ford there) |
| **Minimum Spanning Tree (MST)** | Kruskal's (Sort + DSU) | $O(E \log E)$ | Connects all nodes with the smallest total edge weight |

```mermaid
flowchart LR
    Start["Graph Shortest Path?"] --> Weighted{"Edge Weights?"}
    Weighted -- "All Equal (Unweighted)" --> BFS["BFS Queue O(V + E)"]
    Weighted -- "Non-Negative Weights" --> Dijk["Dijkstra Min-Heap O((V+E) log V)"]
    Weighted -- "Negative Weights Allowed" --> BF["Bellman-Ford O(V * E)"]
```

## Practical Java Pattern: Kahn's Topological Sort (Course Schedule)

```java
public boolean canFinishCourses(int n, int[][] prerequisites) {
    List<List<Integer>> adj = new ArrayList<>();
    for (int i = 0; i < n; i++) adj.add(new ArrayList<>());
    int[] inDegree = new int[n];

    for (int[] edge : prerequisites) {
        adj.get(edge[1]).add(edge[0]);
        inDegree[edge[0]]++;
    }

    Queue<Integer> q = new ArrayDeque<>();
    for (int i = 0; i < n; i++) if (inDegree[i] == 0) q.offer(i);

    int visited = 0;
    while (!q.isEmpty()) {
        int u = q.poll();
        visited++;
        for (int v : adj.get(u)) {
            if (--inDegree[v] == 0) q.offer(v);
        }
    }
    return visited == n; // false => cycle exists
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** In BFS, mark a node visited when you *enqueue* it, not when you *pop* it. If you wait until pop, the same node goes into the queue many times. On big inputs, this gives you Time Limit Exceeded (TLE).
- **LeetCode / NeetCode Classics to practice:** *Number of Islands*, *Rotting Oranges*, *Course Schedule I & II*, *Word Ladder*, *Network Delay Time*, *Min Cost to Connect All Points*.

## Recommended Sources

- [GeeksforGeeks — Graph Algorithms](https://www.geeksforgeeks.org/graph-data-structure-and-algorithms/)
- [LeetCode — Graph Patterns](https://leetcode.com/tag/topological-sort/)
