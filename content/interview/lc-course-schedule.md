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
  I model courses as nodes and each prerequisite pair as a directed edge from the prerequisite to the course that needs
  it. All courses can be finished exactly when this graph has no cycle, because a cycle means every course in it waits
  on another one in the same loop. I use Kahn's algorithm. I build an adjacency list and an in-degree array, then put
  every course with in-degree zero into a queue, since those have no unmet prerequisites. I repeatedly poll a course,
  count it as taken, and decrement the in-degree of each course that depends on it, enqueuing any that drop to zero.
  When the queue empties, if the number taken equals the number of courses, the graph is acyclic and I return true.
  Anything left with a positive in-degree is on a cycle or downstream of one. It is O of V plus E time and space. The
  alternative is DFS with three colors, where meeting a gray node means a back edge and therefore a cycle, but it can
  hit stack depth issues in Java. The same algorithm returns a valid order for Course Schedule Two, and it is the core
  of build tools like Gradle, workflow engines, database migration ordering and detecting circular bean dependencies.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Courses are vertices, prerequisites are directed edges `prereq → course`. You can finish everything **iff the graph is a DAG**. Run **Kahn's algorithm** (BFS on in-degrees): repeatedly remove nodes with in-degree 0. If you remove all V nodes, there is no cycle. O(V + E) time and space. The DFS three-color method is the standard alternative.

## Problem restatement

There are `n` courses numbered `0` to `n - 1`. You get a list of pairs `[a, b]`, each meaning course `b` must be completed before course `a`. Decide whether it is possible to complete every course.

Examples: `n = 2`, `[[1, 0]]` is possible (take 0, then 1). `n = 2`, `[[1, 0], [0, 1]]` is impossible, since each needs the other.

## Brute force to optimal

| Approach | Idea | Time | Notes |
|---|---|---|---|
| Brute force simulation | Repeatedly scan all courses, take any whose prerequisites are all taken, until no progress | O(V · (V + E)) | Correct but slow; it is actually a naive Kahn |
| DFS from every node, no memo | For each node, DFS and see if you get back to it | O(V · (V + E)) | Redoes work |
| **Kahn's algorithm** | Queue of in-degree 0 nodes | O(V + E) | Iterative, also yields an order |
| **DFS three colors** | White/gray/black, gray hit = back edge | O(V + E) | Recursive, elegant, stack depth concern |

## Intuition

In any DAG there is at least one node with no incoming edges, a course with no prerequisites. Taking it and deleting its outgoing edges leaves a smaller DAG, which again has such a node. Repeat until empty. If at some point no node has in-degree 0 but nodes remain, every remaining node has an incoming edge from another remaining node, and following those edges backwards must eventually revisit a node: that is a cycle.

```mermaid
flowchart LR
    C0["0 (in=0)"] --> C1["1 (in=1)"]
    C0 --> C2["2 (in=1)"]
    C1 --> C3["3 (in=2)"]
    C2 --> C3
    C4["4 (in=1)"] --> C5["5 (in=1)"]
    C5 --> C4
```

Here 0, 1, 2 and 3 get processed in Kahn order; 4 and 5 never reach in-degree 0, so the answer is false.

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

The key subtlety is the difference between **gray** (on the current recursion path) and **black** (finished). A plain boolean `visited` cannot tell a back edge (cycle) from a cross edge into an already finished subtree (no cycle), so it gives false positives on diamond shapes like `0→1, 0→2, 1→3, 2→3`.

## Dry run (Kahn)

`n = 4`, prerequisites `[[1,0],[2,0],[3,1],[3,2]]`. Edges: 0→1, 0→2, 1→3, 2→3. In-degrees: `[0,1,1,2]`.

| Step | Polled | taken | In-degree updates | Queue after |
|---|---|---|---|---|
| init | | 0 | | [0] |
| 1 | 0 | 1 | 1: 1→0, 2: 1→0 | [1, 2] |
| 2 | 1 | 2 | 3: 2→1 | [2] |
| 3 | 2 | 3 | 3: 1→0 | [3] |
| 4 | 3 | 4 | none | [] |

`taken == 4`, return true. The polling order `0, 1, 2, 3` is also a valid topological order.

## Complexity

- **Time:** O(V + E). Building the graph is O(E), initial scan O(V), and each edge is relaxed exactly once.
- **Space:** O(V + E) for the adjacency list, plus O(V) for in-degree and queue (or color array and recursion stack for DFS).

## Edge cases

- No prerequisites: every in-degree is 0, return true.
- Self loop `[a, a]`: in-degree of a never reaches 0 (Kahn) or a is gray when revisited (DFS), correctly false.
- Duplicate edges: Kahn still works because each duplicate both increments and later decrements the in-degree.
- Disconnected components: both methods handle them, Kahn by seeding all zero in-degree nodes, DFS by looping over all start nodes.
- Deep chains (`0→1→2→…→99999`): recursive DFS may overflow the Java stack; Kahn is iterative and safe.

## Variants and follow-ups

| Problem | What changes |
|---|---|
| 210 Course Schedule II | Record polled nodes into an order array; return it if complete, else empty |
| 269 Alien Dictionary | Build edges from first differing chars of adjacent words, then topo sort |
| 1136 Parallel Courses | BFS level by level; the number of levels is the minimum number of semesters |
| 802 Find Eventual Safe States | Reverse graph + Kahn, or DFS colors |
| Lexicographically smallest order | Replace the queue with a `PriorityQueue` (O(V log V + E)) |

## Common follow-ups

- **"Return the cycle itself."** Use DFS; keep a parent array, and when you hit a gray node, walk parents back from the current node to that gray node.
- **"Which courses can be taken in parallel?"** Process Kahn level by level (size snapshot); each level is a semester. This is the critical path idea from project scheduling.
- **"What if the graph is huge and changes over time?"** Incremental topological ordering algorithms exist, but in practice you usually re-run Kahn on change because O(V + E) is cheap until millions of edges.

## Production story

We had a data platform where nightly jobs declared upstream dependencies in YAML, and the scheduler loaded them into an in-memory graph. One day someone added a dependency that created a cycle through three jobs, and the old scheduler, which used a naive recursive resolver, recursed until a `StackOverflowError` took down the whole scheduler process at 2 a.m. The fix was to validate the graph at deploy time using Kahn's algorithm: if `taken < jobCount`, the CI check failed and printed the jobs with remaining in-degree, then ran a DFS on just those nodes to print the exact cycle. Spring does a similar check at startup when it reports a circular reference between beans with constructor injection, and Gradle and Maven do it to order tasks and modules.

## How to talk through it in the interview

1. Translate to graph terms: "this is cycle detection in a directed graph".
2. State the edge direction explicitly (prereq to course) since getting it backwards is a common bug, although for pure cycle detection either direction works.
3. Choose Kahn, explaining why it is iterative and gives an order for free.
4. Code, dry run on a small DAG, then on a two-node cycle.
5. Mention the three-color DFS and why a plain visited set is wrong.
6. Link to real systems: build tools, migrations, job schedulers.

## Pitfalls

- Using a single visited boolean in DFS and reporting cycles on diamond-shaped DAGs.
- Forgetting to seed the queue with **all** zero in-degree nodes, missing disconnected parts.
- Building `List<Integer>[]` with raw generic arrays and fighting compiler warnings; `List<List<Integer>>` is cleaner.
- Recursion depth on long chains in Java.
- Mixing up `p[0]` and `p[1]` when you later need the actual order (Course Schedule II).
