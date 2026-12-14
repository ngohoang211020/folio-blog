---
title: Describe a time you disagreed with a technical decision. What did you do?
topic: behavioral
kind: concept
difficulty: medium
tags: [star, conflict, influence, communication, design-docs, disagree-and-commit]
order: 30
spokenAnswer: >-
  A while ago, our architect proposed splitting our order module into five microservices over the next quarter. I
  disagreed. The team was six people. We had no distributed tracing yet. And most features we shipped touched several
  of those areas at once. I did not want to argue it out in a meeting. So first I asked him what problem he was trying
  to solve. It turned out the real pain was that inventory updates needed to scale on their own during sales. Then I
  wrote a short design doc with data. In the previous quarter, about seventy percent of our features crossed at least
  two of the proposed service boundaries. I also estimated the operational cost of five new pipelines, dashboards and
  on-call runbooks. I proposed a middle path. We would keep a modular monolith, with boundaries enforced by architecture
  tests. And we would extract only inventory, the part that really needed independent scaling. We reviewed both options
  together. He agreed to the compromise, and I volunteered to lead the extraction. Six months later, inventory scaled on
  its own during peak sales, and the rest of the code stayed easy to change. What I learned is this. Understand the goal
  behind a proposal. Disagree with evidence and an alternative. And commit fully once a decision is made.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

This question tests **how you influence people without authority, and how you behave when you don't get your way**. A strong answer shows that you:

- Tried to **understand the other side's goal** before you pushed back.
- Disagreed with **data, trade-offs and an alternative**, not just opinion.
- Chose the **right forum** (a design doc, a 1:1, a review) instead of surprising someone in public.
- **Committed** to the outcome, even if it was not your choice, and helped it succeed.
- **Reflected** on what you learned.

The outcome of the story matters less than your behavior. Say you *lost* the argument, committed anyway, and handled it maturely. That story can be stronger than one where you were simply right.

## What the interviewer is really evaluating

| Signal | What they listen for |
|---|---|
| Judgment | Was the disagreement worth having? Was it about something that mattered? |
| Communication | Did you make your case clearly, and in writing where it made sense? |
| Empathy | Did you understand the constraints and motives of the other side? |
| Influence | Did you use evidence, prototypes or data, rather than seniority or a loud voice? |
| Ownership | After the decision, did you commit and help deliver it? |
| Self-awareness | What did you learn? Would you do anything differently? |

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

Here is a time budget for a 2-minute answer. Situation + Task get about 25%. **Action gets about 50%**. Result + lesson get about 25%. Most candidates spend too long on the situation.

## Full worked example answer

**Situation.** "I was a senior engineer on a six-person team. We owned the order platform for an e-commerce business: orders, payments orchestration, inventory reservation and shipping labels. It was all one Spring Boot application with a shared PostgreSQL schema. Our architect proposed splitting it into five microservices over the next quarter. Each would have its own database, and they would talk through Kafka."

**Task.** "I would be one of the people building and running whatever we chose. I was worried the plan would slow feature work for months and cause more incidents. I wanted us to solve the real problem, without taking on more complexity than six people could run."

**Action.**

1. *Understand first.* "Before I reacted, I asked for a 1:1. I asked what problem he most wanted to solve. The honest answer was this. Inventory reservation was a hotspot during flash sales, and we had to scale the whole application to handle it. A second goal was cleaner ownership boundaries."
2. *Gather data.* "I pulled the last quarter's merged PRs. I tagged which proposed services each one touched. About 70% of features touched at least two, mostly orders plus payments. I also listed what each new service would need to run: a CI pipeline, dashboards, alerts, a runbook, on-call knowledge, schema migrations, and distributed tracing, which we didn't have yet."
3. *Write it down with an alternative.* "I wrote a three-page design doc that compared three options. Five services now, a modular monolith, or a modular monolith plus extracting only inventory. I was open about the downsides of my own choice. For example, the monolith still shares one deployment, so a bad release in shipping could affect checkout."
4. *Discuss in the right forum.* "I shared the doc with him first, so he wasn't surprised. Then we reviewed it together with the team. He pushed back. He said boundaries erode in a monolith, which was a fair point. So we added ArchUnit rules that failed the build on cross-module access. We also used separate schemas per module, so a later extraction would be cheaper."
5. *Commit.* "We agreed on option three. I volunteered to lead the inventory extraction, so I would own the riskiest part of the plan I had argued for."

**Result.** "We shipped the inventory service in about six weeks. It had an outbox for reservation events and its own autoscaling. During the next peak sale, it scaled to several times its normal replica count. The main app stayed at its baseline, and checkout latency held. Over the next two quarters, we extracted one more module, payments. We did it once tracing was in place and the boundary had proven stable. My lesson was this. Most disagreements come from *different goals or different information*. Writing the trade-offs down turns a debate about opinions into a decision about evidence."

## Supporting artifact: a lightweight decision record

When you show that you record decisions, that is a senior signal. Here is a minimal ADR:

```markdown
# ADR-014: Extract inventory, keep orders/payments/shipping as a modular monolith
Status: Accepted (2025-03-10)
Context: Inventory is the flash-sale hotspot; 70% of features span 2+ proposed services; no tracing yet.
Decision: Extract inventory with its own DB + outbox; enforce module boundaries in the monolith with ArchUnit.
Consequences: + independent scaling where needed, fewer moving parts
              - shared deploy for remaining modules; revisit after tracing is in place (Q3)
```

And here is the guardrail that answered the architect's concern:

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
| 1:1 conversation | Always first | Ask about goals, share your concerns in private |
| Written proposal | The decision is big or long-lived | Design doc / ADR with options and trade-offs |
| Prototype or spike | The disagreement is about feasibility or performance | A time-boxed experiment with measurable criteria |
| Group review | Several teams are affected | Architecture review, present both options fairly |
| Escalate to a manager | Real risk (security, legal, data loss) and you're stuck | Do it together with the other person, not around them |
| Disagree and commit | A decision is made | Deliver it well, and track the risks you raised |

## Variants of this question

- "Tell me about a time you pushed back on a product requirement." Use the same structure. Stress the user impact, and offer a cheaper alternative.
- "Tell me about a conflict with a colleague." Focus more on the relationship and how you repaired it.
- "Tell me about a time you were wrong." Pick a story where the evidence changed your mind. That's a strong signal.
- "Have you ever disagreed with your manager?" Show respect. Talk in private first, and commit afterwards.
- "Describe a decision you committed to even though you disagreed." Stress how you helped it succeed and how you tracked the risks.

## Red flags

- "I was right and they were wrong", with no credit for the other side's reasoning.
- Going to management before you talk to the person.
- Working around the decision, or "quietly doing it my way".
- A disagreement about small things (tabs vs spaces, a naming convention) told as a big story.
- No result, or a result with no numbers or visible outcome.
- Saying you've never disagreed with anyone. It sounds like you avoid conflict or don't take ownership.
- Blaming or mocking the other person by role ("the architect just didn't get it").

## Common follow-ups

- **What would you have done if the architect hadn't agreed?** "I would have committed to the five-service plan. I would have asked to add tracing and a platform template first. And I would have tracked the risks I raised, so we could revisit them with data."
- **How was the relationship afterwards?** Good answers say you kept working well together. For example, he asked you to review his later designs.
- **What would you do differently?** For example, involve the team earlier, or run a short spike instead of relying on estimates.
- **How do you know when a disagreement is worth raising?** Think about reversibility and blast radius. A decision that is easy to reverse gets a comment. An expensive, long-lived one gets a doc.

## Pitfalls

- Picking a story where the stakes are small.
- Spending 80% of the time on technical context and only 20% on what you did.
- Saying "we" all the way through, so the interviewer can't see your part.
- Forgetting the lesson. Interviewers almost always ask for it.
- Making the other person a villain. It signals you would be hard to work with.
