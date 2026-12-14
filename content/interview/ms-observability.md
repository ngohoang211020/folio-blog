---
title: How do you make a distributed system observable? Logs, metrics, traces in practice.
topic: observability-security
kind: concept
difficulty: medium
tags: [observability, opentelemetry, sre, micrometer, prometheus, tracing, slo, structured-logging]
order: 50
spokenAnswer: >-
  For me, observability means I can answer new questions about production without shipping new code. I use the three
  signals together. Metrics drive alerts and dashboards. Mainly these are the RED metrics per endpoint, so request
  rate, error rate and latency percentiles. I add saturation signals too, like connection pool usage, thread pools, JVM
  memory and Kafka consumer lag. In Spring Boot, that is Micrometer exposed to Prometheus. Distributed tracing with
  OpenTelemetry passes the W3C trace context over HTTP and Kafka headers. So for a slow request, I can see exactly which
  hop or query took the time. Logs are structured JSON, and they always carry the trace id and span id. So I can jump
  from a trace straight to the logs of that request. For alerts, I define SLOs on symptoms that users feel. For example,
  ninety nine point nine percent of checkout requests succeed in under five hundred milliseconds. I page on error budget
  burn rate, not on CPU, and that keeps alert fatigue down. Every page links to a runbook and a dashboard. I watch two
  practical things closely. First, metric cardinality, so I never put user ids or raw URLs in labels. Second, context
  propagation across async boundaries like executors and Kafka. That is where traces usually break.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**Monitoring** tells you *whether* something is wrong. It answers questions you already know. **Observability** lets you find out *why*. It answers new questions, because you can connect signals together. In practice, for a Java/Spring setup, it looks like this:

- **Metrics** (Micrometer → Prometheus) give you cheap, aggregated numbers you can alert on.
- **Traces** (OpenTelemetry, W3C `traceparent`) show where time and errors go across services.
- **Logs** (structured JSON with `traceId`/`spanId`) give you the detail of one event.
- **Profiles** (JFR, async-profiler, Pyroscope) show CPU and allocation hot spots.
- **SLOs + burn-rate alerts** make sure humans get paged only for pain that users can see.

The glue is **correlation**. The same trace id shows up in spans, log lines, and metric exemplars.

## The signals and what they cost

| Signal | Answers | Cost driver | Retention typical |
|---|---|---|---|
| Metrics | Is it broken? How much? What is the trend? | Number of time series (cardinality) | Months |
| Traces | Where is the latency or the error, across hops? | Span volume, so you sample | Days |
| Logs | What exactly happened in this request? | Bytes ingested | Days to weeks |
| Profiles | Which code burns CPU or allocates memory? | Continuous sampling overhead (low, about 1-2%) | Days |

## Metrics: what to measure

For request-driven services, use **RED**: Rate, Errors, Duration (a histogram, not an average). For resources, use **USE**: Utilization, Saturation, Errors. The golden signals combine both: latency, traffic, errors, saturation.

For a Spring Boot service, these series give you the most value:

- `http_server_requests_seconds` (by `uri` template, `method`, `status`, `outcome`)
- `hikaricp_connections_active`, `hikaricp_connections_pending` (pool saturation shows up here first)
- `jvm_gc_pause_seconds`, `jvm_memory_used_bytes`, `jvm_threads_live`
- `kafka_consumer_fetch_manager_records_lag_max`, or the lag metric from your exporter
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

**Cardinality** is the classic way the monitoring system itself goes down. The series count is the product of all label values. Put a `userId` label on a timer with 30 histogram buckets and 1 million users, and you get 30 million series. Keep labels bounded (status class, endpoint template, region). If you want to link to one example request, use **exemplars**. They attach a sample trace id to a histogram bucket.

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

- The W3C `traceparent` header carries the trace id, the parent span id, and a sampling flag. Every hop creates child spans.
- Spring Boot 3 uses **Micrometer Tracing** with an OpenTelemetry bridge. `RestClient`, `WebClient`, `KafkaTemplate`, and JDBC (through datasource-micrometer or the agent) are instrumented. Another option is the **OpenTelemetry Java agent**. It instruments your app automatically, with no code changes.
- The default sampling in Boot is 10% (`management.tracing.sampling.probability=0.1`). For production, use **tail-based sampling** in the OpenTelemetry Collector. It keeps 100% of errors and slow traces, plus a small percentage of the rest.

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

**Where context gets lost:** custom `ExecutorService`s (wrap them with `ContextExecutorService` or use `ContextSnapshot`), `CompletableFuture.supplyAsync` without an executor, reactive chains without context propagation turned on, hand-written Kafka consumers, and batch jobs. Virtual threads carry context fine when the executor is context-aware.

## Logs: structured and correlated

```json
{"@timestamp":"2026-12-13T10:15:02.114Z","level":"ERROR","service":"payment",
 "traceId":"4bf92f3577b34da6a3ce929d0e0e4736","spanId":"00f067aa0ba902b7",
 "message":"PSP authorization failed","orderId":"o-8812","pspCode":"do_not_honor"}
```

- Spring Boot 3.4+ has structured logging built in (`logging.structured.format.console=ecs` or `logstash`). Older versions use the logstash-logback-encoder. Micrometer Tracing puts trace ids in the MDC for you.
- Log events, not chatter. Write one line per meaningful state change or failure, with ids as fields.
- Never log secrets, tokens, full card numbers, or personal data you do not need. Mask them in the encoder.
- Sample or rate-limit noisy debug logs. Logs are usually the biggest part of your observability bill.

## SLOs and alerting

An **SLI** is the ratio of good events to all events. For example: "checkout requests that return non-5xx within 500 ms". An **SLO** sets a target over a window, for example 99.9% over 30 days. The **error budget** is what is left over. 0.1% of 30 days is about 43 minutes of full outage, or the same amount of bad requests.

**Burn rate** is how fast you spend the budget compared to the plan. Here is a common multi-window scheme:

| Severity | Burn rate | Long window | Short window | Budget consumed |
|---|---|---|---|---|
| Page | 14.4x | 1 h | 5 min | ~2% in one hour |
| Page | 6x | 6 h | 30 min | ~5% in six hours |
| Ticket | 1x | 3 days | 6 h | ~10% in three days |

The short window lets the alert reset quickly once the problem is fixed. Alert on symptoms (users failing), not on causes (CPU at 80%). This is the single biggest cure for alert fatigue. Cause-level metrics belong on dashboards that you use during an investigation.

## Putting it together: an investigation

1. A page fires: "checkout SLO burn rate 14x".
2. The dashboard shows p99 of `POST /checkout` went up from 300 ms to 4 s. The errors are timeouts.
3. An exemplar on the slow bucket opens a trace. It shows 3.8 s spent waiting for a `hikaricp` connection in the Inventory service.
4. The Inventory dashboard shows `hikaricp_connections_pending` is high. One query's span duration jumped after a deploy.
5. Logs filtered by that trace id show a warning about the new query plan. You roll back.

Your mean time to resolution depends on how few clicks steps 2 to 5 take.

## Production story

A team had 400 alerts, mostly on CPU, memory, and single pod restarts. The on-call engineer got paged about 30 times a week. Even so, customers still reported outages first. The team replaced those alerts with eight SLO burn-rate alerts that covered the main user journeys. They moved resource alerts to tickets. They made the trace id required in all logs, and they turned on tail sampling to keep every error trace. Pages dropped to about three a week. The median time to find the failing component went from around 40 minutes to under 10. Why? Every page linked to a dashboard and an example trace.

## Common follow-ups

- **"Averages or percentiles?"** Percentiles from histograms. You cannot average percentiles across pods. Instead, add up the histogram buckets and compute the quantile after that.
- **"Push or pull metrics?"** Prometheus pulls `/actuator/prometheus`. Short-lived jobs push through OTLP or Pushgateway. With OpenTelemetry, pushing OTLP to a collector is more and more common.
- **"How do you trace through Kafka?"** Put `traceparent` into the record headers when you produce, and read it when you consume. Spring Kafka does this when observation is on (`spring.kafka.template.observation-enabled=true`, and the same setting for the listener).
- **"What is the overhead?"** Metrics cost almost nothing. Tracing adds microseconds per span, plus the export cost, and sampling controls that. JFR in continuous mode uses around 1% CPU.
- **"Logs vs events?"** Wide structured events (one rich record per request) can replace many log lines. They support high-cardinality queries in tools that are built for it.

## Pitfalls

- High-cardinality metric labels (user id, a raw path with ids, an exception message).
- Alerting on causes instead of symptoms, and alerts with no runbooks.
- Broken trace propagation across thread pools and message brokers.
- Logs with no correlation ids, or unstructured logs that need regex to query.
- Keeping 100% of traces at scale with no sampling plan, and then turning tracing off because of the cost.
- Health checks that call downstream dependencies. Then one slow dependency restarts every pod.
