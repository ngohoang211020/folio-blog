---
title: How do you make a distributed system observable? Logs, metrics, traces in practice.
topic: observability-security
kind: concept
difficulty: medium
tags: [observability, opentelemetry, sre]
order: 50
spokenAnswer: >-
  I use the three signals together. Metrics for alerting and dashboards, especially the RED metrics, rate, errors and
  duration percentiles per endpoint, plus saturation like pool usage and consumer lag, exposed with Micrometer to
  Prometheus. Distributed traces with OpenTelemetry, propagating the trace context over HTTP and Kafka headers, so I can see
  where latency comes from across services. Structured JSON logs that include the trace id, so I can jump from a trace to
  its logs. Alerts are based on SLOs and error budgets, burn-rate alerts on user-facing symptoms, not on CPU, to avoid alert
  fatigue. Every alert links to a runbook. And I watch cardinality: user ids in metric labels will blow up Prometheus.
createdAt: 2026-12-13T00:00:00.000Z
---

| Signal | Tooling | Use |
|---|---|---|
| Metrics | Micrometer → Prometheus/Grafana | RED/USE dashboards, SLO alerts |
| Traces | OpenTelemetry (agent or Micrometer Tracing) → Tempo/Jaeger | cross-service latency, dependencies |
| Logs | JSON (Logback encoder) → Loki/ELK | details, with `traceId`/`spanId` in MDC |
| Profiles | JFR / Pyroscope | CPU & allocation hot spots |

## SLO-based alerting
- SLI: % requests < 300 ms and non-5xx. SLO: 99.9 % / 30 days → error budget 43 min.
- Multi-window burn-rate alerts (e.g. 14.4× over 1h & 5m) → page; slow burns → ticket.

## Practices
- Propagate context through async boundaries (Kafka headers, `@Async` executors, virtual threads).
- Avoid high-cardinality labels (user id, raw URL) in metrics → use exemplars to link to traces.
- Spring Boot 3: `management.tracing.sampling.probability`, `/actuator/prometheus`, `@Observed`.
