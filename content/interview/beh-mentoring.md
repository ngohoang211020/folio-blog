---
title: How do you mentor junior engineers and raise the bar of a team?
topic: behavioral
kind: concept
difficulty: easy
tags: [leadership, mentoring, code-review]
order: 40
spokenAnswer: >-
  I adapt to the person: I start by understanding their goals and gaps, then give them stretch tasks with a safety net
  rather than easy tickets. In code reviews I explain the why, separate must-fix from nits, and sometimes pair instead of
  writing long comments. For example, I mentored a junior engineer who struggled with concurrency bugs; we paired on a
  real incident, then she wrote a short internal guide on our thread pool setup, and three months later she owned the
  async processing module. At team level I raise the bar with lightweight practices: design docs for bigger changes,
  architecture decision records, a definition of done that includes metrics and alerts, and blameless postmortems. I
  measure success by the team needing me less.
createdAt: 2026-12-13T00:00:00.000Z
---

## Concrete practices
- 1:1s with goals; stretch assignments with clear support.
- Code review: explain *why*, label comments (`nit:`, `must:`), approve with suggestions; pair on complex PRs.
- Design docs / ADRs for non-trivial changes → teaches trade-off thinking.
- Rotate on-call with shadowing; postmortems as learning.
- Internal tech talks, "lunch & learn", documentation ownership.

## Prepare one story
Person + starting point → what you did → measurable growth (they own a module, lead a feature, got promoted).
