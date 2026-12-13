---
title: How do you use AI coding assistants effectively as a senior engineer?
topic: ai-dev
kind: concept
difficulty: medium
tags: [ai, copilot, claude, productivity]
order: 10
spokenAnswer: >-
  I treat the AI like a fast junior pair programmer: great at drafts, boilerplate and exploring options, but I own every
  line that gets merged. I get the best results by giving rich context: the relevant files, conventions, constraints and
  what done looks like, and by breaking work into small, verifiable steps instead of asking for a whole feature at once. I
  often ask it to plan first, then implement, then write tests, and I review the plan before any code. It's strongest for
  tests, migrations, refactoring with clear rules, reading unfamiliar code, and writing documentation. I'm careful in areas
  where it's confidently wrong: concurrency, security, performance, and recent library APIs. And I keep the team aligned
  with shared prompt files or agent instructions in the repo, so the output follows our architecture and style.
createdAt: 2026-12-13T00:00:00.000Z
---

## Workflow that works
1. **Context first**: point to the relevant modules, conventions (CLAUDE.md / AGENTS.md / repo instructions), constraints, acceptance criteria.
2. **Plan → review → implement**: ask for a plan, correct it, then let it code in small steps.
3. **Tests as the contract**: write or generate failing tests first; let the AI make them pass.
4. **Iterate with feedback**: paste compiler errors, test output, profiler data — not "it doesn't work".
5. **Review like a PR from a colleague** (see the verification question).

## Good vs risky uses

| High leverage | Be careful |
|---|---|
| tests, fixtures, test data | concurrency & memory model |
| boilerplate (DTOs, mappers, configs) | security-sensitive code (authz, crypto) |
| refactors with clear rules | performance-critical paths |
| explaining legacy code, writing docs | new/rare library APIs (hallucinations) |
| SQL drafts, regex, scripts | business rules you haven't specified |

**Senior signal:** measure impact (lead time, defect rate), not "lines generated"; set team guidelines rather than everyone improvising.
