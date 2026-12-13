---
title: "Circuit Breaker Half-Open Trap: the breaker goes HALF-OPEN and 100 concurrent threads hit it in the same millisecond. What happens?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, circuit-breaker, resilience4j]
order: 30
spokenAnswer: >-
  If the implementation doesn't strictly limit half-open traffic, all hundred threads see the state change and send their
  requests together, so a downstream service that just started recovering gets a burst, falls over again, and the breaker
  trips back to open. That can flap forever. A correct half-open state admits only a single probe, or a small fixed number
  of trial calls, using an atomic permit counter, while every other caller is rejected immediately or served a fallback.
  Only when the probes succeed above the threshold does the breaker close, and ideally traffic then ramps up gradually
  rather than all at once. In Resilience4j that's permittedNumberOfCallsInHalfOpenState, set to a small value. I'd also
  combine it with a bulkhead and jittered wait durations across instances, so a whole fleet of clients doesn't probe at
  the same instant.
createdAt: 2026-12-13T00:00:00.000Z
---

## States
`CLOSED` (normal) → failure rate ≥ threshold → `OPEN` (fail fast) → wait duration → `HALF_OPEN` (limited trial calls) → success → `CLOSED` / failure → `OPEN`.

## The trap
Naive half-open = "let calls through" → thundering herd on a fragile service → immediate re-trip → flapping.

## Correct behavior
- **Fixed permits** in half-open (1–10), acquired atomically (CAS); others get `CallNotPermittedException` → fallback.
- Close only after the trial calls meet the success threshold.
- **Gradual ramp-up** after closing (client-side slow start, or a rate limiter in front).
- Randomize `waitDurationInOpenState` per instance so 50 pods don't probe simultaneously.

```yaml
resilience4j.circuitbreaker.instances.payment:
  slidingWindowType: COUNT_BASED
  slidingWindowSize: 50
  failureRateThreshold: 50
  slowCallDurationThreshold: 2s
  slowCallRateThreshold: 60
  waitDurationInOpenState: 20s
  permittedNumberOfCallsInHalfOpenState: 3        # ← the key setting
  automaticTransitionFromOpenToHalfOpenEnabled: true
```

**Bonus:** count *slow calls* as failures — a hanging dependency is more dangerous than one returning errors.
