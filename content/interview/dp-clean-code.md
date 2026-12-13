---
title: What does clean code mean to you as a senior engineer? Give concrete practices.
topic: design-patterns
kind: concept
difficulty: easy
tags: [clean-code, code-review, maintainability]
order: 80
spokenAnswer: >-
  For me clean code means the next person can understand and change it safely. Concretely: intention-revealing names,
  small functions that do one thing at one level of abstraction, no hidden side effects, and early returns instead of deep
  nesting. Make illegal states unrepresentable with types, like value objects instead of raw strings, and prefer
  immutability. Handle errors explicitly at the right layer. Comments explain why, not what. Tests are part of clean code:
  fast, readable, named after behavior. I also value consistency over personal taste, so formatting and static analysis
  are automated in CI. And I avoid over-engineering: duplication is cheaper than the wrong abstraction, so I abstract after
  the third similar case, not the first.
createdAt: 2026-12-13T00:00:00.000Z
---

## Practices with examples

| Practice | Before → After |
|---|---|
| Intention-revealing names | `d` → `daysSinceLastLogin` |
| Guard clauses | nested `if` pyramid → early `return`/`throw` |
| Value objects | `String email` → `record Email(String value)` with validation |
| No boolean flags | `send(msg, true)` → `sendUrgent(msg)` |
| Small, single-purpose methods | 200-line method → steps named by intent |
| Explicit errors | returning `null` → `Optional` / domain exception |
| Immutability | setters everywhere → records, `final`, withers |
| Comments = why | `// increment i` → `// PSP rejects retries within 2s, so we delay` |

```java
// Before
if (user != null) { if (user.isActive()) { if (!order.items().isEmpty()) { ... } } }

// After
if (user == null || !user.isActive()) throw new InactiveUserException();
if (order.items().isEmpty()) return OrderResult.empty();
...
```

## Automate it
Spotless/Checkstyle formatting, Error Prone / SpotBugs / SonarQube, ArchUnit for architecture rules — so reviews focus on design, not style.
