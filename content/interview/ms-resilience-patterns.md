---
title: How do you keep a microservice resilient when a downstream dependency is slow or failing?
topic: resilience
kind: concept
difficulty: medium
tags: [resilience4j, circuit-breaker, timeouts, retry, bulkhead, backpressure, load-shedding, chaos-engineering]
order: 30
spokenAnswer: >-
  The first rule is a timeout on every remote call, connect and read, because a slow dependency is worse than a dead
  one. A dead one fails fast, while a slow one holds threads and connections until my own service runs out and the
  failure cascades upstream. I size timeouts from the dependency's latency percentiles and my own latency budget. Then
  retries, but only for idempotent operations or with an idempotency key, with exponential backoff and jitter, two or
  three attempts at most, and at only one layer of the call chain, otherwise retries multiply and turn a blip into an
  outage. A circuit breaker watches the failure and slow call rate and, above a threshold, opens and fails fast, then
  lets a few trial calls through in half open state to see if the dependency recovered. Bulkheads, a separate
  semaphore or pool per dependency, make sure one bad dependency cannot eat all my capacity. And fallbacks, like cached
  data, a default, or turning off a non critical feature. In Spring I use Resilience4j for this. I also protect myself
  with rate limiting and load shedding, I monitor breaker state and latency percentiles, and I verify the whole setup
  with fault injection in staging, because untested resilience config is usually wrong.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Resilience is about **bounding the blast radius** of someone else's failure. The ordered toolkit:

1. **Timeouts** everywhere (bound how long you wait).
2. **Retries** with backoff + jitter, idempotent only, one layer only (recover from transient faults).
3. **Circuit breaker** (stop hammering a sick dependency, fail fast).
4. **Bulkhead** (isolate resources per dependency).
5. **Fallback / graceful degradation** (partial answer beats no answer).
6. **Rate limiting and load shedding** (protect yourself when overloaded).

Then **observe** it and **test** it with fault injection.

## Why slow is worse than down

Consider a Tomcat service with 200 worker threads at 1,000 RPS, normally 50 ms per request, so about 50 threads busy (Little's law: concurrency = throughput × latency). A downstream call that takes 30 s instead of 20 ms, with no timeout, needs 1,000 × 30 = 30,000 concurrent threads. The pool is exhausted in a fraction of a second, every request (including ones that never touch that dependency) queues, health checks fail, Kubernetes restarts pods, and the failure spreads to callers.

```mermaid
flowchart LR
    U[Users] --> A["Service A<br/>threads exhausted"]
    A --> B["Service B<br/>healthy"]
    A --> C["Service C<br/>slow, 30s"]
    G[Gateway] --> A
    style C fill:#f99
    style A fill:#fc9
```

Virtual threads (Java 21) remove the thread limit but not the problem: you now pile up connections, memory and in-flight work instead. Timeouts are still mandatory.

## Timeouts

- **Connect timeout**: small (around 1 s within a data center).
- **Read / response timeout**: based on the dependency's p99 or p99.9 plus margin, and constrained by your own SLO. If your endpoint must answer within 800 ms and calls two services sequentially, they cannot each get 1 s.
- **Deadline propagation**: pass the remaining budget downstream (gRPC does this natively; with HTTP use a header) so deep services stop working on requests the user already abandoned.
- Do not forget pool acquisition timeouts: HikariCP `connectionTimeout` defaults to 30 s, far too long for an online request path.

```java
@Bean
RestClient pricingClient(RestClient.Builder builder) {
    var http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(1)).build();
    var factory = new JdkClientHttpRequestFactory(http);
    factory.setReadTimeout(Duration.ofMillis(400));         // p99 of pricing is ~250 ms
    return builder.baseUrl("http://pricing").requestFactory(factory).build();
}
```

## Retries

- Only for **transient** errors: connect failures, 503, 429 (respect `Retry-After`), some timeouts. Never on 400 or 422.
- Only for **idempotent** operations, or with an idempotency key the server deduplicates on.
- **Exponential backoff + jitter** (e.g. 100 ms, 200 ms, 400 ms, each randomized) to avoid synchronized retry waves.
- **Retry amplification**: 3 layers each doing 3 attempts means up to 27 calls per user request against an already failing service. Retry at one layer (usually closest to the failure or at the edge), or use a **retry budget** (retries limited to e.g. 10% of requests).

## Circuit breaker

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open: failure or slow-call rate above threshold
    Open --> HalfOpen: wait duration elapsed
    HalfOpen --> Closed: trial calls succeed
    HalfOpen --> Open: trial calls fail
```

Resilience4j evaluates a sliding window (count- or time-based). Its defaults are conservative for many services (window 100 calls, 50% failure threshold, 60 s open), so tune them explicitly. **Slow calls count too**: `slowCallDurationThreshold` lets the breaker open on latency, not just errors, which is exactly the "slow is worse than down" case.

```yaml
resilience4j:
  circuitbreaker:
    instances:
      pricing:
        sliding-window-type: COUNT_BASED
        sliding-window-size: 50
        minimum-number-of-calls: 20
        failure-rate-threshold: 50
        slow-call-duration-threshold: 300ms
        slow-call-rate-threshold: 60
        wait-duration-in-open-state: 20s
        permitted-number-of-calls-in-half-open-state: 5
        ignore-exceptions: [com.shop.pricing.InvalidSkuException]   # business errors are not failures
  retry:
    instances:
      pricing:
        max-attempts: 3
        wait-duration: 100ms
        enable-exponential-backoff: true
        exponential-backoff-multiplier: 2
        enable-randomized-wait: true
        retry-exceptions: [java.io.IOException, org.springframework.web.client.ResourceAccessException]
  bulkhead:
    instances:
      pricing:
        max-concurrent-calls: 40
        max-wait-duration: 0
```

```java
@Service
class PriceService {
    // Resilience4j aspect order by default: Retry( CircuitBreaker( RateLimiter( TimeLimiter( Bulkhead(call) ))))
    @Retry(name = "pricing")
    @CircuitBreaker(name = "pricing", fallbackMethod = "cachedPrice")
    @Bulkhead(name = "pricing")
    public Price price(String sku) {
        return pricingClient.get().uri("/prices/{sku}", sku).retrieve().body(Price.class);
    }

    // Fallback signature: same params + Throwable. Called on failure or when the breaker is open.
    private Price cachedPrice(String sku, Throwable t) {
        return priceCache.get(sku).map(Price::markStale).orElseThrow(() -> new PriceUnavailable(sku, t));
    }
}
```

Note the default order: Retry wraps CircuitBreaker, so an open breaker's `CallNotPermittedException` should be excluded from retries, otherwise you retry a call that cannot happen.

## Bulkheads, fallbacks, shedding

| Pattern | Mechanism | Example config |
|---|---|---|
| Semaphore bulkhead | Max concurrent calls per dependency | 40 for pricing, 10 for recommendations |
| Thread-pool bulkhead | Dedicated pool + queue | Legacy blocking client you cannot time out well |
| Fallback | Cache, default, degraded feature | Stale price with a badge, hide recommendations |
| Rate limiter | Cap outbound or inbound rate | 100 req/s to a partner API with a quota |
| Load shedding | Reject early when saturated | 503 when in-flight > N or queue time > budget |
| Async / queue | Decouple and buffer | Send emails via a queue instead of inline |

Fallbacks must be **cheap and safe**. A fallback that calls another remote service under load just moves the problem. And some operations have no safe fallback (charging a card); fail clearly instead.

## Production story

A product page aggregated price, stock, reviews and recommendations. The recommendation service had a GC problem and started answering in 8 to 15 s. The product service used a shared `RestTemplate` with no read timeout and a shared Tomcat pool of 200 threads; within two minutes all threads were waiting on recommendations and the entire product page, including checkout links, returned 503. After the incident: 300 ms read timeout on recommendations, a semaphore bulkhead of 20, a circuit breaker with slow-call detection, and a fallback of "no recommendations section". A re-run of the same fault in a chaos experiment (Toxiproxy adding 10 s latency) showed product page p99 rising by only 300 ms while the breaker opened within seconds.

## Common follow-ups

- **"How do you pick the timeout?"** From the dependency's measured latency distribution and your own latency budget; revisit when either changes. Measure, do not guess.
- **"Circuit breaker per instance or per service?"** Per dependency per calling instance is the norm; a service mesh (Istio outlier detection) can eject individual bad upstream pods.
- **"Client-side or mesh resilience?"** Mesh gives uniform timeouts and retries without code; app-level gives fallbacks and business-aware decisions. Avoid configuring retries in both.
- **"What about the caller's retries hitting you?"** Return 429 or 503 with `Retry-After`, shed load early, and keep health checks independent of dependencies.
- **"How do you test it?"** Toxiproxy or WireMock fault injection in integration tests, chaos experiments in staging, game days.

## Pitfalls

- No timeout, or default timeouts (infinite in some clients, 30 s pool waits).
- Retrying non-idempotent POSTs without idempotency keys.
- Retries at every layer, multiplying load during an outage.
- Counting business exceptions (404, validation) as breaker failures.
- Fallbacks that hide data correctness problems (stale stock shown as available).
- Liveness probes that call dependencies, turning a downstream outage into a restart storm.
- Configs copied from a blog and never tested under fault injection.
