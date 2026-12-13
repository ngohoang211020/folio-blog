---
title: Describe a time you disagreed with a technical decision. What did you do?
topic: behavioral
kind: concept
difficulty: medium
tags: [star, conflict, influence]
order: 30
spokenAnswer: >-
  Our architect proposed splitting a module into five microservices for the next quarter. I thought it was premature: the
  team was six people, we lacked tracing, and most features touched all five areas. Instead of arguing in the meeting, I
  wrote a short design doc comparing the options, with data: how many features in the last quarter crossed module
  boundaries, our deployment frequency, and the operational cost. I proposed a modular monolith with enforced boundaries
  first, and extracting the one module that actually needed independent scaling. We discussed it openly, the architect
  agreed with a compromise, and we extracted one service. Six months later that service scaled independently during peak,
  and the rest stayed easy to change. The lesson for me: disagree with data, offer an alternative, and commit once a
  decision is made.
createdAt: 2026-12-13T00:00:00.000Z
---

## Key behaviors to show
- **Assume good intent**; understand the other side's goals first.
- Disagree with **data and trade-offs**, not opinions (design doc, ADR, prototype, benchmark).
- Offer an **alternative**, not just criticism.
- **Disagree and commit** once a decision is made — and help it succeed.
- Reflect on what you learned.

## Red flags to avoid
"I was right and they were wrong" · escalating to management first · going around the decision.
