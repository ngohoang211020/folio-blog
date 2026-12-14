---
title: "Circuit Breaker Half-Open Trap: the breaker goes HALF-OPEN and 100 concurrent threads hit it in the same millisecond. What happens?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, circuit-breaker, resilience4j, thundering-herd, half-open, slow-start]
order: 30
spokenAnswer: >-
  It depends on one thing. Is half-open a real gate, or just a flag? In a naive version, all hundred threads see the
  state flip and send their requests at once. The downstream has just restarted. Its caches are cold, its connection
  pools are empty, and its JIT has not warmed up. So it gets a burst it can't handle. Those calls fail or time out. The
  breaker trips back to open, waits, and the same thing happens again. It flaps forever, and the service never gets a
  chance to recover. A correct half-open state hands out a small, fixed number of permits with an atomic counter. In
  Resilience4j that setting is permitted number of calls in half open state. With a value of three, three threads win
  the compare and set. The other ninety-seven get a call not permitted exception right away and go to a fallback. The
  breaker closes only when the trial calls meet the threshold. I would also do three more things. First, put a timeout
  on the probes, because a probe that hangs can leave the breaker stuck in half-open. Second, ramp traffic up slowly
  after closing, for example with a rate limiter or the load balancer's slow start. Third, randomize the open wait
  across instances. With fifty pods, each with its own breaker, the whole fleet would otherwise probe in sync.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The half-open state exists to answer one question cheaply: *has the dependency recovered?* If it lets everybody through, it is no longer a probe. It becomes a **thundering herd**, aimed at the most fragile moment in the downstream's life: right after a restart or failover. The result is **flapping**. You go OPEN, HALF_OPEN, burst, failures, and OPEN again. The fix has five parts. Put a hard, atomic limit on trial calls. Reject everyone else right away (with a fallback). Add timeouts to the probes. Ramp up slowly after closing. And make sure the fleet does not probe in sync.

## The state machine

```mermaid
stateDiagram-v2
  [*] --> CLOSED
  CLOSED --> OPEN: failure or slow-call rate over threshold
  OPEN --> HALF_OPEN: wait duration elapsed
  HALF_OPEN --> CLOSED: trial calls meet success threshold
  HALF_OPEN --> OPEN: trial calls fail
  note right of HALF_OPEN
    only N permits, others rejected
  end note
```

- **CLOSED**: calls go through. The results are recorded in a sliding window (count-based or time-based).
- **OPEN**: calls are rejected without touching the network. This is the "fail fast" mode. It protects both the caller's threads and the struggling dependency.
- **HALF_OPEN**: a fixed budget of trial calls is allowed. Their failure rate decides the next state.

## What actually happens with 100 threads

### Naive breaker

```java
// BROKEN: a "half-open" that is only a state flag
if (state == HALF_OPEN || state == CLOSED) {
    return callDownstream();          // all 100 threads pass this check together
}
```

All 100 threads read `HALF_OPEN` in the same millisecond, and all of them call. Say the downstream is a payment provider adapter that just came back. It gets 100 requests while its own database connection pool is still empty and its JIT is cold. Latency spikes. Several calls time out. The failure rate of the trial goes over 50%, and the breaker opens again. After the wait, it all repeats. On dashboards it looks like the downstream "never recovers". In fact, the callers are knocking it over each time.

### Resilience4j

Resilience4j's `HalfOpenState` holds an `AtomicInteger` of remaining permits. `tryAcquirePermission()` decrements it with a CAS loop. It fails when the count would go below zero. With `permittedNumberOfCallsInHalfOpenState: 3`, you get this:

| Threads | Outcome |
|---|---|
| 3 winners | They make a real call to the downstream; the result is recorded |
| 97 losers | `CallNotPermittedException` right away, no network I/O; the fallback runs |
| After 3 complete | The failure rate is computed over those 3; the breaker moves to CLOSED or OPEN |

The default for that setting is 10. That is often too many for a fragile dependency called from 50 pods (it means 500 probes). Values of 1 to 5 are typical.

```mermaid
sequenceDiagram
  participant T as 100 caller threads
  participant CB as Breaker (HALF_OPEN, 3 permits)
  participant D as Downstream
  T->>CB: tryAcquirePermission x100
  CB-->>T: 3 granted, 97 CallNotPermitted
  CB->>D: 3 trial calls
  D-->>CB: 3 successes
  CB->>CB: transition to CLOSED
```

## Configuration that avoids the trap

```yaml
resilience4j:
  circuitbreaker:
    instances:
      payment:
        slidingWindowType: COUNT_BASED
        slidingWindowSize: 50
        minimumNumberOfCalls: 20            # don't open on 2 failures out of 3
        failureRateThreshold: 50
        slowCallDurationThreshold: 2s
        slowCallRateThreshold: 60           # hanging is worse than erroring
        waitDurationInOpenState: 20s
        permittedNumberOfCallsInHalfOpenState: 3     # the key setting
        maxWaitDurationInHalfOpenState: 10s          # escape if probes never finish
        automaticTransitionFromOpenToHalfOpenEnabled: false
        recordExceptions:
          - java.io.IOException
          - java.util.concurrent.TimeoutException
        ignoreExceptions:
          - com.acme.payment.InvalidCardException    # business errors aren't outages
  timelimiter:
    instances:
      payment:
        timeoutDuration: 2500ms
```

Notes on the settings that are not obvious:

- `maxWaitDurationInHalfOpenState` defaults to 0. That means "wait until all permitted calls complete". If a trial call hangs and has no timeout, the breaker stays half-open and rejects everyone with no end. Always pair the breaker with a `TimeLimiter` or with client-level timeouts.
- `automaticTransitionFromOpenToHalfOpenEnabled: false` means the transition happens lazily, on the next call after the wait. With `true`, a scheduler thread does it. This is mostly useful so dashboards show the right state.
- `ignoreExceptions` keeps 4xx-like business errors out of the failure rate. A declined card does not prove that the provider is down.

## Desynchronizing the fleet

Each pod has its own breaker. Say the downstream fails at 12:00:00, and all 50 pods open within the same second with `waitDurationInOpenState: 20s`. Then they all go half-open at about 12:00:20. Even with 3 permits each, that is a synchronized probe of 150 calls. Resilience4j lets you replace the fixed wait with an interval function:

```java
CircuitBreakerConfig config = CircuitBreakerConfig.custom()
    .failureRateThreshold(50)
    .permittedNumberOfCallsInHalfOpenState(3)
    // randomized, growing wait between consecutive OPEN periods
    .waitIntervalFunctionInOpenState(
        IntervalFunction.ofExponentialRandomBackoff(Duration.ofSeconds(10), 1.5, 0.5))
    .build();
```

The randomness spreads the probes out. The exponential part stops you from hammering a downstream that is down for a long time (for example, during a planned maintenance window).

## Ramping up after CLOSED

Say you close the breaker after 3 good probes and then send full traffic at once. That is the second half of the same trap. Your options:

| Technique | Where | Effect |
|---|---|---|
| Rate limiter after the breaker | Caller (Resilience4j `RateLimiter`, raise `limitForPeriod` over time) | The caller controls the ramp |
| Load balancer slow start | Envoy `slow_start_config`, AWS ALB slow start | New or recovered hosts get a growing share |
| Adaptive concurrency limits | Netflix concurrency-limits, Envoy adaptive concurrency | The limit follows observed latency |
| Warm-up in the downstream | Readiness probe passes only after cache, pool, and JIT warm-up | The downstream is ready before anyone probes it |

## Spring Boot usage with a fallback

```java
@Service
public class PaymentClient {
    private final RestClient rest;
    private final PendingChargeOutbox outbox;

    public PaymentClient(RestClient.Builder builder, PendingChargeOutbox outbox) {
        this.rest = builder.baseUrl("https://psp.internal").build();
        this.outbox = outbox;
    }

    @CircuitBreaker(name = "payment", fallbackMethod = "queueForLater")
    @TimeLimiter(name = "payment")
    public CompletableFuture<PaymentResult> charge(ChargeRequest req) {
        return CompletableFuture.supplyAsync(() ->
            rest.post().uri("/charges").body(req).retrieve().body(PaymentResult.class));
    }

    // Called for CallNotPermittedException (OPEN or HALF_OPEN with no permit) and failures
    private CompletableFuture<PaymentResult> queueForLater(ChargeRequest req, Throwable t) {
        outbox.enqueue(req);                           // process when the PSP is back
        return CompletableFuture.completedFuture(PaymentResult.pending(req.id()));
    }
}
```

The fallback must be cheap. It must not call the same dependency. For payments, a common business-level fallback is "Pending, we'll confirm by email".

## Production story

A team had 40 checkout pods calling a fraud-scoring service. The fraud service ran on 4 pods. After a restart it needed about 60 seconds to become fast (model loading plus cache warm-up). But its readiness probe passed after 10 seconds. After a deploy, all 40 breakers opened. They went half-open 30 seconds later, almost in lockstep, with the default 10 permits. That sent 400 requests to 4 cold pods. The breakers tripped again, and this went on for about 15 minutes. The fixes: permits cut to 2, a randomized exponential open wait, the readiness probe moved behind the warm-up, Envoy slow start turned on for the fraud service cluster, and a fallback that approved low-value orders with a deferred fraud check.

## Common follow-ups

- **"Should breakers be per instance or shared across the fleet?"** Usually per instance. There is no coordination, no single point of failure, and each pod sees its own network path. Shared state (Redis) adds latency and a new dependency. Desynchronize per-instance breakers instead.
- **"Breaker vs retry: in which order?"** Retry inside and breaker outside is common in Resilience4j's default aspect order (Retry wraps CircuitBreaker by default; check `resilience4j.retry.retryAspectOrder`). Make sure `CallNotPermittedException` is never retried.
- **"Count-based or time-based window?"** Count-based for steady traffic. Time-based for spiky or low traffic, so that old results expire.
- **"What about the service mesh?"** Envoy's outlier detection ejects bad hosts (a per-host breaker). Its `circuit_breakers` are really concurrency limits. They add to an application breaker with business fallbacks. They do not replace it.

## Pitfalls

- No timeout on trial calls. A hanging probe then pins the breaker in half-open.
- Counting business errors (validation, 404) as failures. The breaker then opens on healthy dependencies.
- Setting `minimumNumberOfCalls` too low. The breaker then opens on a handful of requests at night.
- One breaker for a whole host, when different endpoints have very different health.
- Fallbacks that call the same failing dependency, or that are slow themselves.
- No metrics or alerts on state changes. Flapping stays invisible until users complain.
