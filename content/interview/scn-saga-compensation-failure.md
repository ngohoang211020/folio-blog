---
title: "Saga Rollback Failures: what happens if a compensating transaction itself fails or times out?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, saga, compensation, dlq]
order: 80
spokenAnswer: >-
  You can't roll back a compensation, so compensations must be designed to eventually succeed. That means they're
  idempotent, so retrying is safe, and retriable with exponential backoff, because most failures are transient, like a
  timeout. The saga state is persisted by the orchestrator, so a crash resumes where it left off. Timeouts are tricky: a
  timed-out call may have actually succeeded, so I query the status or rely on idempotency keys before retrying. If retries
  are exhausted, the saga moves to a failed-compensation state, the message goes to a dead letter queue, and an alert
  triggers manual intervention with a runbook or an ops tool. I also design to reduce the need for compensation: put risky
  steps that can fail before the pivot transaction, use semantic locks like a pending status, and after the pivot only
  allow forward recovery with steps that are retried until they succeed.
createdAt: 2026-12-13T00:00:00.000Z
---

## Principles
1. **Compensations are idempotent** (`refund(paymentId)` twice = one refund) — use idempotency keys downstream.
2. **Retry with backoff + jitter**; persist saga state (orchestrator / workflow engine like Temporal) so retries survive restarts.
3. **Timeout ≠ failure**: check the real outcome (status query) before compensating again.
4. **Exhausted retries → DLQ + `COMPENSATION_FAILED` state + alert** → human resolves via runbook/back-office tool.
5. **Order steps around a pivot**: compensatable steps → pivot (point of no return) → retriable-only steps (forward recovery).
6. **Semantic locks**: mark records `PENDING`/`RESERVED` so others don't act on half-finished state.

```mermaid
stateDiagram-v2
  [*] --> Running
  Running --> Compensating: step failed
  Compensating --> Compensating: retry w/ backoff
  Compensating --> Cancelled: all compensations done
  Compensating --> CompensationFailed: retries exhausted
  CompensationFailed --> ManualReview: DLQ + alert
  Running --> Completed
```

**Example:** payment authorized, inventory reservation failed → compensation `voidAuthorization`. PSP times out → query PSP by idempotency key → if still authorized, retry void; after N attempts, ticket to finance ops (auth will also auto-expire — a natural safety net worth mentioning).
