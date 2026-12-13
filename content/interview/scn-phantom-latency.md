---
title: "Debugging Phantom Latency: tracing shows A's call to B took 500 ms, but B's own span is only 15 ms. Where did 485 ms go?"
topic: observability-security
kind: concept
difficulty: hard
tags: [scenario, tracing, latency, gc, connection-pool, tls, kubernetes, opentelemetry]
order: 20
spokenAnswer: >-
  The gap is everything between the moment A's client span starts and the moment B's server span starts, plus the same
  on the way back. So I think of it as a pipeline and check each stage. On A's side, the most common culprit is waiting
  for a free connection in the HTTP client pool, because the client span usually starts before the pool acquire. Then
  connection setup when keep-alive isn't working, DNS, TCP and a TLS handshake, and hidden retries inside the client
  library. In the middle there's the load balancer, an Envoy sidecar on both ends, and possibly a cross-zone hop. On B's
  side, before its span begins, the request can sit in the accept backlog or in Tomcat's queue waiting for a worker
  thread. And on either JVM, a stop-the-world GC pause or CPU throttling from a Kubernetes CPU limit freezes everything,
  including the timers. To find it, I don't guess. I check whether it's every call or only some pods or only the first
  call after idle, then line up pool acquire metrics, Envoy access logs with upstream service time, GC logs, Tomcat
  thread metrics and the container's throttled seconds at that exact timestamp. Then I instrument the gap permanently,
  for example a span for connection acquire, so next time the trace explains itself.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A client span measures **from the caller's perspective**: everything from "I decided to call B" to "I have the response parsed". The server span measures **only B's instrumented handler**. The 485 ms lives in the layers between them: client-side queueing and connection setup, the network and proxies, server-side queueing before the handler, and process-wide pauses (GC, CPU throttling) on either side. Diagnose by correlating timestamps across layers and by looking at the *shape* of the problem (always, sometimes, after idle, specific pods). Fix by removing the cause and by adding spans for the invisible stages.

## Anatomy of a client span

```mermaid
sequenceDiagram
  participant A as Service A (client span)
  participant P as A pool / DNS / TLS
  participant E1 as A sidecar
  participant LB as Network / LB
  participant E2 as B sidecar
  participant Q as B accept + Tomcat queue
  participant H as B handler (server span 15 ms)
  A->>P: acquire connection (wait?)
  P->>E1: DNS, TCP, TLS (if new)
  E1->>LB: mTLS, routing
  LB->>E2: cross-AZ hop?
  E2->>Q: wait for worker thread?
  Q->>H: handler starts
  H-->>A: response travels back the same path
```

Any arrow can hide hundreds of milliseconds.

## Where the time hides

| Location | Cause | Typical size | How to confirm |
|---|---|---|---|
| A: HTTP client pool | All connections busy, waiting to lease one | 0 to seconds | Pool pending/acquire metrics (Apache HttpClient 5 `PoolStats`, Reactor Netty `pending.connections`) |
| A: connection setup | DNS, TCP handshake, TLS handshake when keep-alive is broken | 1 to 3 RTTs, plus DNS timeouts of 5 s | Client debug timing, `ssl handshake` events |
| A: hidden retries | Library retries on connect timeout or 503 | Multiples of timeout | Client logs, retry counters, multiple server spans per client span |
| A: serialization | Large payload, slow Jackson mapping | ms to tens of ms | Profiler (async-profiler, JFR) |
| Mesh / LB | Envoy queueing, circuit breaker pending, cross-AZ hop | ~1 ms per hop to much more under load | Envoy access logs: `%DURATION%` vs `%RESP(X-ENVOY-UPSTREAM-SERVICE-TIME)%` |
| B: before span | Accept backlog, Tomcat queue, thread starvation | 0 to seconds | `tomcat.threads.busy` vs `max`, `executor.queued` |
| Either JVM | Stop-the-world GC, long safepoint | ms to seconds | GC log (`-Xlog:gc*,safepoint`) |
| Either container | CFS throttling from a CPU limit | Up to ~100 ms per period | `container_cpu_cfs_throttled_seconds_total` |
| Clocks | Skew between hosts | Distorts timestamps | Compare durations, not absolute times |

### Connection pool wait (the usual suspect)

With OpenTelemetry's HTTP client instrumentation, the client span typically starts when the request is executed, and the pool lease happens inside it. If A's pool allows only a handful of connections per route (Apache HttpClient 5's `PoolingHttpClientConnectionManager` defaults to 5 per route and 25 in total, a common surprise) and 200 concurrent requests want B, most of them wait. B sees a healthy 15 ms per request because it is only ever handling five at a time.

```java
@Bean
RestClient bClient(RestClient.Builder builder) {
    var cm = PoolingHttpClientConnectionManagerBuilder.create()
            .setMaxConnTotal(200)
            .setMaxConnPerRoute(100)                       // default per route is tiny
            .setDefaultConnectionConfig(ConnectionConfig.custom()
                    .setConnectTimeout(Timeout.ofMilliseconds(300))
                    .setTimeToLive(TimeValue.ofMinutes(5)) // recycle, but keep-alive
                    .build())
            .build();
    var http = HttpClients.custom()
            .setConnectionManager(cm)
            .setDefaultRequestConfig(RequestConfig.custom()
                    .setConnectionRequestTimeout(Timeout.ofMilliseconds(100)) // fail fast on pool wait
                    .setResponseTimeout(Timeout.ofSeconds(2))
                    .build())
            .build();
    return builder.baseUrl("http://service-b")
            .requestFactory(new HttpComponentsClientHttpRequestFactory(http))
            .build();
}
```

A `connectionRequestTimeout` turns invisible queueing into a visible, countable error, and Micrometer can bind the pool's gauges.

### TLS and keep-alive

A full TLS 1.3 handshake costs one extra round trip; TLS 1.2 costs two, plus certificate verification CPU. In one AZ that's only a millisecond or two, but across regions or with a cold JVM (crypto code not yet JIT-compiled) it is much more. If keep-alive is broken (server sends `Connection: close`, an idle timeout shorter on the server than on the client, or a proxy closing idle connections at 60 s), every call pays it. A tell-tale shape is "the first request after idle is slow".

### GC and CPU throttling

A stop-the-world pause on A between sending and receiving inflates A's client span; on B before the handler starts, it inflates the gap while B's span looks normal. With a Kubernetes CPU limit, the kernel's CFS quota (default period 100 ms) can stop all of a container's threads for the rest of the period once the quota is used. A JVM with 20 busy threads and a 2-CPU limit exhausts its quota in 10 ms and then waits up to 90 ms. This produces latency spikes in round multiples of ~100 ms and looks exactly like phantom latency.

```text
# GC and safepoint logging (JDK 17/21)
-Xlog:gc*,safepoint:file=/var/log/app/gc.log:time,uptime,level,tags:filecount=5,filesize=20m
```

## A methodical investigation

```mermaid
flowchart TD
  S["Gap between client and server span"] --> Q1{"Every call or some calls?"}
  Q1 -->|"every call"| C1["Check pool size, DNS, TLS per call, sidecar config"]
  Q1 -->|"some calls"| Q2{"Pattern?"}
  Q2 -->|"after idle"| C2["Keep-alive / idle timeout mismatch, cold TLS"]
  Q2 -->|"specific pods"| C3["Noisy neighbour, CPU throttling, bad node, cross-AZ"]
  Q2 -->|"under load"| C4["Pool wait, Tomcat queue, GC pauses"]
  Q2 -->|"periodic spikes"| C5["GC, cron jobs, DNS TTL expiry"]
```

1. **Characterise the shape**: percentile heatmap, per-pod breakdown, correlation with traffic.
2. **Pick one slow trace** and collect every layer's view of that request by trace id: A logs, Envoy access logs on both sides, B access log (Tomcat's `%D` with `server.tomcat.accesslog`), GC logs.
3. **Subtract**: Envoy on B shows request arrived at T+480 ms? Then the time is on A or the network. Envoy says upstream time 470 ms but B's span says 15? Then B queued it before the handler.
4. **Confirm with metrics** at that timestamp: pool pending, `tomcat.threads.busy`, `jvm.gc.pause`, throttled seconds.
5. **Instrument the gap** so it's never invisible again.

## Production story

After moving to Kubernetes, a team saw p99 for an internal call jump from 40 ms to over 400 ms, while the callee's server spans stayed under 20 ms. Heatmaps showed bands at roughly 100 ms, 200 ms and 300 ms: the signature of CFS throttling. The caller had a 1-CPU limit and a 200-thread Tomcat pool plus GC and ForkJoin threads sized for 16 CPUs because someone had set `-XX:ActiveProcessorCount=16` in a shared base image. Removing the CPU limit (keeping a request), right-sizing GC threads, and enlarging the HTTP pool's per-route maximum brought p99 back to 45 ms.

## Common follow-ups

- **"How do you make the trace show it?"** Add spans or span events for pool acquire, DNS and TLS (Reactor Netty and OkHttp expose event listeners), and record Tomcat queue time with a filter comparing request start to a front-proxy timestamp header such as `X-Request-Start`.
- **"Could clock skew explain it?"** Skew distorts start timestamps, not the duration measured on a single host. A 500 ms client duration is real time on A.
- **"Would virtual threads help?"** They remove Tomcat thread starvation on B, but not connection pool limits, TLS, GC or throttling.
- **"Why not just raise timeouts?"** That hides queueing and increases resource usage. Find the queue.

## Pitfalls

- Assuming the callee is fine because its span is fast, or blaming the network without evidence.
- No timeout on pool acquisition, so queueing shows up as mysterious latency instead of errors.
- Retries configured both in the client library and in the mesh, multiplying attempts invisibly.
- CPU limits set far below the JVM's concurrency, causing throttling.
- Server idle timeout shorter than the client's, causing frequent reconnects and occasional resets.
- Looking only at averages; phantom latency is usually a tail problem.
