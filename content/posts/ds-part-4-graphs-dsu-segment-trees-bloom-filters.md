---
title: "Data Structures Mastery (Part 4): Graphs, DSU, Segment Trees & Bloom Filters"
excerpt: "Graph representations, Union-Find (DSU) with path compression, Segment Trees for mutable range queries, and Bloom Filters for probabilistic membership."
category: "data-structures"
tags:
  - graphs
  - union-find
  - segment-tree
  - bloom-filter
  - leetcode
status: "published"
series: "Data Structures Mastery"
part: 4
createdAt: "2026-12-03T01:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Use Adjacency Lists for sparse graphs, DSU for near-$O(1)$ dynamic connectivity, Segment Trees for mutable range updates/queries, and Bloom Filters to skip expensive disk/DB lookups.

## Advanced Structures Every Senior Engineer Knows

1. **Graph Representations**: An **Adjacency List** (`List<List<int[]>>`) takes $O(V + E)$ space and wins for sparse real-world graphs; an **Adjacency Matrix** takes $O(V^2)$ space for dense graphs or $O(1)$ edge existence checks.
2. **Disjoint Set Union (Union-Find)**: Tracks connected components under dynamic edge merges. Combining **Path Compression** + **Union by Rank/Size** yields $O(\alpha(n)) \approx O(1)$ amortized operations.
3. **Segment Tree / Fenwick Tree (BIT)**: Answers range sum/min/max queries and point/range updates in **$O(\log n)$** when the array mutates dynamically.
4. **Bloom Filter**: A bit array + $k$ hash functions that tests membership in $O(k)$ time and tiny RAM. **Zero false negatives** (if a bit is 0, the key is definitely absent); configurable false-positive rate (used in RocksDB SSTables, CDNs, and duplicate URL filters).

```mermaid
flowchart LR
    Query["Membership Check: Key X"] --> Hash["k Hash Functions -> Bit Positions"]
    Hash --> Bits{"All k Bits == 1?"}
    Bits -- "No (Any bit is 0)" --> DefNo["Definitely NOT Present (Skip Disk I/O)"]
    Bits -- "Yes" --> Maybe["Probably Present -> Query Disk / DB"]
```

## Practical Java Pattern: Disjoint Set Union (DSU)

```java
class UnionFind {
    private final int[] parent;
    private final int[] rank;

    UnionFind(int n) {
        parent = new int[n];
        rank = new int[n];
        for (int i = 0; i < n; i++) parent[i] = i;
    }

    int find(int x) {
        if (parent[x] != x) parent[x] = find(parent[x]); // path compression
        return parent[x];
    }

    boolean union(int a, int b) {
        int ra = find(a), rb = find(b);
        if (ra == rb) return false; // already connected (cycle!)
        if (rank[ra] < rank[rb]) parent[ra] = rb;
        else if (rank[ra] > rank[rb]) parent[rb] = ra;
        else { parent[rb] = ra; rank[ra]++; }
        return true;
    }
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Using an Adjacency Matrix for $10^5$ nodes allocates $10^{10}$ cells and crashes with `OutOfMemoryError`.
- **LeetCode / NeetCode Classics:** *Redundant Connection*, *Number of Connected Components*, *Accounts Merge*, *Range Sum Query - Mutable* (Segment/Fenwick Tree).

## Recommended Sources

- [GeeksforGeeks — Disjoint Set & Segment Tree](https://www.geeksforgeeks.org/disjoint-set-data-structures/)
- [CP-Algorithms — Segment Tree & DSU](https://cp-algorithms.com/)
