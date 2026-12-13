---
title: How do you make a distributed system observable? Logs, metrics, traces in practice.
topic: observability-security
kind: concept
difficulty: medium
tags: [observability, opentelemetry, sre, micrometer, prometheus, tracing, slo, structured-logging]
order: 50
spokenAnswer: >-
  I treat observability as being able to answer new questions about production without shipping new code, and I use
  the three signals together. Metrics drive alerting and dashboards, mainly the RED metrics per endpoint, so request
  rate, error rate and latency percentiles, plus saturation signals like connection pool usage, thread pools, JVM memory
  and Kafka consumer lag. In Spring Boot that is Micrometer exposed to Prometheus. Distributed tracing with
  OpenTelemetry propagates the W3C trace context over HTTP and Kafka headers, so for a slow request I can see exactly
  which hop or query took the time. Logs are structured JSON and always carry the trace id and span id, so I can jump
  from a trace straight to the logs of that request. For alerting I define SLOs on user-facing symptoms, like ninety
  nine point nine percent of checkout requests succeed under five hundred milliseconds, and I page on error budget burn
  rate rather than on CPU, which keeps alert fatigue down. Every page links to a runbook and a dashboard. Two practical
  things I watch closely are metric cardinality, never put user ids or raw URLs in labels, and context propagation
  across async boundaries like executors and Kafka, which is where traces usually break.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**Monitoring** tells you *whether* something is wrong (known questions). **Observability** lets you find out *why* (new questions) by correlating signals. In practice for a Java/Spring estate:

- **Metrics** (Micrometer → Prometheus) for cheap, aggregated, alertable numbers.
- **Traces** (OpenTelemetry, W3C `traceparent`) for where time and errors go across services.
- **Logs** (structured JSON with `traceId`/`spanId`) for the detail of one event.
- **Profiles** (JFR, async-profiler, Pyroscope) for CPU and allocation hot spots.
- **SLOs + burn-rate alerts** so humans are paged only for user-visible pain.

The glue is **correlation**: the same trace id in spans, log lines and metric exemplars.

## The signals and what they cost

| Signal | Answers | Cost driver | Retention typical |
|---|---|---|---|
| Metrics | Is it broken? How much? Trend? | Number of time series (cardinality) | Months |
| Traces | Where is latency or the error, across hops? | Span volume, so sample | Days |
| Logs | What exactly happened in this request? | Bytes ingested | Days to weeks |
| Profiles | Which code burns CPU or allocates? | Continuous sampling overhead (low, ~1-2%) | Days |

## Metrics: what to measure

**RED** for request-driven services: Rate, Errors, Duration (histogram, not average). **USE** for resources: Utilization, Saturation, Errors. Golden signals combine the two: latency, traffic, errors, saturation.

For a Spring Boot service, the high-value series are:

- `http_server_requests_seconds` (by `uri` template, `method`, `status`, `outcome`)
- `hikaricp_connections_active`, `hikaricp_connections_pending` (pool saturation shows up here first)
- `jvm_gc_pause_seconds`, `jvm_memory_used_bytes`, `jvm_threads_live`
- `kafka_consumer_fetch_manager_records_lag_max` or your exporter's lag metric
- Business metrics: `orders_placed_total`, `payment_failures_total{reason}`

```java
@Component
@RequiredArgsConstructor
class CheckoutMetrics {
    private final MeterRegistry registry;

    void recordPayment(String provider, boolean ok, Duration took) {
        Timer.builder("payment.authorize")
             .tag("provider", provider)            // low cardinality: a handful of values
             .tag("outcome", ok ? "success" : "failure")
             .publishPercentileHistogram()         // server-side percentiles in Prometheus
             .register(registry)
             .record(took);
    }
}
```

**Cardinality** is the classic outage of the monitoring system itself. Series count = product of label values. A `userId` label on a timer with 30 histogram buckets and 1 million users is 30 million series. Keep labels bounded (status class, endpoint template, region), and use **exemplars** to attach a sample trace id to a histogram bucket instead.

## Traces: how propagation works

```mermaid
sequenceDiagram
    participant GW as API Gateway
    participant O as Order service
    participant K as Kafka
    participant P as Payment service
    GW->>O: HTTP, traceparent 00-abc...-01
    O->>O: span "POST /orders", child spans for JDBC
    O->>K: produce, traceparent copied into record headers
    K->>P: consume, new span linked to same trace abc
    P-->>P: span "authorize", HTTP client span to PSP
```

- The W3C `traceparent` header carries trace id, parent span id and sampling flag. Every hop creates child spans.
- Spring Boot 3 uses **Micrometer Tracing** with an OpenTelemetry bridge; `RestClient`, `WebClient`, `KafkaTemplate` and JDBC (via datasource-micrometer or the agent) are instrumented. Alternatively the **OpenTelemetry Java agent** auto-instruments without code changes.
- Default sampling in Boot is 10% (`management.tracing.sampling.probability=0.1`). For production, **tail-based sampling** in the OpenTelemetry Collector keeps 100% of errors and slow traces and a small percentage of the rest.

```yaml
management:
  tracing:
    sampling:
      probability: 1.0          # head sampling at the app; tail sampling in the collector
  otlp:
    tracing:
      endpoint: http://otel-collector:4318/v1/traces
  observations:
    key-values:
      service.team: checkout
```

```java
@Observed(name = "pricing.quote", contextualName = "quote-price")   // timer + span in one
public Quote quote(Cart cart) { ... }
```

**Where context gets lost:** custom `ExecutorService`s (wrap with `ContextExecutorService` or use `ContextSnapshot`), `CompletableFuture.supplyAsync` without an executor, reactive chains without context propagation enabled, hand-rolled Kafka consumers, and batch jobs. Virtual threads carry context fine when the executor is context-aware.

## Logs: structured and correlated

```json
{"@timestamp":"2026-12-13T10:15:02.114Z","level":"ERROR","service":"payment",
 "traceId":"4bf92f3577b34da6a3ce929d0e0e4736","spanId":"00f067aa0ba902b7",
 "message":"PSP authorization failed","orderId":"o-8812","pspCode":"do_not_honor"}
```

- Spring Boot 3.4+ has built-in structured logging (`logging.structured.format.console=ecs` or `logstash`); older versions use the logstash-logback-encoder. Trace ids are put in the MDC automatically by Micrometer Tracing.
- Log events, not chatter: one line per meaningful state change or failure, with ids as fields.
- Never log secrets, tokens, full card numbers or unnecessary personal data; mask at the encoder.
- Sample or rate-limit noisy debug logs; logs are usually the largest observability bill.

## SLOs and alerting

An **SLI** is a ratio of good events to all events, e.g. "checkout requests that return non-5xx within 500 ms". An **SLO** sets a target over a window, e.g. 99.9% over 30 days. The **error budget** is the remainder: 0.1% of 30 days is about 43 minutes of full outage, or an equivalent number of bad requests.

**Burn rate** is how fast you are spending the budget relative to plan. A common multi-window scheme:

| Severity | Burn rate | Long window | Short window | Budget consumed |
|---|---|---|---|---|
| Page | 14.4x | 1 h | 5 min | ~2% in one hour |
| Page | 6x | 6 h | 30 min | ~5% in six hours |
| Ticket | 1x | 3 days | 6 h | ~10% in three days |

The short window makes the alert reset quickly once the problem is fixed. Alerting on symptoms (users failing) instead of causes (CPU 80%) is the single biggest cure for alert fatigue. Cause-level metrics belong on dashboards used during investigation.

## Putting it together: an investigation

1. Page: "checkout SLO burn rate 14x".
2. Dashboard: p99 of `POST /checkout` up from 300 ms to 4 s; errors are timeouts.
3. Exemplar on the slow bucket opens a trace: 3.8 s spent waiting in `hikaricp` connection acquisition in Inventory service.
4. Inventory dashboard: `hikaricp_connections_pending` high, one query's span duration jumped after a deploy.
5. Logs filtered by that trace id show the new query plan warning; rollback.

Mean time to resolution depends on how few clicks steps 2 to 5 take.

## Production story

A team had 400 alerts, mostly on CPU, memory and individual pod restarts, and the on-call engineer was paged about 30 times a week while customers still reported outages first. They replaced them with eight SLO burn-rate alerts covering the main user journeys, moved resource alerts to tickets, enforced trace id in all logs, and enabled tail sampling to keep every error trace. Pages fell to about three a week, and the median time to find the failing component went from around 40 minutes to under 10, because every page linked to a dashboard and an example trace.

## Common follow-ups

- **"Averages or percentiles?"** Percentiles from histograms. You cannot average percentiles across pods; aggregate histogram buckets and compute the quantile afterwards.
- **"Push or pull metrics?"** Prometheus pulls `/actuator/prometheus`; short-lived jobs push via OTLP or Pushgateway. With OpenTelemetry, OTLP push to a collector is increasingly common.
- **"How do you trace through Kafka?"** Inject `traceparent` into record headers on produce and extract on consume; Spring Kafka does this when observation is enabled (`spring.kafka.template.observation-enabled=true`, and the listener equivalent).
- **"What is the overhead?"** Metrics are negligible; tracing adds microseconds per span plus export cost, controlled by sampling; JFR in continuous mode is around 1% CPU.
- **"Logs vs events?"** Wide structured events (one rich record per request) can replace many log lines and support high-cardinality queries in tools built for it.

## Pitfalls

- High-cardinality metric labels (user id, raw path with ids, exception message).
- Alerting on causes instead of symptoms, and alerts without runbooks.
- Broken trace propagation across thread pools and message brokers.
- Logs without correlation ids, or unstructured logs that need regex to query.
- 100% trace retention at scale with no sampling strategy, then turning tracing off due to cost.
- Health checks that call downstream dependencies, so one slow dependency restarts every pod.
