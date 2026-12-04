---
title: "DevOps & SRE Playbook (Part 4): Google SRE (SLIs, SLOs, Error Budgets & Postmortems)"
excerpt: "Applying Google's Site Reliability Engineering framework: defining SLIs/SLOs, managing error budgets, burn-rate alerts, and blameless postmortems."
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
> **TL;DR:** Perfection is too expensive. Define user-centric **SLIs**, set realistic **SLOs** (like 99.9%), and use the remaining **Error Budget** ($100\% - \text{SLO}$) to balance shipping speed against reliability work.

## Google SRE Core Vocabulary

- **SLI (Service Level Indicator)**: A quantitative ratio of good events over total valid events (e.g., percentage of HTTP requests returning `< 500` under `300ms`).
- **SLO (Service Level Objective)**: The target percentage over a rolling window (e.g., `99.9%` over 30 days).
- **SLA (Service Level Agreement)**: The legal/business contract with financial penalties—always stricter internally (`SLO 99.95%`) than externally (`SLA 99.9%`) so you react before breaching contracts.
- **Error Budget**: $100\% - \text{SLO}$. For a 30-day $99.9\%$ SLO, your error budget is **$0.1\%$** ($\approx 43.2$ minutes of complete downtime or $0.1\%$ failed requests).

```mermaid
flowchart LR
    SLI["Measure SLI (Good / Total Requests)"] --> Budget{"Error Budget Healthy?"}
    Budget -- "Yes (Remaining > 0)" --> Ship["Ship Features Fast"]
    Budget -- "No (Burn Rate Spike / Exhausted)" --> Freeze["Freeze Releases -> Fix Reliability"]
```

## Multi-Window Burn-Rate Alerting

Paging engineers when CPU hits 80% creates alert fatigue. Instead, page **only when the Error Budget is burning rapidly**:
- **Fast burn (Page immediately)**: Consuming 2% of the 30-day budget in 1 hour (a `14.4×` burn rate).
- **Slow burn (Slack/Ticket)**: Consuming 5% of the budget over 6 hours.

## Blameless Postmortems

After a P1 outage, Google SRE prescribes **blameless postmortems**: assume engineers acted with the best information available at the time. Focus action items on **systemic safeguards** (missing timeouts, absent Canary checks, lack of rate limits), never blaming individuals.

## Recommended Sources

- [Google SRE Book — Service Level Objectives](https://sre.google/sre-book/service-level-objectives/)
- [Google SRE Workbook — Alerting on SLOs](https://sre.google/workbook/alerting-on-slos/)
