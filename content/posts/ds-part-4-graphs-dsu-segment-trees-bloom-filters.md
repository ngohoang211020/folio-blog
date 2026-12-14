---
title: "Data Structures Mastery (Part 4): Graphs, DSU, Segment Trees & Bloom Filters"
excerpt: "How to store graphs, Union-Find (DSU) with path compression, Segment Trees for range queries on changing data, and Bloom Filters for probabilistic membership checks."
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
> **TL;DR:** Use Adjacency Lists for sparse graphs. Use DSU for near-$O(1)$ dynamic connectivity. Use Segment Trees for range updates and queries on data that changes. Use Bloom Filters to skip expensive disk or DB lookups.

## Advanced Structures Every Senior Engineer Knows

1. **Graph Representations**: An **Adjacency List** (`List<List<int[]>>`) takes $O(V + E)$ space. It wins for sparse graphs, which is most real-world graphs. An **Adjacency Matrix** takes $O(V^2)$ space. Use it for dense graphs, or when you need $O(1)$ checks for whether an edge exists.
2. **Disjoint Set Union (Union-Find)**: It tracks connected components while you keep merging edges. Combine **Path Compression** with **Union by Rank/Size**. Then each operation is $O(\alpha(n)) \approx O(1)$ amortized.
3. **Segment Tree / Fenwick Tree (BIT)**: Your array keeps changing, and you still need fast answers. These trees answer range sum, min, or max queries in **$O(\log n)$**. They also handle point and range updates in **$O(\log n)$**.
4. **Bloom Filter**: A bit array plus $k$ hash functions. It tests membership in $O(k)$ time and uses very little RAM. It has **zero false negatives**: if a bit is 0, the key is surely not there. You can tune the false-positive rate. You see it in RocksDB SSTables, CDNs, and duplicate URL filters.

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

- **Pitfall:** An Adjacency Matrix for $10^5$ nodes needs $10^{10}$ cells. Your program crashes with `OutOfMemoryError`.
- **LeetCode / NeetCode Classics:** *Redundant Connection*, *Number of Connected Components*, *Accounts Merge*, *Range Sum Query - Mutable* (Segment or Fenwick Tree).

## Recommended Sources

- [GeeksforGeeks — Disjoint Set & Segment Tree](https://www.geeksforgeeks.org/disjoint-set-data-structures/)
- [CP-Algorithms — Segment Tree & DSU](https://cp-algorithms.com/)
