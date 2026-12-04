---
title: "DevOps & SRE Playbook (Part 3): Observability (Logs, Metrics, Traces & OpenTelemetry)"
excerpt: "Connecting structured JSON logs, Prometheus RED metrics, and distributed traces with W3C Trace Context and the OpenTelemetry Collector."
category: "devops"
tags:
  - observability
  - opentelemetry
  - prometheus
  - tracing
status: "published"
series: "DevOps & SRE Playbook"
part: 3
createdAt: "2026-12-03T04:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** **Metrics** tell you *something is broken*, **Traces** tell you *where latency/errors happen across hops*, and **Logs** tell you *why*—unified by **OpenTelemetry** and a shared `traceId`.

## The Three Pillars of Observability

| Pillar | What It Captures | Best Metric Pattern | Storage / Tooling |
| :--- | :--- | :--- | :--- |
| **Metrics** | Cheap numeric time-series aggregations | **RED** (**R**ate, **E**rrors, **D**uration) & **USE** | Prometheus, VictoriaMetrics, Grafana |
| **Traces** | End-to-end request spans across services | W3C `traceparent` header propagation | Jaeger, Grafana Tempo |
| **Logs** | High-detail structured JSON events | Always attach `traceId` & `spanId` | Loki, OpenSearch / Elasticsearch |

```mermaid
flowchart LR
    SvcA["Service A (OTel SDK / Agent)"] -->|OTLP| Coll["OpenTelemetry Collector"]
    SvcB["Service B (Propagated traceparent)"] -->|OTLP| Coll
    Coll --> Prom["Metrics -> Prometheus"]
    Coll --> Tempo["Traces -> Tempo / Jaeger"]
    Coll --> Loki["Logs -> Loki"]
```

## Cardinality Trap & Sampling

- **Never put unbounded IDs (`userId`, `orderId`, `requestId`) into Prometheus metric labels!** High-cardinality labels explode time-series memory and crash Prometheus. Put high-cardinality IDs in **Logs** and **Trace span attributes** instead.
- **Trace Sampling**: At high QPS, use head or tail-based sampling (`5%` baseline + `100%` of errors and slow >1s requests) in the OTel Collector.

```yaml
# OpenTelemetry Collector Pipeline Snippet
receivers:
  otlp:
    protocols:
      grpc: {}
processors:
  batch: {}
exporters:
  otlp/tempo:
    endpoint: tempo:4317
service:
  pipelines:
    traces:
      receivers: [otlp]
      processors: [batch]
      exporters: [otlp/tempo]
```

## Recommended Sources

- [OpenTelemetry Official Documentation](https://opentelemetry.io/docs/)
- [Prometheus Best Practices — Instrumentation & Labels](https://prometheus.io/docs/practices/instrumentation/)
