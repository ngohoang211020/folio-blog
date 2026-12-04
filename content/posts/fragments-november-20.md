---
title: 'Fragments: November 20'
excerpt: >-
  Marcus Borg recounts an experiment to investigate if healthy code was cheaper
  for agents to review .

   Between a typical unhealthy pull request (CodeHealth 2.8) and a typical healt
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

Marcus Borg recounts an experiment to investigate if healthy code was cheaper for agents to review .

 Between a typical unhealthy pull request (CodeHealth 2.8) and a typical healthy one (9.7), that adds up to 22 to 35%.

 The measures of health come from CodeScene. The experiment looked at three LLMs, 465 pull requests on 246 open source repositories. Each pull request was put through a review and fix pipeline involving five agents. They also looked at which code smells led to increased costs: they highlighted Complex Method and Complex Conditional from the smells identified by CodeScene.

 Another drop of evidence that good quality code matters in agentic engineering.

  ❄                ❄                ❄                ❄                ❄

 Gergely Orosz:

 One usage for AI: for these 100-page-long terms-and-service agreements you NEED to agree to, to eg play the game / sign up for a 

## Key Metadata

- **Focus Area:** AI
- **Detected Tags:** `AI`
- **Origin Link:** [Read full article on Martin Fowler](https://martinfowler.com/fragments/2026-11-20.html)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
