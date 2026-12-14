---
title: "DevOps & SRE Playbook (Part 4): Google SRE (SLIs, SLOs, Error Budgets & Postmortems)"
excerpt: "How to use Google's Site Reliability Engineering framework: define SLIs and SLOs, manage error budgets, set burn-rate alerts, and run blameless postmortems."
category: "devops"
tags:
  - sre
  - sli
  - slo
  - error-budget
  - google-sre
status: "published"
series: "DevOps & SRE Playbook"
part: 4
createdAt: "2026-12-03T04:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Perfection costs too much. Define **SLIs** that measure what users feel. Set realistic **SLOs** (like 99.9%). Then use the rest, the **Error Budget** ($100\% - \text{SLO}$), to balance shipping speed against reliability work.

## Google SRE Core Vocabulary

- **SLI (Service Level Indicator)**: A number you measure. It is the ratio of good events to all valid events. For example: the percentage of HTTP requests that return `< 500` in under `300ms`.
- **SLO (Service Level Objective)**: The target percentage over a rolling window. For example: `99.9%` over 30 days.
- **SLA (Service Level Agreement)**: The legal or business contract, with financial penalties if you miss it. Always make your internal target stricter (`SLO 99.95%`) than the external one (`SLA 99.9%`). This way you react before you break the contract.
- **Error Budget**: $100\% - \text{SLO}$. Say you have a 30-day $99.9\%$ SLO. Your error budget is **$0.1\%$**. That is about $\approx 43.2$ minutes of full downtime, or $0.1\%$ of requests failing.

```mermaid
flowchart LR
    SLI["Measure SLI (Good / Total Requests)"] --> Budget{"Error Budget Healthy?"}
    Budget -- "Yes (Remaining > 0)" --> Ship["Ship Features Fast"]
    Budget -- "No (Burn Rate Spike / Exhausted)" --> Freeze["Freeze Releases -> Fix Reliability"]
```

## Multi-Window Burn-Rate Alerting

If you page engineers every time CPU hits 80%, they get alert fatigue. They start to ignore alerts. Instead, page **only when the Error Budget is burning fast**:
- **Fast burn (page right away)**: You use 2% of the 30-day budget in 1 hour. That is a `14.4×` burn rate.
- **Slow burn (Slack message or ticket)**: You use 5% of the budget over 6 hours.

## Blameless Postmortems

After a P1 outage, Google SRE says to run **blameless postmortems**. You assume engineers acted on the best information they had at the time. Your action items focus on **systemic safeguards**, like missing timeouts, missing Canary checks, or no rate limits. You never blame a person.

## Recommended Sources

- [Google SRE Book — Service Level Objectives](https://sre.google/sre-book/service-level-objectives/)
- [Google SRE Workbook — Alerting on SLOs](https://sre.google/workbook/alerting-on-slos/)
