---
title: "LeetCode 207 — Course Schedule (cycle detection / topological sort)"
topic: coding
kind: coding
difficulty: medium
tags: [graph, topological-sort, bfs, dfs, cycle-detection, kahn-algorithm]
order: 70
leetcodeUrl: https://leetcode.com/problems/course-schedule/
complexity: O(V + E) time and space
spokenAnswer: >-
  I model courses as nodes. Each prerequisite pair is a directed edge from the prerequisite to the course that needs
  it. You can finish all courses exactly when this graph has no cycle. A cycle means every course in it waits on
  another course in the same loop. I use Kahn's algorithm. I build an adjacency list and an in-degree array. Then I put
  every course with in-degree zero into a queue, because those have no unmet prerequisites. Again and again, I poll a
  course and count it as taken. Then I lower the in-degree of each course that depends on it, and I add any course that
  drops to zero to the queue. When the queue is empty, I compare the number taken with the number of courses. If they
  match, the graph has no cycle and I return true. Anything left with a positive in-degree is on a cycle, or after one.
  It is O of V plus E for time and space. The other option is DFS with three colors. If you meet a gray node, that is
  a back edge, and so a cycle. But in Java it can run into stack depth problems. The same algorithm returns a valid
  order for Course Schedule Two. And it is the core of build tools like Gradle, workflow engines, database migration
  ordering, and detecting circular bean dependencies.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Courses are vertices. Prerequisites are directed edges `prereq → course`. You can finish everything **if and only if the graph is a DAG** (a directed graph with no cycles). Run **Kahn's algorithm** (BFS on in-degrees): keep removing nodes with in-degree 0. If you remove all V nodes, there is no cycle. It takes O(V + E) time and space. The DFS three-color method is the standard alternative.

## Problem restatement

There are `n` courses, numbered `0` to `n - 1`. You get a list of pairs `[a, b]`. Each pair means you must finish course `b` before course `a`. Decide whether you can finish every course.

Examples: `n = 2`, `[[1, 0]]` is possible (take 0, then 1). `n = 2`, `[[1, 0], [0, 1]]` is impossible, because each one needs the other.

## Brute force to optimal

| Approach | Idea | Time | Notes |
|---|---|---|---|
| Brute force simulation | Scan all courses again and again, take any whose prerequisites are all taken, stop when nothing changes | O(V · (V + E)) | Correct but slow; it is really a naive Kahn |
| DFS from every node, no memo | From each node, run a DFS and see if you get back to it | O(V · (V + E)) | Does the same work many times |
| **Kahn's algorithm** | Queue of in-degree 0 nodes | O(V + E) | Iterative, and gives you an order too |
| **DFS three colors** | White/gray/black, hitting gray = back edge | O(V + E) | Recursive and elegant, but watch the stack depth |

## Intuition

Every DAG has at least one node with no incoming edges. That is a course with no prerequisites. Take it, and delete its outgoing edges. What is left is a smaller DAG, which again has such a node. Repeat until it is empty. Now say at some point nodes remain, but none has in-degree 0. Then every remaining node has an incoming edge from another remaining node. If you follow those edges backwards, you must visit some node twice. That is a cycle.

```mermaid
flowchart LR
    C0["0 (in=0)"] --> C1["1 (in=1)"]
    C0 --> C2["2 (in=1)"]
    C1 --> C3["3 (in=2)"]
    C2 --> C3
    C4["4 (in=1)"] --> C5["5 (in=1)"]
    C5 --> C4
```

Here, 0, 1, 2, and 3 get processed in Kahn order. But 4 and 5 never reach in-degree 0, so the answer is false.

## Java solution (Kahn's algorithm)

```java
import java.util.*;

class Solution {
    public boolean canFinish(int numCourses, int[][] prerequisites) {
        // Adjacency list: prereq -> courses that depend on it
        List<List<Integer>> graph = new ArrayList<>(numCourses);
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        int[] indegree = new int[numCourses];

        for (int[] p : prerequisites) {
            int course = p[0], prereq = p[1];
            graph.get(prereq).add(course);
            indegree[course]++;
        }

        Deque<Integer> queue = new ArrayDeque<>();
        for (int i = 0; i < numCourses; i++) {
            if (indegree[i] == 0) queue.offer(i);   // no unmet prerequisites
        }

        int taken = 0;
        while (!queue.isEmpty()) {
            int course = queue.poll();
            taken++;
            for (int next : graph.get(course)) {
                if (--indegree[next] == 0) queue.offer(next);
            }
        }
        return taken == numCourses;                 // leftovers are on or behind a cycle
    }
}
```

## Java solution (DFS, three colors)

```java
import java.util.*;

class Solution {
    private static final int WHITE = 0, GRAY = 1, BLACK = 2;

    public boolean canFinish(int numCourses, int[][] prerequisites) {
        List<List<Integer>> graph = new ArrayList<>(numCourses);
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        for (int[] p : prerequisites) graph.get(p[1]).add(p[0]);

        int[] color = new int[numCourses];
        for (int i = 0; i < numCourses; i++) {
            if (color[i] == WHITE && hasCycle(i, graph, color)) return false;
        }
        return true;
    }

    private boolean hasCycle(int u, List<List<Integer>> graph, int[] color) {
        color[u] = GRAY;                       // on the current DFS path
        for (int v : graph.get(u)) {
            if (color[v] == GRAY) return true; // back edge -> cycle
            if (color[v] == WHITE && hasCycle(v, graph, color)) return true;
        }
        color[u] = BLACK;                      // fully explored, known safe
        return false;
    }
}
```

The key detail is the difference between **gray** (on the current recursion path) and **black** (finished). A plain boolean `visited` cannot tell two cases apart. One is a back edge (a cycle). The other is a cross edge into a subtree that is already finished (no cycle). So it reports false cycles on diamond shapes like `0→1, 0→2, 1→3, 2→3`.

## Dry run (Kahn)

`n = 4`, prerequisites `[[1,0],[2,0],[3,1],[3,2]]`. Edges: 0→1, 0→2, 1→3, 2→3. In-degrees: `[0,1,1,2]`.

| Step | Polled | taken | In-degree updates | Queue after |
|---|---|---|---|---|
| init | | 0 | | [0] |
| 1 | 0 | 1 | 1: 1→0, 2: 1→0 | [1, 2] |
| 2 | 1 | 2 | 3: 2→1 | [2] |
| 3 | 2 | 3 | 3: 1→0 | [3] |
| 4 | 3 | 4 | none | [] |

`taken == 4`, so return true. The polling order `0, 1, 2, 3` is also a valid topological order.

## Complexity

- **Time:** O(V + E). Building the graph is O(E). The first scan is O(V). And each edge is relaxed exactly once.
- **Space:** O(V + E) for the adjacency list. Add O(V) for the in-degree array and the queue (or the color array and recursion stack for DFS).

## Edge cases

- No prerequisites: every in-degree is 0, so return true.
- Self loop `[a, a]`: in Kahn, the in-degree of a never reaches 0. In DFS, a is gray when you visit it again. Both correctly give false.
- Duplicate edges: Kahn still works. Each duplicate adds one to the in-degree and later takes one away.
- Disconnected components: both methods handle them. Kahn seeds all nodes with in-degree zero. DFS loops over all start nodes.
- Deep chains (`0→1→2→…→99999`): recursive DFS may overflow the Java stack. Kahn is iterative, so it is safe.

## Variants and follow-ups

| Problem | What changes |
|---|---|
| 210 Course Schedule II | Record polled nodes in an order array; return it if it is complete, else an empty array |
| 269 Alien Dictionary | Build edges from the first different chars of neighboring words, then topo sort |
| 1136 Parallel Courses | BFS level by level; the number of levels is the minimum number of semesters |
| 802 Find Eventual Safe States | Reverse the graph + Kahn, or DFS colors |
| Lexicographically smallest order | Replace the queue with a `PriorityQueue` (O(V log V + E)) |

## Common follow-ups

- **"Return the cycle itself."** Use DFS and keep a parent array. When you hit a gray node, walk the parents back from the current node to that gray node.
- **"Which courses can be taken in parallel?"** Run Kahn level by level (size snapshot). Each level is a semester. This is the critical path idea from project scheduling.
- **"What if the graph is huge and changes over time?"** There are incremental topological ordering algorithms. But in practice you usually re-run Kahn on each change, because O(V + E) is cheap until you reach millions of edges.

## Production story

We had a data platform where nightly jobs declared their upstream dependencies in YAML. The scheduler loaded them into an in-memory graph. One day, someone added a dependency that created a cycle through three jobs. The old scheduler used a naive recursive resolver. It recursed until a `StackOverflowError` took down the whole scheduler process at 2 a.m. The fix was to validate the graph at deploy time with Kahn's algorithm. If `taken < jobCount`, the CI check failed and printed the jobs with remaining in-degree. Then it ran a DFS on just those nodes to print the exact cycle. Spring does a similar check at startup, when it reports a circular reference between beans with constructor injection. Gradle and Maven do it to order tasks and modules.

## How to talk through it in the interview

1. Translate it to graph terms: "this is cycle detection in a directed graph".
2. State the edge direction clearly (prereq to course). Getting it backwards is a common bug, even though either direction works for pure cycle detection.
3. Choose Kahn, and explain that it is iterative and gives you an order for free.
4. Code it. Dry run on a small DAG, then on a two-node cycle.
5. Mention the three-color DFS, and why a plain visited set is wrong.
6. Link it to real systems: build tools, migrations, job schedulers.

## Pitfalls

- Using a single visited boolean in DFS, and reporting cycles on diamond-shaped DAGs.
- Forgetting to seed the queue with **all** nodes with in-degree zero, so you miss disconnected parts.
- Building `List<Integer>[]` with raw generic arrays and fighting compiler warnings. `List<List<Integer>>` is cleaner.
- Recursion depth on long chains in Java.
- Mixing up `p[0]` and `p[1]` when you later need the real order (Course Schedule II).
