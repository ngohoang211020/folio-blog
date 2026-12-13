---
title: "Circuit Breaker Half-Open Trap: the breaker goes HALF-OPEN and 100 concurrent threads hit it in the same millisecond. What happens?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, circuit-breaker, resilience4j, thundering-herd, half-open, slow-start]
order: 30
spokenAnswer: >-
  It depends entirely on whether half-open is a real gate or just a flag. In a naive implementation all hundred threads
  see the state flip and send their requests at once, so a downstream that has just restarted, with cold caches, empty
  connection pools and a JIT that hasn't warmed up, gets a burst it can't handle. Those calls fail or time out, the
  breaker trips back to open, waits, and the same thing happens again, so it flaps forever and the service never gets a
  chance to recover. A correct half-open state hands out a small fixed number of permits with an atomic counter. In
  Resilience4j that's permittedNumberOfCallsInHalfOpenState; with a value of three, three threads win the compare and
  set, the other ninety-seven get CallNotPermittedException immediately and go to a fallback. Only when the trial calls
  meet the threshold does the breaker close. I'd also do three more things. Put a timeout on the probes, because a probe
  that hangs can leave the breaker stuck in half-open. Ramp traffic up gradually after closing, for example with a rate
  limiter or the load balancer's slow start. And randomize the open wait across instances, because with fifty pods each
  having its own breaker, the fleet otherwise probes in sync.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The half-open state exists to answer one question cheaply: *has the dependency recovered?* If it lets everybody through, it stops being a probe and becomes a **thundering herd** aimed at the most fragile moment of the downstream's life, right after a restart or failover. The result is **flapping**: OPEN, HALF_OPEN, burst, failures, OPEN again. The fix is a hard, atomic limit on trial calls, an immediate rejection (fallback) for everyone else, timeouts on the probes, a gradual ramp after closing, and desynchronized probing across the fleet.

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

- **CLOSED**: calls flow; outcomes are recorded in a sliding window (count-based or time-based).
- **OPEN**: calls are rejected without touching the network. This is the "fail fast" that protects both the caller's threads and the struggling dependency.
- **HALF_OPEN**: a fixed budget of trial calls is permitted. Their failure rate decides the next state.

## What actually happens with 100 threads

### Naive breaker

```java
// BROKEN: a "half-open" that is only a state flag
if (state == HALF_OPEN || state == CLOSED) {
    return callDownstream();          // all 100 threads pass this check together
}
```

All 100 threads read `HALF_OPEN` within the same millisecond and call. The downstream, perhaps a payment provider adapter that just came back, receives 100 requests while its connection pool to its own database is still empty and its JIT is cold. Latency spikes, several calls time out, the failure rate of the trial exceeds 50%, the breaker opens again. After the wait, repeat. From dashboards it looks like the downstream "never recovers", when in fact the callers are knocking it over each time.

### Resilience4j

Resilience4j's `HalfOpenState` holds an `AtomicInteger` of remaining permits. `tryAcquirePermission()` decrements it with a CAS loop and fails when it would go below zero. With `permittedNumberOfCallsInHalfOpenState: 3`:

| Threads | Outcome |
|---|---|
| 3 winners | Real call to the downstream; result recorded |
| 97 losers | `CallNotPermittedException` immediately, no network I/O; fallback runs |
| After 3 complete | Failure rate computed over those 3; transition to CLOSED or OPEN |

The default for that setting is 10, which is often too many for a fragile dependency called from 50 pods (that is 500 probes). Values of 1 to 5 are typical.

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

Notes on the non-obvious settings:

- `maxWaitDurationInHalfOpenState` defaults to 0, which means "wait until all permitted calls complete". If a trial call hangs with no timeout, the breaker stays half-open and rejects everyone indefinitely. Always pair the breaker with a `TimeLimiter` or client-level timeouts.
- `automaticTransitionFromOpenToHalfOpenEnabled: false` means the transition happens lazily on the next call after the wait. With `true`, a scheduler thread performs it; this is mostly useful for dashboards showing the right state.
- `ignoreExceptions` keeps 4xx-like business errors out of the failure rate. A card decline is not evidence that the provider is down.

## Desynchronizing the fleet

Each pod has its own breaker. If the downstream fails at 12:00:00 and all 50 pods opened within the same second with `waitDurationInOpenState: 20s`, they all go half-open at roughly 12:00:20. Even with 3 permits each, that is a synchronized 150-call probe. Resilience4j lets you replace the fixed wait with an interval function:

```java
CircuitBreakerConfig config = CircuitBreakerConfig.custom()
    .failureRateThreshold(50)
    .permittedNumberOfCallsInHalfOpenState(3)
    // randomized, growing wait between consecutive OPEN periods
    .waitIntervalFunctionInOpenState(
        IntervalFunction.ofExponentialRandomBackoff(Duration.ofSeconds(10), 1.5, 0.5))
    .build();
```

Randomization spreads probes; the exponential part avoids hammering a downstream that is down for a long time (for example, a planned maintenance window).

## Ramping up after CLOSED

Closing the breaker on 3 successful probes and immediately sending full traffic is the second half of the same trap. Options:

| Technique | Where | Effect |
|---|---|---|
| Rate limiter after the breaker | Caller (Resilience4j `RateLimiter`, adjust `limitForPeriod` over time) | Caller-controlled ramp |
| Load balancer slow start | Envoy `slow_start_config`, AWS ALB slow start | New/recovered hosts get a growing share |
| Adaptive concurrency limits | Netflix concurrency-limits, Envoy adaptive concurrency | Limit tracks observed latency |
| Warm-up in the downstream | Readiness probe only after cache/pool/JIT warm-up | Downstream ready before it's probed |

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

The fallback must be cheap and must not call the same dependency. "Pending, we'll confirm by email" is a common business-level fallback for payments.

## Production story

A team had 40 checkout pods calling a fraud-scoring service. The fraud service ran on 4 pods and took around 60 seconds to become fast after a restart (model loading plus cache warm-up), but its readiness probe passed after 10 seconds. After a deploy, all 40 breakers opened, went half-open 30 seconds later in near lockstep with the default 10 permits, and sent 400 requests to 4 cold pods. They tripped again, for about 15 minutes. Fixes: permits reduced to 2, randomized exponential open wait, the fraud service's readiness probe moved behind its warm-up, Envoy slow start enabled on the fraud service cluster, and a fallback that approved low-value orders with a deferred fraud check.

## Common follow-ups

- **"Should breakers be per instance or shared across the fleet?"** Usually per instance: no coordination, no single point of failure, and each pod sees its own network path. Shared state (Redis) adds latency and a new dependency; desynchronize per-instance breakers instead.
- **"Breaker vs retry: in which order?"** Retry inside, breaker outside is common in Resilience4j's default aspect order (Retry wraps CircuitBreaker by default; check `resilience4j.retry.retryAspectOrder`). Make sure `CallNotPermittedException` is not retried.
- **"Count-based or time-based window?"** Count-based for steady traffic; time-based for spiky or low traffic so old results expire.
- **"What about the service mesh?"** Envoy's outlier detection ejects bad hosts (per-host breaker), and its `circuit_breakers` are really concurrency limits. They complement, not replace, an application breaker with business fallbacks.

## Pitfalls

- No timeout on trial calls, so a hanging probe pins the breaker in half-open.
- Counting business errors (validation, 404) as failures, opening the breaker on healthy dependencies.
- `minimumNumberOfCalls` too low, so the breaker opens on a handful of requests at night.
- One breaker for a whole host when different endpoints have very different health.
- Fallbacks that call the same failing dependency, or that are themselves slow.
- No metrics or alerts on state transitions; flapping is invisible until users complain.
