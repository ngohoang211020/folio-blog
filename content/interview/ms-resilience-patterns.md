---
title: How do you keep a microservice resilient when a downstream dependency is slow or failing?
topic: resilience
kind: concept
difficulty: medium
tags: [resilience4j, circuit-breaker, timeouts, retry, bulkhead, backpressure, load-shedding, chaos-engineering]
order: 30
spokenAnswer: >-
  The first rule is a timeout on every remote call, both connect and read. A slow dependency is worse than a dead one.
  A dead one fails fast. A slow one holds threads and connections until my own service runs out, and then the failure
  spreads upstream. I size timeouts from the dependency's latency percentiles and my own latency budget. Then come
  retries. I retry only idempotent operations, or calls with an idempotency key. I use exponential backoff and jitter,
  two or three attempts at most, and only at one layer of the call chain. Otherwise retries multiply and turn a small
  blip into an outage. A circuit breaker watches the failure rate and the slow call rate. Above a threshold, it opens and
  fails fast. Then, in the half open state, it lets a few trial calls through to see if the dependency recovered.
  Bulkheads give each dependency its own semaphore or pool, so one bad dependency cannot eat all my capacity. And I add
  fallbacks, like cached data, a default, or turning off a feature that is not critical. In Spring, I use Resilience4j
  for this. I also protect myself with rate limiting and load shedding. I monitor breaker state and latency
  percentiles. And I verify the whole setup with fault injection in staging, because resilience config that nobody
  tested is usually wrong.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Resilience is about **limiting the blast radius** when someone else fails. Here is the toolkit, in order:

1. **Timeouts** everywhere. They limit how long you wait.
2. **Retries** with backoff + jitter, for idempotent calls only, at one layer only. They help you recover from short, transient faults.
3. **Circuit breaker**. It stops you from hammering a sick dependency, so you fail fast.
4. **Bulkhead**. It isolates resources per dependency.
5. **Fallback / graceful degradation**. A partial answer is better than no answer.
6. **Rate limiting and load shedding**. They protect you when you are overloaded.

Then **observe** it, and **test** it with fault injection.

## Why slow is worse than down

Take a Tomcat service with 200 worker threads at 1,000 RPS. A request normally takes 50 ms, so about 50 threads are busy. (Little's law: concurrency = throughput × latency.) Now a downstream call takes 30 s instead of 20 ms, and there is no timeout. You would need 1,000 × 30 = 30,000 concurrent threads. The pool runs out in a fraction of a second. Every request queues, even ones that never touch that dependency. Health checks fail, Kubernetes restarts pods, and the failure spreads to callers.

```mermaid
flowchart LR
    U[Users] --> A["Service A<br/>threads exhausted"]
    A --> B["Service B<br/>healthy"]
    A --> C["Service C<br/>slow, 30s"]
    G[Gateway] --> A
    style C fill:#f99
    style A fill:#fc9
```

Virtual threads (Java 21) remove the thread limit. But they do not remove the problem. Now you pile up connections, memory, and in-flight work instead. You still must have timeouts.

## Timeouts

- **Connect timeout**: keep it small (around 1 s inside a data center).
- **Read / response timeout**: base it on the dependency's p99 or p99.9 plus a margin. Your own SLO also limits it. Say your endpoint must answer within 800 ms and calls two services one after the other. Then they cannot each get 1 s.
- **Deadline propagation**: pass the remaining budget downstream. gRPC does this natively. With HTTP, use a header. Then deep services stop working on requests the user has already given up on.
- Do not forget pool acquisition timeouts. HikariCP `connectionTimeout` defaults to 30 s. That is far too long for an online request path.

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

- Retry only **transient** errors: connect failures, 503, 429 (respect `Retry-After`), and some timeouts. Never retry 400 or 422.
- Retry only **idempotent** operations, or calls with an idempotency key that the server uses to remove duplicates.
- Use **exponential backoff + jitter** (for example 100 ms, 200 ms, 400 ms, each randomized). This avoids retry waves that all hit at the same moment.
- Watch out for **retry amplification**. If 3 layers each make 3 attempts, one user request can turn into 27 calls against a service that is already failing. Retry at one layer only (usually closest to the failure, or at the edge). Or use a **retry budget**, which limits retries to, say, 10% of requests.

## Circuit breaker

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open: failure or slow-call rate above threshold
    Open --> HalfOpen: wait duration elapsed
    HalfOpen --> Closed: trial calls succeed
    HalfOpen --> Open: trial calls fail
```

Resilience4j looks at a sliding window (count-based or time-based). Its defaults are cautious for many services (a window of 100 calls, a 50% failure threshold, 60 s open). So tune them yourself. **Slow calls count too.** With `slowCallDurationThreshold`, the breaker can open on latency, not just on errors. That is exactly the "slow is worse than down" case.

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

Look at the default order. Retry wraps CircuitBreaker. So you should exclude the open breaker's `CallNotPermittedException` from retries. Otherwise you retry a call that cannot happen.

## Bulkheads, fallbacks, shedding

| Pattern | Mechanism | Example config |
|---|---|---|
| Semaphore bulkhead | Max concurrent calls per dependency | 40 for pricing, 10 for recommendations |
| Thread-pool bulkhead | A dedicated pool + queue | A legacy blocking client you cannot time out well |
| Fallback | Cache, default, or a degraded feature | A stale price with a badge, or hide recommendations |
| Rate limiter | Cap the outbound or inbound rate | 100 req/s to a partner API that has a quota |
| Load shedding | Reject early when saturated | 503 when in-flight > N or queue time > budget |
| Async / queue | Decouple and buffer | Send emails through a queue instead of inline |

Fallbacks must be **cheap and safe**. A fallback that calls another remote service under load just moves the problem. And some operations have no safe fallback, like charging a card. In that case, fail clearly.

## Production story

A product page combined price, stock, reviews, and recommendations. The recommendation service had a GC problem and started answering in 8 to 15 s. The product service used a shared `RestTemplate` with no read timeout, and a shared Tomcat pool of 200 threads. Within two minutes, all threads were waiting on recommendations. The whole product page returned 503, checkout links included. After the incident, the team added a 300 ms read timeout on recommendations, a semaphore bulkhead of 20, a circuit breaker with slow-call detection, and a fallback of "no recommendations section". Then they ran the same fault again as a chaos experiment (Toxiproxy adding 10 s of latency). The product page p99 went up by only 300 ms, and the breaker opened within seconds.

## Common follow-ups

- **"How do you pick the timeout?"** From the dependency's measured latency distribution and your own latency budget. Revisit it when either one changes. Measure, do not guess.
- **"Circuit breaker per instance or per service?"** The norm is one per dependency, per calling instance. A service mesh (Istio outlier detection) can also remove single bad upstream pods.
- **"Client-side or mesh resilience?"** A mesh gives you the same timeouts and retries everywhere, without code. App-level code gives you fallbacks and decisions that know the business. Do not configure retries in both.
- **"What about the caller's retries hitting you?"** Return 429 or 503 with `Retry-After`. Shed load early. Keep health checks independent of dependencies.
- **"How do you test it?"** Use Toxiproxy or WireMock fault injection in integration tests, chaos experiments in staging, and game days.

## Pitfalls

- No timeout, or default timeouts (infinite in some clients, 30 s pool waits).
- Retrying non-idempotent POSTs without idempotency keys.
- Retries at every layer, which multiply load during an outage.
- Counting business exceptions (404, validation) as breaker failures.
- Fallbacks that hide data correctness problems, like stale stock shown as available.
- Liveness probes that call dependencies. They turn a downstream outage into a restart storm.
- Configs copied from a blog and never tested with fault injection.
