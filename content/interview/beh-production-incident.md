---
title: Tell me about a major production incident you handled.
topic: behavioral
kind: concept
difficulty: medium
tags: [star, incident, ownership, on-call, postmortem, observability, hikaricp]
order: 20
spokenAnswer: >-
  During a flash sale our checkout error rate jumped from almost zero to about thirty percent within a few minutes. I
  was the on-call lead, so my job was to restore service first and find the root cause second. I declared an incident,
  opened a channel, and asked a teammate to handle status updates so I could focus. The dashboards showed the HikariCP
  connection pool was fully used and requests were timing out waiting for a connection, while the database itself was
  not under heavy load. That told me connections were being held, not that queries were slow. To mitigate, I turned on a
  feature flag that disabled a non-critical recommendations call and reduced the number of replicas slightly so we stopped
  overloading the database connection limit, and the error rate dropped below one percent within about ten minutes. Then
  I dug into traces and found the root cause. A release that morning had moved the call to our payment provider inside a
  database transaction, so when the provider slowed down every request held a connection for seconds. We moved the call
  outside the transaction, added an alert on pool saturation and an architecture test that blocks HTTP clients inside
  transactional services. I ran a blameless postmortem, and we had no repeat in the next two sale events.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Interviewers use this question to see how you behave **under pressure with incomplete information**. The ideal arc:

1. **Detect and declare** — recognise the impact, open an incident, assign roles.
2. **Mitigate before root cause** — rollback, feature flag, scale, shed load.
3. **Communicate** — regular, factual updates to stakeholders.
4. **Diagnose with data** — metrics, traces, logs, thread dumps; form and test hypotheses.
5. **Fix and prevent** — real fix, alerts, tests/guardrails, blameless postmortem.

Lead with numbers (error rate, duration, users affected) and end with what changed systemically, not "I worked all night".

## What the interviewer is evaluating

| Signal | Strong evidence |
|---|---|
| Calm prioritisation | Stopped the bleeding before deep debugging |
| Technical depth | Correctly interpreted pool metrics, traces, GC, thread dumps |
| Communication | Status updates, clear roles, stakeholder awareness |
| Ownership | Followed through on action items, not just the hotfix |
| Learning culture | Blameless postmortem, systemic fixes |
| Honesty | Admits mistakes, including your own or your team's |

## Incident lifecycle

```mermaid
stateDiagram-v2
    [*] --> Detected: alert or customer report
    Detected --> Declared: severity assigned, channel opened
    Declared --> Mitigating: incident commander + roles
    Mitigating --> Monitoring: impact reduced
    Monitoring --> Mitigating: regression
    Monitoring --> Resolved: metrics stable
    Resolved --> Postmortem: within a few days
    Postmortem --> [*]: action items tracked to done
```

Common roles on a larger incident: **incident commander** (decides, coordinates), **operations lead** (hands on keyboard), **communications lead** (status page, stakeholders), **scribe** (timeline). On a small team one person may hold several roles, but say explicitly who did what.

## Mitigation options ranked by speed and risk

| Option | Typical time | When to use |
|---|---|---|
| Roll back the last deploy | Minutes | Incident started right after a release |
| Toggle a feature flag | Seconds | Faulty or non-critical feature is identifiable |
| Shed load / rate-limit | Minutes | Overload; protect the core path |
| Scale out or in | Minutes | Capacity issue (careful: scaling out can worsen DB connection pressure) |
| Fail over region / replica | Minutes to tens of minutes | Infrastructure failure |
| Hotfix | Tens of minutes or more | Only when the above aren't possible |

A senior detail: in this story, scaling **out** would have made things worse, because more pods meant more connection pools competing for the database's `max_connections`.

## Under the hood: why the pool exhausted

The release introduced this pattern:

```java
@Service
public class CheckoutService {

    private final OrderRepository orders;
    private final PaymentClient paymentClient;

    // BROKEN: the remote call runs while a DB connection is held for the whole transaction
    @Transactional
    public OrderConfirmation checkout(CheckoutCommand cmd) {
        Order order = orders.save(Order.pending(cmd));
        PaymentResult result = paymentClient.authorize(cmd.payment()); // p99 went from 300 ms to 8 s
        order.markAuthorized(result.reference());
        return OrderConfirmation.of(order);
    }
}
```

With a HikariCP pool of 20 connections per pod and the provider responding in ~8 s, each pod could complete roughly 20 / 8 = **2.5 checkouts per second** — far below peak traffic. Requests queued for a connection, hit `connectionTimeout` (30 s by default in HikariCP), and failed with `SQLTransientConnectionException`. The database CPU stayed low: the connections were idle-in-transaction, waiting on HTTP.

Metrics that pointed straight at it:

| Metric | Value during incident | Meaning |
|---|---|---|
| `hikaricp_connections_active` | 20 / 20 | Pool saturated |
| `hikaricp_connections_pending` | Hundreds | Threads waiting for a connection |
| `hikaricp_connections_acquire_seconds` p99 | ~30 s | Hitting connection timeout |
| PostgreSQL `pg_stat_activity` | Many `idle in transaction` | Connections held but not working |
| Trace span: `payment.authorize` | p99 ~8 s, inside DB span | Remote call within transaction |

The fix splits the work into short transactions around the remote call:

```java
@Service
public class CheckoutService {

    private final OrderTxService tx;          // separate bean so @Transactional proxies apply
    private final PaymentClient paymentClient;

    public OrderConfirmation checkout(CheckoutCommand cmd) {
        OrderId id = tx.createPending(cmd);                      // short tx #1
        PaymentResult result = paymentClient.authorize(cmd.payment()); // no connection held
        return tx.markAuthorized(id, result);                    // short tx #2
    }
}

@Service
public class OrderTxService {
    @Transactional
    public OrderId createPending(CheckoutCommand cmd) { /* insert with idempotency key */ return null; }

    @Transactional
    public OrderConfirmation markAuthorized(OrderId id, PaymentResult r) { /* update status */ return null; }
}
```

Plus a bounded timeout and circuit breaker on the client so a slow provider fails fast:

```yaml
resilience4j:
  timelimiter:
    instances:
      payment:
        timeout-duration: 2s
  circuitbreaker:
    instances:
      payment:
        failure-rate-threshold: 50
        slow-call-duration-threshold: 1500ms
        slow-call-rate-threshold: 50
        wait-duration-in-open-state: 20s
```

Splitting the transaction introduces a new state ("pending, payment unknown"), so we also added a reconciliation job that checks the provider for orders stuck in `PENDING` beyond a few minutes. Mentioning that trade-off is a strong senior signal.

## Full worked example answer (STAR)

**Situation.** "I was on the checkout team at a mid-sized e-commerce company. During a planned flash sale, our checkout error rate went from near zero to about 30% within five minutes, at our highest traffic of the quarter. Every failed checkout was lost revenue."

**Task.** "I was the on-call lead, so I owned restoring service, coordinating the response and, afterwards, making sure it didn't happen again."

**Action.** "First I declared a high-severity incident, opened a channel, and asked a colleague to own communication with the business and customer support, posting updates every 15 minutes. Looking at the dashboards, the HikariCP pool was at 20 of 20 with hundreds of pending requests, but database CPU was low, so I suspected connections were being held rather than queries being slow. I considered a rollback, but that morning's release also contained a pricing fix the sale depended on. So I mitigated in two steps: I disabled the recommendations call via a feature flag to free capacity, and scaled the service down slightly so the total number of connections stayed within the database limit. Errors dropped below 1% within about ten minutes. Then, with the bleeding stopped, I used tracing to find that the payment authorisation span sat inside the database transaction span — a refactor that morning had moved it there. The payment provider was slow under the sale load, so each request held a connection for seconds. We shipped a fix that same evening that split the transaction, with a 2-second timeout and a circuit breaker on the provider call."

**Result.** "Total customer impact was about 25 minutes. In the blameless postmortem, we agreed on four actions which I tracked to completion: an alert on pool pending connections, an ArchUnit rule forbidding HTTP clients in transactional services, a load test of checkout in the release pipeline before sale events, and a reconciliation job for pending payments. We had no recurrence across the next two sale events. Personally, I learned to resist the urge to debug first; ten minutes of mitigation saved far more than an hour of perfect diagnosis would have."

## Postmortem essentials

| Section | Content |
|---|---|
| Summary | One paragraph: what happened, impact, duration |
| Impact | Users affected, error rate, revenue estimate, SLO burn |
| Timeline | Timestamps from detection to resolution |
| Root cause and contributing factors | Technical cause plus why our process allowed it (no load test, no rule) |
| What went well / poorly | Honest, blameless |
| Action items | Owner, due date, priority — tracked like any other work |

"Blameless" means you ask *how did our system allow this?*, not *who did this?* The engineer who moved the call wasn't careless; nothing told them it was dangerous.

## Variants of this question

- "Tell me about a time you broke production." — Own it fully; focus on how you responded and what you changed.
- "Describe a time you had to make a decision with incomplete information." — The rollback vs feature-flag choice fits well.
- "Tell me about your most difficult debugging session." — Emphasise method: hypotheses, evidence, narrowing down.
- "How do you run on-call for your team?" — Rotations, runbooks, alert quality, postmortems.
- "Tell me about an incident involving another team." — Highlight coordination and shared ownership.

## Red flags

- Jumping straight into debugging while users are still impacted.
- Blaming a person or another team.
- No numbers: no duration, no error rate, no impact.
- Hero narrative — "I stayed up 36 hours" — instead of systemic improvement.
- No follow-up actions, or actions that were never completed.
- Being vague about your own role ("we did everything").

## Common follow-ups

- **Why not roll back immediately?** Usually the right default; here the release contained a sale-critical fix, and a flag plus scale-down was faster and lower risk. If those hadn't worked within a few minutes, rollback was next.
- **How did you choose the pool size?** Small pools usually outperform large ones; a common starting point is around core count × 2 on the DB side, divided across pods, then validated with load tests. Total connections across all pods must stay below `max_connections` minus headroom.
- **How would you detect it earlier?** Alerts on pool pending count and acquire time, SLO burn-rate alerts on checkout, and a pre-sale load test.
- **What was your communication cadence?** Fixed-interval updates (e.g., every 15 minutes) even when there's nothing new — silence is worse than "still investigating".

## Pitfalls

- Telling a story where you weren't actually responsible for anything.
- Too much technical detail and no explanation of decisions.
- Forgetting the human side: roles, communication, stakeholders.
- Choosing an incident with no meaningful lesson.
- Claiming you'd do nothing differently.
