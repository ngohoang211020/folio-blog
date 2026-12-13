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
  The string only has the six bracket characters, and it's valid when every opener is closed by the same type and in the
  right nesting order. The natural structure is a stack, because the most recently opened bracket is the one that must
  close first, which is exactly last in, first out. I scan left to right. On an opening bracket I push the closing
  character I'll expect later, which saves a lookup table when I close. On a closing bracket the stack must be non-empty
  and its top must equal this character, otherwise I return false immediately. At the end the stack must be empty, or
  some opener was never closed. That's O of n time and O of n space in the worst case, like a long run of opening
  brackets. A cheap early exit is an odd length, which can never be balanced. In Java I use ArrayDeque, not the legacy
  Stack class, because Stack extends Vector and synchronizes every call. If the interviewer asks about only one bracket
  type, I'd drop the stack and keep a single counter that must never go negative. And this is the same idea a JSON or
  expression parser uses for nesting, so I'd mention guarding depth against malicious input.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Brackets nest, and the **most recently opened** one must be the **first closed**: that is LIFO, so use a stack. Push the *expected closer* on every opener; on every closer, pop and compare. Valid iff no mismatch happens and the stack ends empty. O(n) time, O(n) space, `ArrayDeque` instead of `java.util.Stack`.

## Problem in my own words

You get a string made only of `(`, `)`, `[`, `]`, `{`, `}`. Decide whether it is well-formed: every opening bracket has a matching closing bracket of the same kind, pairs close in the reverse order they opened, and there are no stray closers. Length is up to roughly 10^4.

Examples: `"([]{})"` is valid, `"(]"` is not (wrong type), `"([)]"` is not (wrong order), `"(("` is not (never closed), `"))"` is not (nothing to close).

## Brute force → optimal

| Approach | Time | Space | Comment |
|---|---|---|---|
| Repeatedly delete `()`, `[]`, `{}` until nothing changes | O(n²) | O(n) | Correct but each pass rebuilds the string |
| Counter per bracket type | O(n) | O(1) | **Wrong**: accepts `"([)]"` because it ignores ordering |
| **Stack of expected closers** | **O(n)** | **O(n)** | Correct and standard |

The counter idea is a useful thing to *reject out loud*; it shows you know why ordering matters.

## Intuition

Read `"{ [ ( ) ] }"` left to right. When you see `)`, the only bracket it can legally close is the latest unclosed one, `(`. Once that pair is gone, `]` must close `[`, and so on. The set of "currently open" brackets behaves like a stack: you only ever touch the top.

Pushing the **closer** instead of the opener is a small trick: when a closer arrives you compare characters directly, no map from `)` to `(` needed.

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

`stack.pop()` returns a `Character`; comparing it with a `char` via `!=` unboxes it, so this is a value comparison, not a reference comparison. Comparing two `Character` objects with `!=` would be a bug outside the -128..127 cache range (all ASCII brackets are inside it, which is exactly why such bugs hide).

### Allocation-free version with a char array

`Deque<Character>` boxes (cached boxes, so cheap) but still pointer-chases. A `char[]` used as a stack is faster and is what I would write in a parser hot path:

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

The Javadoc of `Stack` itself recommends `Deque` implementations. Uncontended locks are cheap on modern JVMs, but the inheritance from `Vector` breaks the stack abstraction and signals outdated Java to a reviewer.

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

`s = "([)]"`: push `)`, push `]`, then `)` arrives, pop gives `]`, mismatch, **false**.

## Complexity

- **Time:** O(n), each character is pushed and popped at most once.
- **Space:** O(n) worst case. An input like `"(((())))"` legitimately holds n/2 entries at its peak; the optional "too many opens left" check caps the stack at about n/2 for invalid input too.

## Edge cases

- Empty string: valid (stack empty). Confirm with the interviewer; LeetCode's constraints say length is at least 1.
- Leading closer like `")("`: stack empty on first char, false.
- Only openers: loop finishes, stack non-empty, false.
- Odd length: impossible to balance, early return.
- Other characters (if the input were not restricted): decide whether to ignore or reject them. My `default` branch treats anything else as a closer, which would be wrong for letters, so in a general version I would add explicit cases.

## Variants and follow-ups

| Variant | Idea |
|---|---|
| Single bracket type | Counter: `++` on `(`, `--` on `)`, fail if negative, end at zero. O(1) space |
| Minimum additions to make valid (LC 921) | Counter of unmatched opens plus count of unmatched closes |
| Minimum removals to make valid (LC 1249) | Stack of indices, remove leftover indices |
| Longest valid parentheses substring (LC 32) | Stack of indices with a sentinel `-1`, or two-pass counters |
| Generate all valid strings (LC 22) | Backtracking with open/close counts |
| Valid with `*` wildcards (LC 678) | Track a range [minOpen, maxOpen] greedily |
| Expression evaluation (LC 224) | Stack of operators/operands, same nesting idea |

## Common follow-ups

- **"How would you validate brackets in a huge file you can't load?"** Stream it character by character; memory is O(max nesting depth), not O(file size).
- **"Can it be parallelized?"** Yes: each chunk reduces to a pair (unmatched closers prefix, unmatched openers suffix). Chunks combine associatively, so a parallel reduce works. For a single bracket type the summary is just two counts.
- **"Where does this show up in real systems?"** JSON/XML parsers, template engines, SQL tokenizers. Jackson, for instance, has a configurable maximum nesting depth (via `StreamReadConstraints`, default 1000 in recent 2.x versions) precisely so deeply nested input cannot exhaust the stack or memory.

## How to talk through it in the interview

1. Clarify the alphabet and whether empty is valid.
2. Reject per-type counters with `"([)]"` as the counterexample.
3. Introduce the stack and the push-the-closer trick.
4. Code it, mention `ArrayDeque` vs `Stack` in one line.
5. Dry-run a valid and an invalid input, state O(n)/O(n), offer the counter optimization for one bracket type.

## Pitfalls

- Forgetting the final `isEmpty()` check, so `"(("` passes.
- Calling `pop()` on an empty `ArrayDeque`, which throws `NoSuchElementException`, instead of returning false.
- Comparing two boxed `Character` objects with `==`.
- Using a recursive descent parser without a depth limit on untrusted input.
