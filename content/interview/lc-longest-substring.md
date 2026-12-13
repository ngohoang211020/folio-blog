---
title: "LeetCode 3 — Longest Substring Without Repeating Characters"
topic: coding
kind: coding
difficulty: medium
tags: [sliding-window, hash-map, string]
order: 20
leetcodeUrl: https://leetcode.com/problems/longest-substring-without-repeating-characters/
complexity: O(n) time · O(min(n, alphabet)) space
spokenAnswer: >-
  This is a sliding window problem. I keep a left pointer and move a right pointer across the string, with a map from
  character to its last seen index. When the character at right was already seen inside the current window, I jump left
  to one past its last index, never moving left backwards. At each step the window from left to right has no repeats, so I
  update the max length. Each character is processed once, so it's O of n time, and space is bounded by the alphabet size.
  For ASCII I can use an int array of size 128 instead of a map, which is faster.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given a string `s`, return the length of the longest substring that contains no repeated characters.

## Approach
Sliding window `[left, right]`; store last index of each char; on repeat, `left = max(left, last[c] + 1)`.

```java
class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] last = new int[128];
        Arrays.fill(last, -1);
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            if (last[c] >= left) left = last[c] + 1;
            last[c] = right;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

**Complexity:** O(n) time, O(1) space for a fixed alphabet (use `HashMap<Character,Integer>` for Unicode).

**Pattern:** variable-size sliding window — also used for "minimum window substring", "longest substring with at most K distinct characters".
