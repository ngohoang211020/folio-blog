---
title: "Data Structures Mastery (Part 1): Arrays, Strings, Hash Maps & Prefix Sums"
excerpt: "Contiguous memory, dynamic array resizing, hash collision mechanics, and O(1) prefix-sum lookups mapped to classic LeetCode patterns."
category: "data-structures"
tags:
  - arrays
  - hash-map
  - prefix-sum
  - leetcode
  - java
status: "published"
series: "Data Structures Mastery"
part: 1
createdAt: "2026-12-03T01:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Arrays give $O(1)$ cache-friendly index access, Hash Maps trade memory for $O(1)$ average key lookup, and Prefix Sums turn repeated range-sum queries from $O(n)$ into $O(1)$.

## Memory Layout & Access Intuition

Arrays store elements in contiguous memory, so the CPU prefetch line loads neighbors automatically (`O(1)` random read). Dynamic arrays (`ArrayList` in Java) double capacity on overflow, giving **amortized $O(1)$** appends. Hash Maps hash each key to a bucket index—handling collisions via chaining (linked lists / red-black trees in Java's `HashMap`) or open addressing.

```mermaid
flowchart LR
    Key["Key: 'apple'"] --> Hash["hashCode() & Spread"]
    Hash --> Bucket["Bucket[i] = hash & (n - 1)"]
    Bucket --> Empty["Empty -> Insert Node"]
    Bucket --> Collision["Collision -> Chain / Treeify (>= 8)"]
```

## Complexity Cheat Sheet

| Structure / Technique | Access / Lookup | Insert / Append | Delete | Key Trade-off |
| :--- | :--- | :--- | :--- | :--- |
| **Static / Dynamic Array** | $O(1)$ by index | $O(1)$ amortized end; $O(n)$ middle | $O(n)$ | Fast CPU cache; costly mid-array shifts |
| **String (`StringBuilder`)** | $O(1)$ charAt | $O(1)$ amortized append | $O(n)$ | Java `String` is immutable—never concat in loops |
| **Hash Map / Hash Set** | $O(1)$ avg ($O(n)$ worst) | $O(1)$ avg | $O(1)$ avg | Unordered keys; extra memory for load factor (`0.75`) |
| **Prefix Sum Array** | $O(1)$ range query | $O(n)$ build | — | Static arrays only (use Fenwick/Segment Tree if mutable) |

## Practical Java Pattern: Prefix Sum + Hash Map

Counting subarrays summing to $k$ in $O(n)$ time (instead of $O(n^2)$ nested loops) uses the identity `prefix[j] - prefix[i] == k`:

```java
public int subarraySumEqualsK(int[] nums, int k) {
    Map<Integer, Integer> prefixCounts = new HashMap<>();
    prefixCounts.put(0, 1);
    int runningSum = 0, count = 0;

    for (int num : nums) {
        runningSum += num;
        count += prefixCounts.getOrDefault(runningSum - k, 0);
        prefixCounts.merge(runningSum, 1, Integer::sum);
    }
    return count;
}
```

## Must-Practice Problems & Pitfalls

- **Pitfall:** Using `+` on Java `String` inside a loop creates $O(n^2)$ temporary allocations—use `StringBuilder`.
- **LeetCode / NeetCode Classics:** *Two Sum*, *Contains Duplicate*, *Group Anagrams*, *Product of Array Except Self*, *Subarray Sum Equals K*, *Longest Consecutive Sequence*.

## Recommended Sources

- [GeeksforGeeks — Array & Hashing Tutorials](https://www.geeksforgeeks.org/array-data-structure/)
- [LeetCode — Arrays & Hashing Problem Set](https://leetcode.com/problemset/)
- [NeetCode Roadmap](https://neetcode.io/roadmap)
