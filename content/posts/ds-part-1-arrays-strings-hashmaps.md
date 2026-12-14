---
title: "Data Structures Mastery (Part 1): Arrays, Strings, Hash Maps & Prefix Sums"
excerpt: "Contiguous memory, how dynamic arrays resize, how hash collisions work, and O(1) prefix-sum lookups, all mapped to classic LeetCode patterns."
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
> **TL;DR:** Arrays give you $O(1)$ index access that is friendly to the CPU cache. Hash Maps spend extra memory to get $O(1)$ average key lookup. Prefix Sums turn repeated range-sum queries from $O(n)$ into $O(1)$.

## Memory Layout & Access Intuition

Arrays store elements next to each other in memory (contiguous memory). So when the CPU loads one element, its prefetch line pulls in the neighbors too. A random read is `O(1)`. Dynamic arrays (`ArrayList` in Java) double their capacity when they run out of room. This gives you **amortized $O(1)$** appends, meaning $O(1)$ on average over many appends. Hash Maps hash each key to a bucket index. Two keys can land in the same bucket. This is a collision. You handle it with chaining (linked lists or red-black trees in Java's `HashMap`) or with open addressing.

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
| **Static / Dynamic Array** | $O(1)$ by index | $O(1)$ amortized at the end; $O(n)$ in the middle | $O(n)$ | Fast CPU cache; shifting items in the middle is costly |
| **String (`StringBuilder`)** | $O(1)$ charAt | $O(1)$ amortized append | $O(n)$ | Java `String` is immutable, so never concat in loops |
| **Hash Map / Hash Set** | $O(1)$ avg ($O(n)$ worst) | $O(1)$ avg | $O(1)$ avg | Keys have no order; extra memory for the load factor (`0.75`) |
| **Prefix Sum Array** | $O(1)$ range query | $O(n)$ build | — | Only for static arrays (use a Fenwick or Segment Tree if the data changes) |

## Practical Java Pattern: Prefix Sum + Hash Map

Let's count the subarrays that sum to $k$. Nested loops take $O(n^2)$ time. We can do it in $O(n)$ instead. The trick is the identity `prefix[j] - prefix[i] == k`:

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

- **Pitfall:** If you use `+` on a Java `String` inside a loop, you create $O(n^2)$ temporary allocations. Use `StringBuilder` instead.
- **LeetCode / NeetCode Classics:** *Two Sum*, *Contains Duplicate*, *Group Anagrams*, *Product of Array Except Self*, *Subarray Sum Equals K*, *Longest Consecutive Sequence*.

## Recommended Sources

- [GeeksforGeeks — Array & Hashing Tutorials](https://www.geeksforgeeks.org/array-data-structure/)
- [LeetCode — Arrays & Hashing Problem Set](https://leetcode.com/problemset/)
- [NeetCode Roadmap](https://neetcode.io/roadmap)
