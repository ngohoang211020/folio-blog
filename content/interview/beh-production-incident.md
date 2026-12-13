---
title: Tell me about a major production incident you handled.
topic: behavioral
kind: concept
difficulty: medium
tags: [star, incident, ownership]
order: 20
spokenAnswer: >-
  Situation: during a flash sale, our checkout error rate jumped to thirty percent. Task: I was the on-call lead and
  had to restore service and find the root cause. Action: I first mitigated, not debugged: we saw the database connection
  pool was exhausted, so I scaled the service down a bit to cut connections, turned on a feature flag to disable a
  non-critical recommendation call, and the error rate dropped within ten minutes. Then I found the root cause: a new
  release called the payment provider inside a database transaction, so slow provider responses held connections. Result:
  we moved the call outside the transaction, added a pool saturation alert and a lint rule, and I ran a blameless
  postmortem. We had no repeat during the next two sales events.
createdAt: 2026-12-13T00:00:00.000Z
---

## STAR template
- **S**ituation — context, impact (users, revenue, error rate).
- **T**ask — your responsibility.
- **A**ction — what *you* did: mitigate → communicate → diagnose → fix.
- **R**esult — numbers + what changed afterwards (alerts, tests, process).

## What interviewers look for
- **Mitigation before root cause** (rollback, feature flag, scale, rate-limit).
- Clear communication (status updates, incident commander role).
- Data-driven diagnosis (metrics, traces, logs).
- **Blameless postmortem** and systemic follow-ups, not "I worked harder".

> [!NOTE]
> Prepare 2 stories: one technical (performance/outage) and one involving coordination across teams.
