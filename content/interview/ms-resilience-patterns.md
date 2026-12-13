---
title: How do you keep a microservice resilient when a downstream dependency is slow or failing?
topic: microservices
kind: concept
difficulty: medium
tags: [resilience4j, circuit-breaker, timeouts]
order: 30
spokenAnswer: >-
  The first rule is timeouts on every remote call, both connect and read, because a slow dependency is worse than a dead
  one: it ties up threads and cascades. Then retries, but only for idempotent operations, with exponential backoff and
  jitter and a small max, plus a retry budget so we don't amplify an outage. A circuit breaker opens after a failure rate
  threshold and fails fast, then lets a few test calls through in half-open state. Bulkheads, separate thread pools or
  semaphores per dependency, contain the damage. And fallbacks: cached data, default values, or graceful degradation of
  that feature. In Spring I use Resilience4j for this, and I monitor breaker state and latency percentiles, and test it
  with fault injection or chaos experiments.
createdAt: 2026-12-13T00:00:00.000Z
---

| Pattern | Purpose | Typical config |
|---|---|---|
| **Timeout** | bound waiting | connect 1s, read = p99 of dependency × ~1.5 |
| **Retry** | transient failures | 2–3 attempts, exp. backoff + jitter, idempotent only |
| **Circuit breaker** | fail fast, give downstream room | 50% failure over 20 calls → open 30s |
| **Bulkhead** | isolate resources | semaphore / pool per dependency |
| **Rate limiter** | protect downstream | per-client quotas |
| **Fallback** | degrade gracefully | cache, default, queue for later |

```java
@CircuitBreaker(name = "pricing", fallbackMethod = "cachedPrice")
@Retry(name = "pricing")
@TimeLimiter(name = "pricing")
public CompletableFuture<Price> price(String sku) { ... }

private CompletableFuture<Price> cachedPrice(String sku, Throwable t) {
    return CompletableFuture.completedFuture(priceCache.getOrDefault(sku, Price.unavailable()));
}
```

**Retry storm math:** 3 layers × 3 retries = 27× load on the failing service → retry at one layer only, use retry budgets.
