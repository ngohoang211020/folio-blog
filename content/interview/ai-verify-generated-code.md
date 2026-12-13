---
title: How do you verify AI-generated code before merging it?
topic: ai-dev
kind: concept
difficulty: medium
tags: [ai, code-review, testing, verification]
order: 20
spokenAnswer: >-
  I apply the same bar as any pull request, plus extra skepticism in the places where AI tends to be wrong. First, I must
  understand every line; if I can't explain it, it doesn't get merged. Then tests: I check that tests actually assert
  behavior and edge cases, not just mirror the implementation, and I run them, ideally with mutation testing or coverage
  on the changed lines. I verify every API, method and dependency it uses really exists in our versions, since
  hallucinated methods and packages are common. I review concurrency, transactions, error handling and resource cleanup
  carefully, run static analysis and security scanners in CI, and for performance-sensitive code I benchmark rather than
  trust claims. Finally I check it fits our architecture and conventions, because AI happily duplicates code that already
  exists elsewhere in the codebase.
createdAt: 2026-12-13T00:00:00.000Z
---

## Verification checklist

| Area | Check |
|---|---|
| Understanding | I can explain every line; no "magic" copied in |
| Correctness | edge cases (null, empty, large, concurrent), off-by-one, time zones, money rounding |
| Tests | assert behavior, not implementation; negative cases; run locally + CI; mutation testing (PIT) for critical code |
| APIs & deps | methods exist in *our* versions; new dependencies are real, maintained, licensed |
| Concurrency/transactions | `@Transactional` boundaries, thread safety, resource closing |
| Security | input validation, authz checks, no secrets, safe SQL, SSRF/XXE |
| Performance | N+1, unbounded loads, blocking calls; benchmark if it matters |
| Fit | follows architecture & conventions; doesn't duplicate existing utilities |

## Automate the safety net
Compiler warnings as errors · Error Prone/SpotBugs · Sonar quality gate · OWASP Dependency-Check/Snyk · ArchUnit rules · required review by a human owner.
