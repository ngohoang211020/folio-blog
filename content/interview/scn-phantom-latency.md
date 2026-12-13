---
title: "Debugging Phantom Latency: tracing shows A's call to B took 500 ms, but B's own span is only 15 ms. Where did 485 ms go?"
topic: observability-security
kind: concept
difficulty: hard
tags: [scenario, tracing, latency, gc]
order: 20
spokenAnswer: >-
  The gap is everything that happens outside B's instrumented code. On the client side: waiting for a free connection in
  A's HTTP pool, DNS resolution, a new TCP and TLS handshake when keep-alive or pooling isn't working, and request
  serialization. On the network: queueing in load balancers, sidecars or the service mesh, retries hidden inside the
  client library, and cross-zone hops. On B's side before the span starts: the request waiting in the server's accept
  queue or for a worker thread, or a stop-the-world GC pause on either JVM. To find it, I add finer spans or metrics for
  connection pool acquire time, DNS and TLS timing, compare the client span with the load balancer and sidecar access logs,
  check GC logs and thread pool queue metrics at that timestamp, and look at whether only some pods or the first request
  after idle are slow.
createdAt: 2026-12-13T00:00:00.000Z
---

## Where the time hides

| Location | Cause | How to confirm |
|---|---|---|
| A: HTTP client | waiting for pooled connection | pool `pending`/acquire-time metrics |
| A: connection setup | DNS lookup, TCP + **TLS handshake** (no keep-alive) | client timing events, `ssl handshake` spans |
| A: hidden retries | client-level retry on timeout | client logs/metrics, retry spans |
| Network / mesh | LB queueing, Envoy sidecar, cross-AZ | Envoy access logs (`upstream_service_time`) |
| B: before span | accept backlog, Tomcat/worker queue, thread starvation | server queue metrics, `server.tomcat.threads.busy` |
| Either JVM | **GC pause** / safepoint | GC logs at that timestamp |
| Either | CPU throttling (k8s CPU limit) | `container_cpu_cfs_throttled_seconds` |
| Clock | span clock skew | compare durations, not timestamps |

## Fixes
Connection pooling + keep-alive, warm pools, DNS caching, larger/right-sized pools, remove CPU limits causing throttling, GC tuning, retry at one layer, and instrument pool-acquire & queue time as their own spans.
