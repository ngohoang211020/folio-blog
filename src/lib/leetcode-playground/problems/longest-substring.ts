import type { PlaygroundSpec } from "../types";

const spec: PlaygroundSpec = {
  slug: "lc-longest-substring",
  className: "Solution",
  starter: `class Solution {
    public int lengthOfLongestSubstring(String s) {
        // TODO: return the length of the longest substring without repeating characters
        return 0;
    }
}
`,
  solution: `class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] last = new int[128];
        Arrays.fill(last, -1);
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            if (last[c] >= left) left = last[c] + 1; // jump past the previous copy
            last[c] = right;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
`,
  cases: [
    {
      input: 's = "abcabcbb"',
      run: 'return new Solution().lengthOfLongestSubstring("abcabcbb");',
      expected: "3",
    },
    {
      input: 's = "bbbbb"',
      run: 'return new Solution().lengthOfLongestSubstring("bbbbb");',
      expected: "1",
    },
    {
      input: 's = "pwwkew"',
      run: 'return new Solution().lengthOfLongestSubstring("pwwkew");',
      expected: "3",
    },
    {
      input: 's = ""',
      run: 'return new Solution().lengthOfLongestSubstring("");',
      expected: "0",
    },
    {
      input: 's = " "',
      run: 'return new Solution().lengthOfLongestSubstring(" ");',
      expected: "1",
    },
    {
      input: 's = "abba"',
      run: 'return new Solution().lengthOfLongestSubstring("abba");',
      expected: "2",
    },
    {
      input: 's = "dvdf"',
      run: 'return new Solution().lengthOfLongestSubstring("dvdf");',
      expected: "3",
    },
    {
      input: 's = "a1 b2!c3?"',
      run: 'return new Solution().lengthOfLongestSubstring("a1 b2!c3?");',
      expected: "9",
    },
    {
      input: 's = "abc...z" repeated, length 10000 (large)',
      run: `StringBuilder sb = new StringBuilder();
for (int i = 0; i < 10000; i++) sb.append((char) ('a' + i % 26));
return new Solution().lengthOfLongestSubstring(sb.toString());`,
      expected: "26",
      hidden: true,
    },
    {
      input: "s = all printable ASCII repeated, length 10000 (large)",
      run: `StringBuilder sb = new StringBuilder();
for (int i = 0; i < 10000; i++) sb.append((char) (32 + i % 95));
return new Solution().lengthOfLongestSubstring(sb.toString());`,
      expected: "95",
      hidden: true,
    },
  ],
  hints: [
    "Think of a window [left, right] that never contains a repeated character. How do you grow it and when must it shrink?",
    "Remember the last index where each character appeared, in a map or an int[128].",
    "When s[right] was last seen at an index >= left, move left to that index + 1. Never move left backwards.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "I need the length of the longest contiguous substring with no repeated characters, not a subsequence. An empty string gives zero. Can I assume ASCII characters? Okay, then I can use a fixed size array instead of a hash map.",
      noteVi: "Substring (liên tiếp), không phải subsequence; giả sử ASCII.",
    },
    {
      title: "Brute force",
      say: "The brute force checks every substring and tests whether it has duplicates. That's O of n squared substrings, and checking each one costs more time, so it's roughly O of n cubed, or O of n squared with a set. Too slow for long strings.",
      noteVi: "Brute force xét mọi substring: O(n²)–O(n³).",
    },
    {
      title: "Key insight",
      say: "This is a sliding window. I keep a window from left to right that has no repeats. When a new character repeats something inside the window, I don't need to shrink one step at a time, I can jump left straight past the previous copy of that character.",
      noteVi: "Sliding window: gặp ký tự trùng trong window thì nhảy left qua vị trí cũ của nó.",
    },
    {
      title: "Algorithm",
      say: "I keep an array last, storing the last index of each character, starting at minus one. For each right index, if last of c is at least left, I set left to last of c plus one. Then I record right as the last index of c and update the best with right minus left plus one.",
      code: `if (last[c] >= left) left = last[c] + 1;
last[c] = right;
best = Math.max(best, right - left + 1);`,
    },
    {
      title: "Dry run",
      say: "Take a, b, b, a. At index zero and one the window is a, b, length two. At index two, b was seen at one, so left jumps to two. At index three, a was last seen at zero, which is before left, so I ignore it and the window is b, a, length two. The answer is two.",
      noteVi: "Ví dụ \"abba\": phải kiểm tra last[c] >= left để left không lùi lại.",
    },
    {
      title: "Complexity",
      say: "Each character is processed once by the right pointer, and left only moves forward, so it's O of n time. The space is O of one for a fixed alphabet of one hundred twenty eight characters, or O of the alphabet size in general.",
    },
    {
      title: "Edge cases",
      say: "The empty string returns zero and a single space returns one, since spaces count as characters. All identical characters give one. The tricky one is a, b, b, a, where a stale index from before the window must not pull left backwards, which is why I compare against left.",
    },
    {
      title: "Follow-ups",
      say: "For full Unicode I'd swap the array for a hash map from character to index. The same variable size window pattern solves longest substring with at most k distinct characters and minimum window substring, where I track counts instead of last positions.",
      noteVi: "Follow-up: Unicode → HashMap; cùng pattern: at most K distinct, minimum window substring.",
    },
  ],
};

export default spec;
