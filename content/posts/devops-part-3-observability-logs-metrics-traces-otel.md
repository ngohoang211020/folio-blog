---
title: "DevOps & SRE Playbook (Part 3): Observability (Logs, Metrics, Traces & OpenTelemetry)"
excerpt: "How to connect structured JSON logs, Prometheus RED metrics, and distributed traces using W3C Trace Context and the OpenTelemetry Collector."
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
> **TL;DR:** **Metrics** tell you *something is broken*. **Traces** tell you *where the latency or errors happen across hops*. **Logs** tell you *why*. **OpenTelemetry** and a shared `traceId` tie all three together.

## The Three Pillars of Observability

| Pillar | What It Captures | Best Metric Pattern | Storage / Tooling |
| :--- | :--- | :--- | :--- |
| **Metrics** | Cheap numbers, aggregated over time (time series) | **RED** (**R**ate, **E**rrors, **D**uration) & **USE** | Prometheus, VictoriaMetrics, Grafana |
| **Traces** | Spans for one request, end to end, across services | Pass the W3C `traceparent` header along | Jaeger, Grafana Tempo |
| **Logs** | Detailed, structured JSON events | Always attach `traceId` & `spanId` | Loki, OpenSearch / Elasticsearch |

```mermaid
flowchart LR
    SvcA["Service A (OTel SDK / Agent)"] -->|OTLP| Coll["OpenTelemetry Collector"]
    SvcB["Service B (Propagated traceparent)"] -->|OTLP| Coll
    Coll --> Prom["Metrics -> Prometheus"]
    Coll --> Tempo["Traces -> Tempo / Jaeger"]
    Coll --> Loki["Logs -> Loki"]
```

## Cardinality Trap & Sampling

- **Never put unbounded IDs (`userId`, `orderId`, `requestId`) into Prometheus metric labels.** Here's why. Every unique label value creates a new time series. These are high-cardinality labels (labels with very many possible values). They make time-series memory explode, and Prometheus crashes. Put high-cardinality IDs in **Logs** and **Trace span attributes** instead.
- **Trace Sampling**: At high QPS, you cannot keep every trace. Use head-based or tail-based sampling in the OTel Collector. A good setup keeps a `5%` baseline, plus `100%` of errors and slow requests (>1s).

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
