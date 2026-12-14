---
title: Tell me about a major production incident you handled.
topic: behavioral
kind: concept
difficulty: medium
tags: [star, incident, ownership, on-call, postmortem, observability, hikaricp]
order: 20
spokenAnswer: >-
  During a flash sale, our checkout error rate jumped from almost zero to about thirty percent within a few minutes. I
  was the on-call lead. So my job was to restore service first, and find the root cause second. I declared an incident,
  opened a channel, and asked a teammate to handle status updates so I could focus. The dashboards showed the HikariCP
  connection pool was fully used. Requests were timing out while they waited for a connection. But the database itself
  was not under heavy load. That told me connections were being held. It did not mean queries were slow. To mitigate, I
  turned on a feature flag that disabled a non-critical recommendations call. I also reduced the number of replicas a
  little, so we stopped overloading the database connection limit. The error rate dropped below one percent within
  about ten minutes. Then I dug into traces and found the root cause. A release that morning had moved the call to our
  payment provider inside a database transaction. So when the provider slowed down, every request held a connection for
  seconds. We moved the call outside the transaction. We added an alert on pool saturation, and an architecture test
  that blocks HTTP clients inside transactional services. I ran a blameless postmortem, and we had no repeat in the next
  two sale events.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Interviewers use this question to see how you behave **under pressure, with incomplete information**. The ideal story goes like this:

1. **Detect and declare.** See the impact, open an incident, and assign roles.
2. **Mitigate before you look for the root cause.** Roll back, flip a feature flag, scale, or shed load.
3. **Communicate.** Give regular, factual updates to stakeholders.
4. **Diagnose with data.** Use metrics, traces, logs and thread dumps. Form hypotheses and test them.
5. **Fix and prevent.** Ship the real fix, plus alerts, tests or guardrails, and a blameless postmortem.

Lead with numbers (error rate, duration, users affected). End with what changed in the system, not "I worked all night".

## What the interviewer is evaluating

| Signal | Strong evidence |
|---|---|
| Calm prioritization | Stopped the bleeding before deep debugging |
| Technical depth | Read pool metrics, traces, GC and thread dumps correctly |
| Communication | Status updates, clear roles, stakeholders kept informed |
| Ownership | Followed through on action items, not just the hotfix |
| Learning culture | Blameless postmortem, fixes at the system level |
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

A larger incident usually has these roles. The **incident commander** decides and coordinates. The **operations lead** has hands on the keyboard. The **communications lead** handles the status page and stakeholders. The **scribe** keeps the timeline. On a small team, one person may hold several roles. But say clearly who did what.

## Mitigation options ranked by speed and risk

| Option | Typical time | When to use |
|---|---|---|
| Roll back the last deploy | Minutes | The incident started right after a release |
| Toggle a feature flag | Seconds | You can point to a faulty or non-critical feature |
| Shed load / rate-limit | Minutes | Overload. Protect the core path |
| Scale out or in | Minutes | A capacity issue (careful: scaling out can make DB connection pressure worse) |
| Fail over region / replica | Minutes to tens of minutes | Infrastructure failure |
| Hotfix | Tens of minutes or more | Only when none of the above is possible |

Here is a senior detail. In this story, scaling **out** would have made things worse. More pods meant more connection pools fighting for the database's `max_connections`.

## Under the hood: why the pool ran out

The release added this pattern:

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

Each pod had a HikariCP pool of 20 connections, and the provider answered in ~8 s. So each pod could finish about 20 / 8 = **2.5 checkouts per second**. That is far below peak traffic. Requests queued for a connection. They hit `connectionTimeout` (30 s by default in HikariCP) and failed with `SQLTransientConnectionException`. The database CPU stayed low. The connections were idle-in-transaction, waiting on HTTP.

These metrics pointed straight at it:

| Metric | Value during incident | Meaning |
|---|---|---|
| `hikaricp_connections_active` | 20 / 20 | The pool is saturated |
| `hikaricp_connections_pending` | Hundreds | Threads are waiting for a connection |
| `hikaricp_connections_acquire_seconds` p99 | ~30 s | Requests hit the connection timeout |
| PostgreSQL `pg_stat_activity` | Many `idle in transaction` | Connections are held but not working |
| Trace span: `payment.authorize` | p99 ~8 s, inside the DB span | A remote call within a transaction |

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

We also added a bounded timeout and a circuit breaker on the client, so a slow provider fails fast:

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

Splitting the transaction adds a new state ("pending, payment unknown"). So we also added a reconciliation job. It checks with the provider for orders stuck in `PENDING` for more than a few minutes. If you mention this trade-off, it is a strong senior signal.

## Full worked example answer (STAR)

**Situation.** "I was on the checkout team at a mid-sized e-commerce company. During a planned flash sale, our checkout error rate went from near zero to about 30% within five minutes. It was our highest traffic of the quarter. Every failed checkout was lost revenue."

**Task.** "I was the on-call lead. So I owned restoring service and coordinating the response. Afterwards, I owned making sure it didn't happen again."

**Action.** "First, I declared a high-severity incident and opened a channel. I asked a colleague to own communication with the business and customer support, with updates every 15 minutes. On the dashboards, the HikariCP pool was at 20 of 20, with hundreds of pending requests. But database CPU was low. So I suspected connections were being held, not that queries were slow. I thought about a rollback. But that morning's release also had a pricing fix the sale depended on. So I mitigated in two steps. I turned off the recommendations call with a feature flag to free capacity. And I scaled the service down a little, so the total number of connections stayed within the database limit. Errors dropped below 1% within about ten minutes. With the bleeding stopped, I used tracing. I found that the payment authorization span sat inside the database transaction span. A refactor that morning had moved it there. The payment provider was slow under the sale load, so each request held a connection for seconds. That same evening, we shipped a fix that split the transaction. It had a 2-second timeout and a circuit breaker on the provider call."

**Result.** "Total customer impact was about 25 minutes. In the blameless postmortem, we agreed on four actions, and I tracked them to completion. An alert on pool pending connections. An ArchUnit rule that forbids HTTP clients in transactional services. A load test of checkout in the release pipeline before sale events. And a reconciliation job for pending payments. We had no repeat across the next two sale events. For me, I learned to resist the urge to debug first. Ten minutes of mitigation saved far more than an hour of perfect diagnosis would have."

## Postmortem essentials

| Section | Content |
|---|---|
| Summary | One paragraph: what happened, the impact, how long it lasted |
| Impact | Users affected, error rate, revenue estimate, SLO burn |
| Timeline | Timestamps from detection to resolution |
| Root cause and contributing factors | The technical cause, plus why our process allowed it (no load test, no rule) |
| What went well / poorly | Honest and blameless |
| Action items | Owner, due date, priority. Tracked like any other work |

"Blameless" means you ask *how did our system allow this?* You don't ask *who did this?* The engineer who moved the call was not careless. Nothing told them it was dangerous.

## Variants of this question

- "Tell me about a time you broke production." Own it fully. Focus on how you responded and what you changed.
- "Describe a time you had to make a decision with incomplete information." The rollback vs feature-flag choice fits well.
- "Tell me about your most difficult debugging session." Stress the method: hypotheses, evidence, narrowing down.
- "How do you run on-call for your team?" Rotations, runbooks, alert quality, postmortems.
- "Tell me about an incident involving another team." Highlight coordination and shared ownership.

## Red flags

- Jumping straight into debugging while users are still affected.
- Blaming a person or another team.
- No numbers. No duration, no error rate, no impact.
- A hero story ("I stayed up 36 hours") instead of a system improvement.
- No follow-up actions, or actions that were never finished.
- Being vague about your own role ("we did everything").

## Common follow-ups

- **Why not roll back right away?** That is usually the right default. Here, the release had a fix the sale needed. A flag plus a scale-down was faster and less risky. If those had not worked within a few minutes, rollback was next.
- **How did you choose the pool size?** Small pools usually do better than large ones. A common starting point is around core count × 2 on the DB side, split across pods. Then you validate it with load tests. The total connections across all pods must stay below `max_connections` minus some headroom.
- **How would you detect it earlier?** Alerts on the pool pending count and acquire time, SLO burn-rate alerts on checkout, and a load test before the sale.
- **What was your communication cadence?** Updates at fixed intervals (for example, every 15 minutes), even when there is nothing new. Silence is worse than "still investigating".

## Pitfalls

- Telling a story where you weren't really responsible for anything.
- Too much technical detail, and no explanation of your decisions.
- Forgetting the human side: roles, communication, stakeholders.
- Choosing an incident with no real lesson.
- Saying you would do nothing differently.
