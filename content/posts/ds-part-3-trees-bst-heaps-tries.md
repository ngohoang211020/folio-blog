---
title: "Data Structures Mastery (Part 3): Trees, BSTs, Heaps & Tries"
excerpt: "A guide to hierarchical data: DFS and BFS tree traversals, BST rules, Top-K selection with Min and Max Heaps, and prefix matching with Tries."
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
> **TL;DR:** Trees model recursion in a clean way. Heaps find the min, the max, or the Top-K items in $O(n \log k)$. Tries match string prefixes in $O(L)$, no matter how big the dictionary is.

## Choosing the Right Hierarchical Structure

1. **Binary Tree & BST**: In a BST, keys in the left subtree $<$ node $<$ keys in the right subtree. So an **in-order traversal** gives you the keys in sorted order. But an unbalanced BST can skew into a line, and then it becomes $O(n)$. Balanced versions (**AVL**, **Red-Black Trees** like Java `TreeMap`) keep the height at $O(\log n)$.
2. **Binary Heap (`PriorityQueue`)**: A complete binary tree stored inside an array (`parent = (i-1)/2`, `left = 2i+1`). It gives you an $O(1)$ peek at the min or max, and $O(\log n)$ insert and extract. If you only need the top $k$, never sort everything.
3. **Trie (Prefix Tree)**: Each edge is one character. Words with the same prefix share the same path. This gives you $O(\text{word length})$ autocomplete and IP routing.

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
| **Trie** | $O(L)$, L is the word length | $O(L)$ | $O(L)$ | Autocomplete, word search, spellcheck |

## Practical Java Pattern: Top-K Frequent Elements with Min-Heap

The idea is simple. Keep a Min-Heap of size $k$. When it grows past $k$, drop the smallest. The total runtime stays $O(n \log k)$ instead of $O(n \log n)$:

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

- **Pitfall:** When you build a Java `PriorityQueue`, always pass an explicit `Comparator`. Also avoid `a - b`, because it can overflow for integers. Use `Integer.compare(a, b)` instead.
- **LeetCode / NeetCode Classics:** *Invert Binary Tree*, *Validate BST*, *Lowest Common Ancestor*, *Kth Largest Element*, *Find Median from Data Stream*, *Implement Trie*.

## Recommended Sources

- [GeeksforGeeks — Binary Tree, Heap & Trie](https://www.geeksforgeeks.org/binary-tree-data-structure/)
- [LeetCode — Tree & Heap Patterns](https://leetcode.com/tag/heap-priority-queue/)
