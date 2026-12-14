---
title: 'Fragments: November 20'
excerpt: >-
  Marcus Borg ran an experiment to see if healthy code is cheaper for agents to
  review. Between a typical unhealthy pull request and a typical healthy one,
  the gap adds up to 22 to 35%.
category: ai
tags:
  - radar
status: published
lang: en
sourceUrl: 'https://martinfowler.com/fragments/2026-11-20.html'
sourceName: Martin Fowler
autoFetched: true
createdAt: '2026-12-04T08:37:55.751Z'
updatedAt: '2026-12-04T08:37:55.751Z'
---
> [!NOTE]
> **Source:** [Martin Fowler](https://martinfowler.com/fragments/2026-11-20.html) · **Topic:** `AI` · **Published:** Nov 21, 2026 · **Author:** Martin Fowler
 martin@martinfowler.com
 https://martinfowler.com

## Overview

Marcus Borg describes an experiment. He wanted to find out if healthy code is cheaper for agents to review.

 Compare a typical unhealthy pull request (CodeHealth 2.8) with a typical healthy one (9.7). The gap between them adds up to 22 to 35%.

 The health scores come from CodeScene. The experiment used three LLMs and 465 pull requests from 246 open source repositories. Each pull request went through a review-and-fix pipeline with five agents. The team also looked at which code smells raised the costs. Out of the smells CodeScene finds, they pointed to two: Complex Method and Complex Conditional.

 So here is one more drop of evidence: good quality code matters in agentic engineering.

  ❄                ❄                ❄                ❄                ❄

 Gergely Orosz:

 One use for AI: those 100-page terms-of-service agreements you MUST accept, for example to play a game or to sign up for a... (the excerpt stops here; read the full post for the rest).

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Martin Fowler](https://martinfowler.com/fragments/2026-11-20.html)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
