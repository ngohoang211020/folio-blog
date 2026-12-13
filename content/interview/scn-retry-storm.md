---
title: "The Retry Storm: A retries B 3×, B retries C 3×, and B is CPU-exhausted. Why can this take down the whole cluster, and how do you stop it?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, retries, backoff, retry-budget]
order: 20
spokenAnswer: >-
  Retries multiply across layers. If A retries three times and B also retries three times to C, one user request becomes
  up to nine calls to C, and with more layers it grows exponentially. When B is already slow because its CPU is exhausted,
  every timeout triggers more retries, adding load exactly when the system can least handle it, so B never recovers and
  the failure spreads to everything that shares resources. To stop it: retry at one layer only, usually the edge or the
  caller closest to the user; use exponential backoff with jitter so retries don't synchronize; cap retries with a retry
  budget, for example retries may not exceed ten percent of normal traffic; only retry idempotent, transient failures;
  respect Retry-After and 429 or 503 signals; and pair it with circuit breakers and load shedding on B so it rejects
  excess work fast instead of queueing it.
createdAt: 2026-12-13T00:00:00.000Z
---

## Amplification

```text
1 request → A (3 tries) → B (3 tries each) → C
calls to C per user request = 3 × 3 = 9      (4 layers × 3 = 81)
```

## Countermeasures

| Measure | Effect |
|---|---|
| Retry at **one** layer | removes multiplication |
| Exponential backoff + **full jitter** | spreads retries over time |
| **Retry budget** (e.g. ≤ 10 % of requests) | caps extra load globally |
| Retry only idempotent + transient errors | no retries on 4xx/validation |
| Honor `429`/`503` + `Retry-After` | cooperative backoff |
| Circuit breaker | stops calls to a failing dependency |
| Load shedding / admission control on B | fast `503` instead of slow timeouts |
| Deadline propagation (gRPC deadlines, timeout headers) | don't work on requests the caller abandoned |

```java
RetryConfig cfg = RetryConfig.custom()
    .maxAttempts(3)
    .intervalFunction(IntervalFunction.ofExponentialRandomBackoff(100, 2.0, 0.5))   // jitter
    .retryOnException(e -> e instanceof ConnectException || e instanceof Http503Exception)
    .build();
```
