---
title: Describe a time you disagreed with a technical decision. What did you do?
topic: behavioral
kind: concept
difficulty: medium
tags: [star, conflict, influence, communication, design-docs, disagree-and-commit]
order: 30
spokenAnswer: >-
  A while ago our architect proposed splitting our order module into five microservices over the next quarter. I
  disagreed, because the team was six people, we had no distributed tracing yet, and most features we shipped touched
  several of those areas at once. I did not want to argue it out in a meeting, so I first asked him what problem he was
  trying to solve. It turned out the real pain was that inventory updates needed to scale independently during sales.
  Then I wrote a short design doc with data. In the previous quarter about seventy percent of our features had crossed
  at least two of the proposed service boundaries, and I estimated the operational cost of five new pipelines, dashboards
  and on-call runbooks. I proposed a middle path: keep a modular monolith with boundaries enforced by architecture tests,
  and extract only inventory, which was the part that actually needed independent scaling. We reviewed both options
  together, he agreed to the compromise, and I volunteered to lead the extraction. Six months later inventory scaled on
  its own during peak sales, and the rest of the code stayed easy to change. What I learned is to understand the goal
  behind a proposal, disagree with evidence and an alternative, and commit fully once a decision is made.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

This question tests **how you influence without authority and how you behave when you don't get your way**. A strong answer shows you:

- Sought to **understand the other side's goal** before pushing back.
- Disagreed with **data, trade-offs and an alternative**, not opinion.
- Chose the **right forum** (design doc, 1:1, review) rather than ambushing someone in public.
- **Committed** to the outcome, even if it wasn't your preference, and helped it succeed.
- **Reflected** on what you learned.

The story's outcome matters less than the behaviour. A story where you *lost* the argument, committed anyway, and handled it maturely can be stronger than one where you were simply right.

## What the interviewer is really evaluating

| Signal | What they listen for |
|---|---|
| Judgment | Was the disagreement worth having? Was it about something that mattered? |
| Communication | Did you make your case clearly and in writing where appropriate? |
| Empathy | Did you understand constraints and motives on the other side? |
| Influence | Did you use evidence, prototypes, or data rather than seniority or volume? |
| Ownership | After the decision, did you commit and help execute? |
| Self-awareness | What did you learn; would you do anything differently? |

## The STAR structure for this question

```mermaid
flowchart LR
    S["Situation: the decision, who made it, stakes"] --> T["Task: your role and why you cared"]
    T --> A1["Action 1: understand the goal behind it"]
    A1 --> A2["Action 2: gather evidence and write it down"]
    A2 --> A3["Action 3: propose an alternative and discuss openly"]
    A3 --> A4["Action 4: decide and commit"]
    A4 --> R["Result: measurable outcome + lesson"]
```

Time budget for a 2-minute answer: Situation + Task ~25%, **Action ~50%**, Result + lesson ~25%. Most candidates spend too long on the situation.

## Full worked example answer

**Situation.** "I was a senior engineer on a six-person team owning the order platform for an e-commerce business: orders, payments orchestration, inventory reservation and shipping labels, all in one Spring Boot application with a shared PostgreSQL schema. Our architect proposed splitting it into five microservices over the next quarter, each with its own database, communicating via Kafka."

**Task.** "I'd be one of the people building and operating whatever we chose, and I was worried the plan would slow feature work for months and increase incidents. I wanted us to solve the real problem without taking on more complexity than six people could run."

**Action.**

1. *Understand first.* "Before reacting, I asked for a 1:1 and asked what problem he most wanted to solve. The honest answer was: inventory reservation was a hotspot during flash sales and we had to scale the whole application to handle it. A secondary goal was cleaner ownership boundaries."
2. *Gather data.* "I pulled the last quarter's merged PRs and tagged which proposed services each touched. About 70% of features touched at least two, mostly orders plus payments. I also listed what each new service would need operationally: CI pipeline, dashboards, alerts, runbook, on-call knowledge, schema migrations, and distributed tracing we didn't have yet."
3. *Write it down with an alternative.* "I wrote a three-page design doc comparing three options: five services now, a modular monolith, or a modular monolith plus extracting inventory only. I was explicit about the downsides of my own preference — for example, the monolith still shares a deployment, so a bad release in shipping could affect checkout."
4. *Discuss in the right forum.* "I shared the doc with him first so he wasn't surprised, then we reviewed it together with the team. He pushed back on boundary erosion in a monolith, which was a fair point, so we added ArchUnit rules that failed the build on cross-module access, and separate schemas per module so extraction later would be cheaper."
5. *Commit.* "We agreed on option three, and I volunteered to lead the inventory extraction so I'd own the riskiest part of the plan I'd argued for."

**Result.** "We shipped the inventory service in about six weeks, with an outbox for reservation events and its own autoscaling. During the next peak sale it scaled to several times its normal replica count while the main app stayed at baseline, and checkout latency held. Over the following two quarters, we extracted one more module — payments — once tracing was in place and the boundary had proven stable. The lesson for me was that most disagreements are about *different goals or different information*, and that writing the trade-offs down turns a debate about opinions into a decision about evidence."

## Supporting artefact: a lightweight decision record

Showing that you capture decisions is a senior signal. A minimal ADR:

```markdown
# ADR-014: Extract inventory, keep orders/payments/shipping as a modular monolith
Status: Accepted (2025-03-10)
Context: Inventory is the flash-sale hotspot; 70% of features span 2+ proposed services; no tracing yet.
Decision: Extract inventory with its own DB + outbox; enforce module boundaries in the monolith with ArchUnit.
Consequences: + independent scaling where needed, fewer moving parts
              - shared deploy for remaining modules; revisit after tracing is in place (Q3)
```

And the guardrail that addressed the architect's objection:

```java
@AnalyzeClasses(packages = "com.example.orderplatform")
class ModuleBoundaryTest {

    // Modules may only talk to each other through their public "api" package
    @ArchTest
    static final ArchRule shippingDoesNotReachIntoOrderInternals = noClasses()
            .that().resideInAPackage("..shipping..")
            .should().dependOnClassesThat().resideInAPackage("..orders.internal..");
}
```

## Escalation ladder: what to do when you still disagree

| Step | When | How |
|---|---|---|
| 1:1 conversation | Always first | Ask about goals, share concerns privately |
| Written proposal | Decision is significant or long-lived | Design doc / ADR with options and trade-offs |
| Prototype or spike | Disagreement is about feasibility or performance | Time-boxed experiment with measurable criteria |
| Group review | Multiple teams affected | Architecture review, present both options fairly |
| Escalate to a manager | Real risk (security, legal, data loss) and you're stuck | Together with the other person, not around them |
| Disagree and commit | A decision is made | Execute it well, track the risks you raised |

## Variants of this question

- "Tell me about a time you pushed back on a product requirement." — Same structure; emphasise user impact and offering a cheaper alternative.
- "Tell me about a conflict with a colleague." — Focus more on the relationship and how you repaired it.
- "Tell me about a time you were wrong." — Pick a story where the evidence changed your mind; that's a strong signal.
- "Have you ever disagreed with your manager?" — Show respect, private first, and commitment after.
- "Describe a decision you committed to even though you disagreed." — Emphasise how you helped it succeed and how you tracked the risks.

## Red flags

- "I was right and they were wrong" with no acknowledgement of the other side's reasoning.
- Escalating to management before talking to the person.
- Going around the decision, or "quietly doing it my way".
- Disagreement about trivia (tabs vs spaces, a naming convention) presented as a big story.
- No result, or a result with no numbers or observable outcome.
- Saying you've never disagreed with anyone — it reads as either conflict avoidance or lack of ownership.
- Blaming or mocking the other person by role ("the architect just didn't get it").

## Common follow-ups

- **What would you have done if the architect hadn't agreed?** "I'd have committed to the five-service plan, asked to add tracing and a platform template first, and tracked the risks I raised so we could revisit them with data."
- **How did the relationship look afterwards?** Good answers mention that you kept working well together, e.g. he asked you to review later designs.
- **What would you do differently?** For example: involve the team earlier, or run a short spike instead of relying on estimates.
- **How do you know when a disagreement is worth raising?** Reversibility and blast radius: easily reversible decisions get a comment; expensive, long-lived ones get a doc.

## Pitfalls

- Picking a story where the stakes are trivial.
- Spending 80% of the time on technical context and 20% on what you did.
- Telling the story in "we" throughout so the interviewer can't see your contribution.
- Forgetting the lesson; interviewers almost always ask for it.
- Making the other person a villain; it signals you'd be hard to work with.
