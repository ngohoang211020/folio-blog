---
title: "LeetCode 20 — Valid Parentheses"
topic: coding
kind: coding
difficulty: easy
tags: [stack, string, arraydeque, parsing]
order: 5
leetcodeUrl: https://leetcode.com/problems/valid-parentheses/
complexity: O(n) time · O(n) space
spokenAnswer: >-
  The string has only the six bracket characters. It is valid when every opener is closed by the same type, in the
  right nesting order. The natural structure is a stack. The bracket opened most recently is the one that must close
  first. That is exactly last in, first out. I scan left to right. On an opening bracket, I push the closing character
  I'll expect later. That saves me a lookup table when I close. On a closing bracket, the stack must not be empty, and
  its top must equal this character. Otherwise I return false right away. At the end, the stack must be empty, or some
  opener was never closed. That is O of n time, and O of n space in the worst case, like a long run of opening brackets.
  A cheap early exit is an odd length, which can never be balanced. In Java I use ArrayDeque, not the old Stack class.
  Stack extends Vector and synchronizes every call. If the interviewer asks about only one bracket type, I'd drop the
  stack. I'd keep a single counter that must never go below zero. This is the same idea a JSON or expression parser uses
  for nesting. So I'd also mention limiting the depth to protect against malicious input.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Brackets nest. The bracket opened **most recently** must be the **first one closed**. That is LIFO, so use a stack. On every opener, push the *expected closer*. On every closer, pop and compare. The string is valid if and only if there is no mismatch and the stack ends empty. O(n) time, O(n) space. Use `ArrayDeque` instead of `java.util.Stack`.

## Problem in my own words

You get a string made only of `(`, `)`, `[`, `]`, `{`, `}`. Decide if it is well-formed. That means three things. Every opening bracket has a matching closing bracket of the same kind. Pairs close in the reverse order they opened. And there are no stray closers. The length is up to about 10^4.

Examples: `"([]{})"` is valid. `"(]"` is not (wrong type). `"([)]"` is not (wrong order). `"(("` is not (never closed). `"))"` is not (nothing to close).

## Brute force → optimal

| Approach | Time | Space | Comment |
|---|---|---|---|
| Keep deleting `()`, `[]`, `{}` until nothing changes | O(n²) | O(n) | Correct, but each pass rebuilds the string |
| Counter per bracket type | O(n) | O(1) | **Wrong**: accepts `"([)]"` because it ignores order |
| **Stack of expected closers** | **O(n)** | **O(n)** | Correct and standard |

It is useful to *reject the counter idea out loud*. It shows you know why order matters.

## Intuition

Read `"{ [ ( ) ] }"` from left to right. When you see `)`, the only bracket it can legally close is the latest unclosed one, `(`. Once that pair is gone, `]` must close `[`, and so on. The set of "currently open" brackets acts like a stack. You only ever touch the top.

Pushing the **closer** instead of the opener is a small trick. When a closer arrives, you compare characters directly. You don't need a map from `)` to `(`.

```mermaid
flowchart TD
    S["read next char c"] --> O{"c is an opener ?"}
    O -- yes --> P["push matching closer"]
    P --> S
    O -- no --> E{"stack empty ?"}
    E -- yes --> F["return false"]
    E -- no --> M{"pop equals c ?"}
    M -- no --> F
    M -- yes --> S
    S -- "end of string" --> Z{"stack empty ?"}
    Z -- yes --> T["return true"]
    Z -- no --> F
```

## Java solution

```java
import java.util.ArrayDeque;
import java.util.Deque;

class Solution {
    public boolean isValid(String s) {
        int n = s.length();
        if ((n & 1) == 1) return false;              // odd length can never balance

        Deque<Character> stack = new ArrayDeque<>(n / 2);
        for (int i = 0; i < n; i++) {
            char c = s.charAt(i);
            switch (c) {
                case '(' -> stack.push(')');         // remember what must close it
                case '[' -> stack.push(']');
                case '{' -> stack.push('}');
                default -> {
                    // closer: must match the most recent unclosed opener
                    if (stack.isEmpty() || stack.pop() != c) return false;
                }
            }
            if (stack.size() > n - i - 1) return false; // optional: too many opens left to close
        }
        return stack.isEmpty();
    }
}
```

`stack.pop()` returns a `Character`. When you compare it with a `char` using `!=`, Java unboxes it. So this is a value comparison, not a reference comparison. Comparing two `Character` objects with `!=` would be a bug outside the -128..127 cache range. All ASCII brackets are inside that range, which is exactly why such bugs stay hidden.

### Allocation-free version with a char array

`Deque<Character>` boxes values. The boxes are cached, so that is cheap, but it still chases pointers. A `char[]` used as a stack is faster. That is what I would write in the hot path of a parser:

```java
class SolutionArray {
    public boolean isValid(String s) {
        char[] stack = new char[s.length()];
        int top = 0;                                   // next free slot
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '(' -> stack[top++] = ')';
                case '[' -> stack[top++] = ']';
                case '{' -> stack[top++] = '}';
                default -> {
                    if (top == 0 || stack[--top] != c) return false;
                }
            }
        }
        return top == 0;
    }
}
```

## Why not `java.util.Stack`?

| | `java.util.Stack` | `ArrayDeque` |
|---|---|---|
| Since | JDK 1.0 | JDK 6 |
| Backing | extends `Vector` (array) | circular array |
| Synchronization | every method `synchronized` | none |
| Null elements | allowed | rejected (fail fast) |
| API leakage | exposes `get(index)`, `insertElementAt` etc. | clean `Deque` contract |

The Javadoc of `Stack` itself recommends `Deque` implementations instead. Locks with no contention are cheap on modern JVMs. But inheriting from `Vector` breaks the stack abstraction. It also tells a reviewer that your Java is out of date.

## Dry run

`s = "{[()]}"`

| i | c | action | stack (top on right) |
|---|---|---|---|
| 0 | `{` | push `}` | `}` |
| 1 | `[` | push `]` | `} ]` |
| 2 | `(` | push `)` | `} ] )` |
| 3 | `)` | pop `)` equals c | `} ]` |
| 4 | `]` | pop `]` equals c | `}` |
| 5 | `}` | pop `}` equals c | empty |
| end | | stack empty | **true** |

`s = "([)]"`: push `)`, push `]`. Then `)` arrives. Pop gives `]`. That is a mismatch, so the answer is **false**.

## Complexity

- **Time:** O(n). Each character is pushed and popped at most once.
- **Space:** O(n) in the worst case. An input like `"(((())))"` really does hold n/2 entries at its peak. The optional "too many opens left" check also caps the stack at about n/2 for invalid input.

## Edge cases

- Empty string: valid (the stack is empty). Confirm this with the interviewer. LeetCode's limits say the length is at least 1.
- A leading closer, like `")("`: the stack is empty on the first char, so false.
- Only openers: the loop finishes with a non-empty stack, so false.
- Odd length: it can't balance, so return early.
- Other characters (if the input were not restricted): decide whether to ignore or reject them. My `default` branch treats anything else as a closer. That would be wrong for letters. So in a general version, I would add explicit cases.

## Variants and follow-ups

| Variant | Idea |
|---|---|
| Single bracket type | Counter: `++` on `(`, `--` on `)`, fail if negative, end at zero. O(1) space |
| Minimum additions to make valid (LC 921) | Counter of unmatched opens plus count of unmatched closes |
| Minimum removals to make valid (LC 1249) | Stack of indices, remove the leftover indices |
| Longest valid parentheses substring (LC 32) | Stack of indices with a sentinel `-1`, or two-pass counters |
| Generate all valid strings (LC 22) | Backtracking with open/close counts |
| Valid with `*` wildcards (LC 678) | Track a range [minOpen, maxOpen] greedily |
| Expression evaluation (LC 224) | Stack of operators/operands, same nesting idea |

## Common follow-ups

- **"How would you check brackets in a huge file you can't load?"** Stream it one character at a time. Memory is O(max nesting depth), not O(file size).
- **"Can it be parallelized?"** Yes. Each chunk shrinks to a pair: a prefix of unmatched closers and a suffix of unmatched openers. Chunks combine associatively, so a parallel reduce works. For a single bracket type, the summary is just two counts.
- **"Where does this show up in real systems?"** JSON and XML parsers, template engines, and SQL tokenizers. Jackson, for example, has a configurable maximum nesting depth (through `StreamReadConstraints`, default 1000 in recent 2.x versions). It exists so that deeply nested input can't exhaust the stack or memory.

## How to talk through it in the interview

1. Ask about the allowed characters, and whether empty is valid.
2. Reject per-type counters, with `"([)]"` as the counterexample.
3. Introduce the stack and the push-the-closer trick.
4. Code it. Mention `ArrayDeque` vs `Stack` in one line.
5. Dry-run one valid and one invalid input. State O(n)/O(n). Offer the counter optimization for one bracket type.

## Pitfalls

- Forgetting the final `isEmpty()` check, so `"(("` passes.
- Calling `pop()` on an empty `ArrayDeque`. It throws `NoSuchElementException` instead of returning false.
- Comparing two boxed `Character` objects with `==`.
- Using a recursive descent parser with no depth limit on untrusted input.
