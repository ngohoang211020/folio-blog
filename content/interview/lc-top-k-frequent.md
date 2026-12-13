---
title: "LeetCode 347 — Top K Frequent Elements"
topic: coding
kind: coding
difficulty: medium
tags: [heap, hash-map, bucket-sort]
order: 50
leetcodeUrl: https://leetcode.com/problems/top-k-frequent-elements/
complexity: O(n log k) with heap · O(n) with buckets
spokenAnswer: >-
  First I count frequencies with a hash map. Then there are two options. A min-heap of size k ordered by frequency: for
  each entry I push it and pop when the heap grows beyond k, so the heap keeps the k most frequent, O of n log k. Or bucket
  sort: frequencies are at most n, so I make an array of lists indexed by frequency, and walk it from the highest bucket
  down collecting k elements, which is O of n. In an interview I'd mention both and implement the heap since it also
  generalizes to streaming data. For a huge stream at scale, like trending hashtags, I'd use an approximate structure such as
  Count-Min Sketch with a heap.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given an integer array `nums` and `k`, return the `k` most frequent elements (any order).

```java
class Solution {
    public int[] topKFrequent(int[] nums, int k) {
        Map<Integer, Integer> freq = new HashMap<>();
        for (int n : nums) freq.merge(n, 1, Integer::sum);

        PriorityQueue<Map.Entry<Integer, Integer>> heap =
            new PriorityQueue<>(Map.Entry.comparingByValue());   // min-heap by count
        for (var e : freq.entrySet()) {
            heap.offer(e);
            if (heap.size() > k) heap.poll();
        }
        int[] res = new int[k];
        for (int i = k - 1; i >= 0; i--) res[i] = heap.poll().getKey();
        return res;
    }
}
```

### Bucket sort variant — O(n)
```java
List<Integer>[] buckets = new List[nums.length + 1];
freq.forEach((num, c) -> {
    if (buckets[c] == null) buckets[c] = new ArrayList<>();
    buckets[c].add(num);
});
// iterate buckets from high to low until k collected
```

**System-design tie-in:** "top K trending" at scale → Count-Min Sketch + heap per time window, merged in a stream processor.
