---
title: "LeetCode 3 — Longest Substring Without Repeating Characters"
topic: coding
kind: coding
difficulty: medium
tags: [sliding-window, hash-map, string, two-pointers]
order: 20
leetcodeUrl: https://leetcode.com/problems/longest-substring-without-repeating-characters/
complexity: O(n) time · O(min(n, alphabet)) space
spokenAnswer: >-
  This is a sliding window of variable size. I keep a window between a left pointer and a right pointer. The window
  never contains a repeated character. I move right across the string, one character at a time. For every character, I
  also keep the last index where I saw it. Say the character at right was last seen at an index inside the current
  window, which means greater than or equal to left. Then I jump left to one past that index. That drops the earlier
  copy and brings back the no repeat rule. The important detail is that left only ever moves forward. So an old last
  index from before the window must not pull it back. After that, I record the current index for the character. I
  update the best length as right minus left plus one. Each character is handled once, so it is O of n time. Space is
  bounded by the alphabet. For ASCII, I use an int array of 128 instead of a HashMap. It is faster and avoids boxing. A
  simpler version uses a set and shrinks left one step at a time. That is still O of n, because each pointer moves at
  most n times. I would mention it if the jump version feels risky to explain.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Use a **sliding window** `[left, right]` of variable size. Its rule (invariant) is "no repeated characters inside". Store the **last index** of every character. When you see a repeat inside the window, jump `left = last[c] + 1`. Never move `left` backwards. The answer is the max of `right - left + 1`. It runs in O(n) time and O(alphabet) space. For ASCII, an `int[128]` beats a `HashMap`.

## Problem restatement

You get a string. Find the length of the longest contiguous piece of it where every character appears at most once. Note that it is a **substring** (contiguous), not a subsequence.

Examples: `"abcabcbb"` → 3 (`"abc"`), `"bbbbb"` → 1, `"pwwkew"` → 3 (`"wke"`; `"pwke"` is a subsequence, not a substring), `""` → 0.

## Brute force to optimal

| Approach | Idea | Time | Space |
|---|---|---|---|
| All substrings + check | Generate O(n²) substrings, check each one for duplicates in O(n) | O(n³) | O(alphabet) |
| Extend from each start | For each i, extend j with a set until a repeat | O(n²) worst, O(n · alphabet) bounded | O(alphabet) |
| **Window with set, shrink step by step** | Move right; while there is a duplicate, remove `s[left++]` | O(2n) = O(n) | O(alphabet) |
| **Window with last index, jump** | Move right; `left = max(left, last[c] + 1)` | O(n), single pass | O(alphabet) |

## Intuition

Say `s[left..right-1]` has no repeats, and `s[right]` repeats something at index j inside the window. Then **any** window that contains both j and right is invalid. So there is no point in trying start positions `left..j`. The next valid start is `j + 1`. On the other hand, if the duplicate's last index is **before** `left`, it is not in the window, and you can ignore it. That is the whole algorithm.

```mermaid
flowchart TD
    A["right = 0..n-1, c = s[right]"] --> B{"last[c] >= left?"}
    B -- "yes, repeat inside window" --> C["left = last[c] + 1"]
    B -- "no" --> D["window still valid"]
    C --> E["last[c] = right"]
    D --> E
    E --> F["best = max(best, right - left + 1)"]
    F --> A
```

## Java solution 1: last-index array (optimal)

```java
import java.util.Arrays;

class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] last = new int[128];             // ASCII; LeetCode input is letters, digits, symbols, spaces
        Arrays.fill(last, -1);                 // -1 = never seen
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            if (last[c] >= left) {             // previous copy is inside the window
                left = last[c] + 1;            // jump past it; only ever moves forward
            }
            last[c] = right;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

The `last[c] >= left` check does the same thing as the common `left = Math.max(left, last[c] + 1)`. Both protect you from the classic bug: moving `left` backwards because of an old index, as in `"abba"`.

## Java solution 2: set and shrink (easier to explain)

```java
import java.util.HashSet;
import java.util.Set;

class Solution {
    public int lengthOfLongestSubstring(String s) {
        Set<Character> window = new HashSet<>();
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            while (window.contains(c)) {       // shrink until c is no longer inside
                window.remove(s.charAt(left++));
            }
            window.add(c);
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

Each character is added once and removed at most once. So the total work is O(2n). In an interview, this is a great fallback if you want to be sure it is correct first.

## Java solution 3: full Unicode

`charAt` returns UTF-16 code units. So an emoji (a surrogate pair) counts as two "characters". If the interviewer cares, loop over code points and use a `HashMap<Integer, Integer>`:

```java
import java.util.HashMap;
import java.util.Map;

class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] cps = s.codePoints().toArray();
        Map<Integer, Integer> last = new HashMap<>();
        int best = 0, left = 0;
        for (int right = 0; right < cps.length; right++) {
            Integer prev = last.put(cps[right], right);   // put returns previous index
            if (prev != null && prev >= left) left = prev + 1;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

## Dry run

`s = "abba"`. This is the case that breaks naive code.

| right | c | last[c] before | left before | left after | window | best |
|---|---|---|---|---|---|---|
| 0 | a | -1 | 0 | 0 | "a" | 1 |
| 1 | b | -1 | 0 | 0 | "ab" | 2 |
| 2 | b | 1 | 0 | 2 | "b" | 2 |
| 3 | a | 0 | 2 | 2 (0 < 2, old index, ignored) | "ba" | 2 |

What if you always wrote `left = last[c] + 1`, with no check? Then step 3 would move `left` back to 1. The window would become `"bba"`, and you would wrongly report 3.

## Complexity

- **Time:** O(n). Version 1 is a strict single pass. Version 2 does at most 2n set operations.
- **Space:** O(min(n, m)), where m is the alphabet size. With `int[128]`, it is constant: 512 bytes.

## Edge cases

- Empty string → 0.
- All the same character → 1.
- All distinct → n.
- Spaces and punctuation are characters too (`" "` → 1).
- Non-ASCII input with the `int[128]` version throws `ArrayIndexOutOfBoundsException`. Use `int[256]` for Latin-1, or the map version.

## Variants and follow-ups

The same window template solves many problems: "expand right, shrink left while invalid, record the answer".

| Problem | Window invariant |
|---|---|
| 159 / 340 At most K distinct characters | Count map size ≤ k; shrink while it is above k |
| 424 Longest repeating character replacement | Window length minus max frequency ≤ k |
| 76 Minimum window substring | Window covers all required chars; record the answer while shrinking |
| 438 Find all anagrams | Fixed-size window with a frequency diff |
| 209 Minimum size subarray sum | Sum ≥ target; shrink while true (positive numbers only) |

## Common follow-ups

- **"Return the substring, not just the length."** Track `bestStart` whenever `best` improves. Then return `s.substring(bestStart, bestStart + best)`.
- **"Why is the shrink-loop version still linear?"** Because of amortization. `left` only increases, and it cannot go past n. So all inner loop iterations together are at most n.
- **"What changes for a stream of characters?"** The jump version only needs the last-index table and two integers, so it works on a stream. To return the actual substring, you would need to buffer the current window.

## Production story

A rate limiter I worked on had to detect bursts of unique request IDs in a sliding time window. The first version recomputed the window from scratch for every event. That is the O(n²) "extend from each start" approach in disguise. We rewrote it with a two-pointer window over a time-ordered deque, plus a map from ID to last timestamp. That made it O(1) amortized per event. The lesson carries over: whenever you recompute something for overlapping ranges, ask if a window can keep it up to date step by step.

## How to talk through it in the interview

1. Confirm substring versus subsequence, and the character set.
2. Mention brute force in one line. Then say "sliding window with a no-repeat invariant".
3. Code the set version or the jump version. Explain why `left` never moves backwards.
4. Dry run `"abba"` on purpose, since it proves you handled old indices.
5. State O(n) and the alphabet-bounded space. Then list related window problems.

## Pitfalls

- Moving `left` backwards because of an old last index (`"abba"`).
- Off-by-one: the window length is `right - left + 1`.
- Using `int[26]` when the input has digits, spaces, or symbols.
- Boxing overhead from `HashMap<Character, Integer>` when an array would do.
- Mixing up substring and subsequence, and answering 4 for `"pwwkew"`.
