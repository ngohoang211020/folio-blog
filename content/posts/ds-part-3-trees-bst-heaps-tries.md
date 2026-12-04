---
title: "Data Structures Mastery (Part 3): Trees, BSTs, Heaps & Tries"
excerpt: "Mastering hierarchical data: DFS/BFS tree traversals, BST invariants, Min/Max Heap Top-K selection, and Trie prefix matching."
category: "data-structures"
tags:
  - trees
  - heap
  - trie
  - priority-queue
  - leetcode
status: "published"
series: "Data Structures Mastery"
part: 3
createdAt: "2026-12-03T01:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Trees model recursion cleanly; Heaps find min/max or Top-K items in $O(n \log k)$; Tries match string prefixes in $O(L)$ independent of dictionary size.

## Choosing the Right Hierarchical Structure

1. **Binary Tree & BST**: In a BST, left subtree keys $<$ node $<$ right subtree keys, so **in-order traversal** yields sorted order. Unbalanced BSTs degrade to $O(n)$ skew; balanced variants (**AVL**, **Red-Black Trees** like Java `TreeMap`) enforce $O(\log n)$ height.
2. **Binary Heap (`PriorityQueue`)**: Complete binary tree stored inside an array (`parent = (i-1)/2`, `left = 2i+1`). Guarantees $O(1)$ peek of min/max and $O(\log n)$ insert/extract—never full sorting when you only need the top $k$.
3. **Trie (Prefix Tree)**: Each edge represents a character; shared prefixes collapse into shared paths for $O(\text{word length})$ autocomplete and IP routing.

```mermaid
flowchart TD
    Need["Hierarchical Query Need"] -->|Sorted range / Floor-Ceiling| BST["Balanced BST (TreeMap / Red-Black)"]
    Need -->|Running Min/Max or Top-K| Heap["Binary Heap (PriorityQueue)"]
    Need -->|String Prefix / Autocomplete| Trie["Trie (Prefix Tree)"]
```

## Complexity Cheat Sheet

| Structure | Search / Peek | Insert | Delete | Typical Use Case |
| :--- | :--- | :--- | :--- | :--- |
| **Balanced BST** | $O(\log n)$ | $O(\log n)$ | $O(\log n)$ | Ordered maps, range counts |
| **Binary Heap** | $O(1)$ peek | $O(\log n)$ | $O(\log n)$ pop | Dijkstra, Top-K, task schedulers |
| **Trie** | $O(L)$ word length | $O(L)$ | $O(L)$ | Autocomplete, word search, spellcheck |

## Practical Java Pattern: Top-K Frequent Elements with Min-Heap

Keep a Min-Heap of size $k$ so total runtime stays $O(n \log k)$ instead of $O(n \log n)$:

```java
public int[] topKFrequent(int[] nums, int k) {
    Map<Integer, Integer> freq = new HashMap<>();
    for (int n : nums) freq.merge(n, 1, Integer::sum);

    PriorityQueue<Integer> minHeap = new PriorityQueue<>(Comparator.comparingInt(freq::get));
    for (int key : freq.keySet()) {
        minHeap.offer(key);
        if (minHeap.size() > k) minHeap.poll();
    }
    return minHeap.stream().mapToInt(Integer::intValue).toArray();
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Always pass an explicit `Comparator` (or avoid `a - b` integer overflow—use `Integer.compare(a, b)`) when building Java `PriorityQueue`.
- **LeetCode / NeetCode Classics:** *Invert Binary Tree*, *Validate BST*, *Lowest Common Ancestor*, *Kth Largest Element*, *Find Median from Data Stream*, *Implement Trie*.

## Recommended Sources

- [GeeksforGeeks — Binary Tree, Heap & Trie](https://www.geeksforgeeks.org/binary-tree-data-structure/)
- [LeetCode — Tree & Heap Patterns](https://leetcode.com/tag/heap-priority-queue/)
