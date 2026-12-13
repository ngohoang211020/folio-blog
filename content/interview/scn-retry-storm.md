---
title: "The Retry Storm: A retries B 3×, B retries C 3×, and B is CPU-exhausted. Why can this take down the whole cluster, and how do you stop it?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, retries, backoff, retry-budget, jitter, load-shedding, deadlines, metastable-failure]
order: 20
spokenAnswer: >-
  Retries multiply across layers. If A tries B three times and B tries C three times, one user request can become nine
  calls to C, and with four layers it's eighty-one. Worse, retries fire exactly when the system is weakest. B is
  CPU-exhausted, so it's slow, so A's calls time out, so A retries, which adds more work to B, which makes it slower.
  Meanwhile B keeps working on requests that A already gave up on, so its CPU is spent on answers nobody reads. That
  feedback loop can keep the system down even after the original trigger is gone, which is called a metastable failure,
  and it spreads to anything sharing B's nodes, connection pools or database. To stop it, I retry at one layer only,
  usually the one closest to the user, and inner services fail fast. I use exponential backoff with full jitter so
  retries don't synchronise. I cap retries with a budget, for example retries may be at most ten or twenty percent of
  normal traffic, like Envoy's retry budget or gRPC retry throttling. I only retry idempotent, transient failures and
  respect 429, 503 and Retry-After. I propagate deadlines so B drops work the caller has abandoned. And on B itself I add
  load shedding and a circuit breaker on the callers, so overload produces fast rejections instead of slow timeouts.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A retry is extra load you add to a system that has just told you it's struggling. Locally it looks harmless ("just three attempts"), but retries at several layers **multiply**, timeouts turn slowness into more requests, and servers keep computing responses for callers who have already left. The result is a positive feedback loop that can outlast its trigger. The defence is a set of rules applied consistently: retry at one layer, back off with jitter, cap retries with a budget, retry only what is safe, honour back-pressure signals, propagate deadlines, and shed load early on the overloaded service.

## The amplification

```text
1 user request
  A: up to 3 attempts to B
     B: each attempt up to 3 attempts to C
calls reaching C = 3 x 3 = 9
with 4 layers of 3 attempts: 3^4 = 81 calls at the bottom
```

```mermaid
flowchart LR
  U["1 user request"] --> A["A: 3 attempts"]
  A --> B1["B attempt 1"]
  A --> B2["B attempt 2"]
  A --> B3["B attempt 3"]
  B1 --> C1["C x3"]
  B2 --> C2["C x3"]
  B3 --> C3["C x3"]
```

The amplification is worst at the deepest layer, which is often a shared database or a single critical service.

## Why it takes the cluster down

1. **B saturates.** CPU at 100%, run queue grows, every request slows from 50 ms to 2 s.
2. **Callers time out.** A's timeout is 1 s, so every call now fails and is retried. Offered load to B roughly triples.
3. **Wasted work.** B keeps processing the timed-out requests; the client is gone but the CPU is still spent. Useful throughput ("goodput") collapses even though B is busy.
4. **Synchronised retries.** Fixed delays line up retries from thousands of clients into waves.
5. **Spread.** B's slowness holds A's threads and connections; A's other endpoints starve (see bulkheads). B's retries to C push C over. Shared infrastructure (DB, nodes, service mesh) degrades for unrelated services.
6. **Metastability.** Once the trigger (a deploy, a traffic spike, a GC storm) is gone, the retry load alone keeps B above capacity. The system stays down until someone cuts load manually.

```mermaid
flowchart LR
  S["B slow"] --> T["Callers time out"]
  T --> R["Callers retry"]
  R --> L["More load on B"]
  L --> S
```

## Countermeasures

| Measure | What it fixes | Notes |
|---|---|---|
| Retry at **one** layer | Multiplication | Usually the edge or the caller nearest the user; inner layers fail fast |
| Exponential backoff + **full jitter** | Synchronised waves | `sleep = random(0, min(cap, base * 2^attempt))` |
| **Retry budget** | Unbounded extra load | Retries at most 10 to 20% of requests; Envoy `retry_budget`, gRPC `retryThrottling`, Finagle budgets |
| Retry only idempotent, transient errors | Duplicate side effects, pointless retries | Connect failures, 503, 429 with care; never 400/422 |
| Honour `429`/`503` and `Retry-After` | Cooperative back-pressure | Server tells clients when to come back |
| **Deadline propagation** | Wasted work | gRPC deadlines, or a header like `X-Request-Deadline`; B checks it before doing work |
| Circuit breaker on callers | Calls to a clearly failing dependency | Fail fast, fallback |
| **Load shedding** on B | Overload turning into slowness | Reject early with 503 when queue or concurrency is high |
| Adaptive concurrency limits | Unknown capacity | Limit derived from latency (Netflix concurrency-limits, Envoy adaptive concurrency) |

### Backoff with jitter in Resilience4j

```java
RetryConfig cfg = RetryConfig.custom()
    .maxAttempts(3)                         // 1 call + 2 retries
    .intervalFunction(IntervalFunction.ofExponentialRandomBackoff(
            Duration.ofMillis(100), 2.0, 0.5))  // 100 ms, 200 ms, ... each +/- 50%
    .retryOnException(e -> e instanceof ConnectException
                        || e instanceof HttpServerErrorException.ServiceUnavailable)
    .ignoreExceptions(HttpClientErrorException.class)   // 4xx: our fault, don't retry
    .failAfterMaxAttempts(true)
    .build();
```

### A simple client-side retry budget

Resilience4j has no built-in budget, so teams either rely on the mesh or write a small token bucket:

```java
/** Allows retries only while retries stay under `ratio` of first attempts. */
public final class RetryBudget {
    private final double ratio;          // e.g. 0.1 = 10 %
    private final int minPerSecond;      // allow a trickle at low traffic
    private final LongAdder requests = new LongAdder();
    private final LongAdder retries = new LongAdder();

    public RetryBudget(double ratio, int minPerSecond) {
        this.ratio = ratio;
        this.minPerSecond = minPerSecond;
        Executors.newSingleThreadScheduledExecutor(Thread.ofVirtual().factory())
                 .scheduleAtFixedRate(this::reset, 1, 1, TimeUnit.SECONDS);
    }

    public void onRequest() { requests.increment(); }

    public boolean tryRetry() {
        long allowed = Math.max(minPerSecond, (long) (requests.sum() * ratio));
        if (retries.sum() >= allowed) return false;   // budget exhausted: fail fast
        retries.increment();
        return true;
    }

    private void reset() { requests.reset(); retries.reset(); }
}
```

In a mesh, Envoy gives you this declaratively:

```yaml
retry_policy:
  retry_on: "connect-failure,refused-stream,unavailable"
  num_retries: 2
  retry_back_off: { base_interval: 0.05s, max_interval: 1s }
  # cluster-level circuit_breakers.thresholds.retry_budget:
  #   budget_percent: { value: 20.0 }, min_retry_concurrency: 3
```

### Deadline propagation and shedding on B

```java
@Component
public class DeadlineFilter extends OncePerRequestFilter {
    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, FilterChain chain)
            throws ServletException, IOException {
        String header = req.getHeader("X-Request-Deadline");     // epoch millis set by caller
        if (header != null && System.currentTimeMillis() > Long.parseLong(header)) {
            res.sendError(504, "deadline exceeded before processing");  // don't waste CPU
            return;
        }
        chain.doFilter(req, res);
    }
}
```

Combine with a concurrency limit (a Resilience4j `Bulkhead` with `maxWaitDuration: 0`, or Tomcat's `server.tomcat.accept-count` kept small) so excess requests are rejected in microseconds rather than queued for seconds.

## Production story

A ride-hailing style system had a mobile app retrying 3 times, an API gateway retrying 2 times, a trip service retrying 3 times to a pricing service, and a JDBC driver retrying on connection failure. A pricing deploy with a slow cache warm-up made pricing take 3 s for a minute. Total amplification was up to 18 calls per user action at pricing. Pricing's CPU stayed pinned long after warm-up completed; the team had to scale pricing to 4x and temporarily block the mobile app's retries via a feature flag. Postmortem actions: retries removed from the gateway and the trip service, the client SDK switched to full-jitter backoff with a budget, pricing added deadline checks and load shedding, and dashboards gained a "retry ratio" panel per service.

## Common follow-ups

- **"Which layer should retry?"** The one with the most context: usually the edge (knows the user is still waiting) or the direct caller of a flaky dependency, but not both.
- **"Are retries ever good?"** Yes, for genuinely transient blips (a pod restart, a dropped connection). Budgets keep them cheap in the good case and harmless in the bad case.
- **"Full jitter vs equal jitter?"** Full jitter spreads load best; equal jitter guarantees a minimum wait. Both beat fixed delays.
- **"What about non-idempotent calls?"** Use idempotency keys so retries are safe, or don't retry.
- **"How do you detect a retry storm?"** Ratio of attempts to unique requests per edge, rising while success rate falls; request rate to the deepest service far above user traffic.

## Pitfalls

- Retries configured at the HTTP client, the framework, the mesh and the SDK simultaneously.
- Timeouts longer at inner layers than outer ones, so inner work continues after the outer caller gave up.
- Retrying on every exception, including validation errors and `CallNotPermittedException`.
- Fixed retry delays with no jitter.
- Autoscaling as the only defence; new pods take minutes while the storm takes seconds.
- No metric for retry counts, so the amplification is invisible.
