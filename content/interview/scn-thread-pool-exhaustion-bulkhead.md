---
title: "Cascading latency: Service A calls B (healthy) and C (hanging). Endpoints that only use B start timing out. Why?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, bulkhead, thread-pool, timeouts]
order: 40
spokenAnswer: >-
  Because the resources are shared. A's request threads, or its HTTP client connection pool, are a single pool. Calls to
  C hang, each one holding a thread or a connection until a long timeout, or forever if there is none. Under traffic, all
  threads end up waiting on C, so requests that only need B can't even get a thread, and they time out too. The failure of
  one dependency has spread to unrelated endpoints. The fix is the bulkhead pattern: isolate resources per dependency,
  separate thread pools or semaphores and separate connection pools for C and for B, so C can only exhaust its own
  compartment. Add strict timeouts based on C's normal latency, a circuit breaker so calls to C fail fast once it's
  clearly broken, and load shedding at the edge. With virtual threads, threads are cheap, but connection pools and
  downstream capacity still need bulkheads.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
flowchart LR
  subgraph Before[Shared pool: 200 threads]
    direction LR
    R1[/orders/b-only] --> P1((pool))
    R2[/reports/c/] --> P1
    P1 -->|all 200 stuck| C1[C hanging]
  end
```

## Fix: compartments

| Resource | Bulkhead |
|---|---|
| Threads | separate executor or `Semaphore` per dependency (Resilience4j `Bulkhead` / `ThreadPoolBulkhead`) |
| HTTP connections | separate `HttpClient`/connection pool per downstream, `maxConnPerRoute` |
| DB | separate pools for OLTP vs reporting queries |
| Infra | separate deployments for critical vs batch traffic |

```yaml
resilience4j.bulkhead.instances.serviceC:
  maxConcurrentCalls: 20         # C can never take more than 20 concurrent slots
  maxWaitDuration: 0             # reject immediately when full
resilience4j.timelimiter.instances.serviceC:
  timeoutDuration: 800ms         # ~ p99 of C × 1.5
```

**Also:** timeouts on *every* client (connect, read, pool-acquire), circuit breaker counting slow calls, and dashboards for pool saturation per dependency.
