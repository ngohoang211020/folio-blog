---
title: "LeetCode 20 — Valid Parentheses"
topic: coding
kind: coding
difficulty: easy
tags: [stack, string]
order: 5
leetcodeUrl: https://leetcode.com/problems/valid-parentheses/
complexity: O(n) time · O(n) space
spokenAnswer: >-
  I use a stack. For each opening bracket, I push the closing bracket I expect. For each closing bracket, the stack must
  not be empty and its top must equal this character, otherwise the string is invalid. At the end the stack must be empty.
  Pushing the expected closer avoids a separate mapping lookup. In Java I use ArrayDeque rather than the legacy Stack
  class, which is synchronized and extends Vector. It's O of n time and space, and an early exit when the length is odd is a
  small optimization.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Given a string containing only `()[]{}`, decide if brackets are closed in the correct order and type.

```java
class Solution {
    public boolean isValid(String s) {
        if ((s.length() & 1) == 1) return false;
        Deque<Character> stack = new ArrayDeque<>();
        for (char c : s.toCharArray()) {
            switch (c) {
                case '(' -> stack.push(')');
                case '[' -> stack.push(']');
                case '{' -> stack.push('}');
                default -> {
                    if (stack.isEmpty() || stack.pop() != c) return false;
                }
            }
        }
        return stack.isEmpty();
    }
}
```

**Java note:** prefer `ArrayDeque` over `java.util.Stack` (synchronized, legacy `Vector`).
