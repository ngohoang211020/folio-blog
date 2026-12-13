---
title: "Saga Rollback Failures: what happens if a compensating transaction itself fails or times out?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, saga, compensation, dlq, idempotency, temporal, orchestration, forward-recovery]
order: 80
spokenAnswer: >-
  You can't roll back a compensation, so compensations have to be designed to eventually succeed. First, they're
  idempotent, refund with the same idempotency key twice gives one refund, so retrying is always safe. Second, they're
  retried with exponential backoff and jitter, because most failures are transient, a timeout, a deploy, a rate limit.
  Third, the saga state is persisted by the orchestrator, so if the orchestrator crashes it resumes where it stopped,
  which is exactly what a workflow engine like Temporal or a state table gives me. Timeouts need special care, because a
  timed-out call may have actually succeeded, so before retrying I query the real status using the idempotency key. If
  retries are exhausted, the saga moves to a compensation failed state, the message goes to a dead letter queue, and an
  alert pages someone with a runbook and an ops tool to fix it by hand. Just as important is reducing the need for
  compensation. I order steps around a pivot transaction, so risky steps that can fail come first, and after the pivot
  only steps that are retried until they succeed, which is forward recovery. And I use semantic locks, like a pending
  status, so nobody acts on half-finished state while the saga runs.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A saga replaces one distributed ACID transaction with a sequence of local transactions, each with a **compensating action** that semantically undoes it. Compensations are business operations (refund, release, cancel), not database rollbacks, and they can fail for the same reasons as any remote call. Since there is no "undo the undo", the design goal is that **compensations eventually succeed**: idempotent, retried with backoff, driven by durable state, and verified rather than blindly repeated after timeouts. When automation runs out, the saga must stop in an explicit, visible state that humans can resolve. The best sagas are also *structured* so that late steps never need compensation.

## Anatomy of an order saga

| Step | Service | Action | Compensation | Type |
|---|---|---|---|---|
| 1 | Order | Create order `PENDING` | Mark `CANCELLED` | Compensatable |
| 2 | Inventory | Reserve items | Release reservation | Compensatable |
| 3 | Payment | Authorize card | Void authorization | Compensatable |
| 4 | Payment | **Capture** | (refund, costly) | **Pivot** |
| 5 | Shipping | Create shipment | none, retry until success | Retriable |
| 6 | Order | Mark `CONFIRMED` | none, retry until success | Retriable |

The **pivot** is the point of no return. Steps before it can be compensated; steps after it must be retriable, because the business has committed. Put the steps most likely to fail (stock checks, fraud checks, credit limits) *before* the pivot.

```mermaid
stateDiagram-v2
  [*] --> Running
  Running --> Completed: all steps done
  Running --> Compensating: step before pivot failed
  Compensating --> Compensating: retry with backoff
  Compensating --> Cancelled: all compensations done
  Compensating --> CompensationFailed: retries exhausted
  CompensationFailed --> ManualReview: DLQ and alert
  ManualReview --> Cancelled: operator resolves
  Running --> ForwardRecovery: step after pivot failed
  ForwardRecovery --> Completed: retried until success
```

## Why compensations fail

| Failure | Example | Right response |
|---|---|---|
| Transient | PSP returns 503, network timeout, pod restart | Retry with backoff and jitter |
| Ambiguous timeout | Void request sent, no response | Query status by idempotency key before retrying |
| Business rejection | Refund refused: authorization already expired | Often success in disguise; treat as done |
| Semantic conflict | Reservation already consumed by a later step | Needs a different compensation or human |
| Permanent bug | Compensation code throws NPE | Stop, alert, fix, then resume |
| Orchestrator crash | Process dies mid-compensation | Resume from persisted state |

## Principles in practice

### 1. Idempotent compensations

```java
@Service
@RequiredArgsConstructor
class PaymentCompensations {
    private final PspClient psp;

    /** Safe to call any number of times for the same saga. */
    public VoidResult voidAuthorization(UUID sagaId, String authId) {
        String key = "void-" + sagaId;                 // stable idempotency key per saga+step
        return switch (psp.getAuthorizationStatus(authId)) {
            case VOIDED, EXPIRED -> VoidResult.ALREADY_DONE;   // goal state reached
            case CAPTURED -> VoidResult.NEEDS_REFUND;          // wrong compensation, escalate
            case AUTHORIZED -> psp.voidAuthorization(authId, key);
        };
    }
}
```

The status check makes the operation **convergent**: it moves toward a goal state instead of blindly issuing commands.

### 2. Durable orchestration with retries

A workflow engine persists every step, so retries survive restarts and the code reads sequentially. Temporal's Java SDK, for example:

```java
public class OrderSagaImpl implements OrderSaga {
    private final PaymentActivities payment = Workflow.newActivityStub(PaymentActivities.class,
        ActivityOptions.newBuilder()
            .setStartToCloseTimeout(Duration.ofSeconds(10))
            .setRetryOptions(RetryOptions.newBuilder()
                .setInitialInterval(Duration.ofSeconds(1))
                .setBackoffCoefficient(2.0)
                .setMaximumInterval(Duration.ofMinutes(5))
                .setMaximumAttempts(20)                  // then fail into manual review
                .setDoNotRetry(InvalidOrderException.class.getName())
                .build())
            .build());
    // inventory, shipping stubs omitted

    @Override
    public void placeOrder(Order order) {
        Saga saga = new Saga(new Saga.Options.Builder().setParallelCompensation(false).build());
        try {
            String resId = inventory.reserve(order);
            saga.addCompensation(inventory::release, resId);

            String authId = payment.authorize(order);
            saga.addCompensation(payment::voidAuthorization, order.sagaId(), authId);

            payment.capture(authId);          // pivot: after this, only forward recovery
            shipping.createShipment(order);   // retried until success
        } catch (ActivityFailure e) {
            try {
                saga.compensate();            // runs registered compensations in reverse
            } catch (Exception compensationError) {
                markCompensationFailed(order, compensationError);   // explicit state + alert
                throw compensationError;
            }
            throw e;
        }
    }
}
```

Without Temporal, the same idea is a `saga_instance` table (`saga_id`, `state`, `current_step`, `attempts`, `next_attempt_at`, `last_error`) and a scheduler that picks due rows with `FOR UPDATE SKIP LOCKED`, plus the outbox pattern for the commands it sends.

### 3. Timeouts are not failures

If a void times out, the PSP may have voided it. Retrying with the **same idempotency key** is safe if the provider supports keys; otherwise query status first. Never generate a new key per attempt: that turns a retry into a second operation.

### 4. When retries run out

- Persist `COMPENSATION_FAILED` with the error and the steps that did and did not complete.
- Publish to a DLQ topic or a "stuck sagas" table that an ops UI reads.
- Alert with a link to the runbook. Typical operator actions: retry now, mark step as done (verified manually), or apply an alternative compensation (refund instead of void).
- Report on age and count of stuck sagas; a growing number is an incident.

### 5. Semantic locks and countermeasures

While a saga runs, records are `PENDING` or `RESERVED`, and other flows treat them accordingly (a pending order can't be shipped, reserved stock isn't sold twice). This is the saga substitute for isolation; without it, other transactions read intermediate state (the "dirty read" anomaly of sagas).

### 6. Natural safety nets

Many real-world compensations have built-in expiry: card authorizations lapse after days, inventory reservations can carry a TTL, hotel holds expire. Design reservations with TTLs so a failed compensation degrades into a delayed one.

## Orchestration vs choreography for compensation

| Aspect | Orchestration | Choreography |
|---|---|---|
| Who triggers compensation | Orchestrator, explicitly | Services react to failure events |
| Visibility of state | One place | Spread across services |
| Handling compensation failure | Centralised retries and DLQ | Each service retries; harder to see "stuck" sagas |
| Coupling | Orchestrator knows all steps | Services know events |
| Good for | Long, multi-step business flows | Short flows with few participants |

## Production story

A travel booking platform reserved a flight, a hotel and a car, then charged the customer. When the car provider rejected the booking, compensations cancelled the hotel and flight. The hotel provider's cancel API timed out during their outage; the original code treated the timeout as success and marked the saga cancelled. Customers were later billed no-show fees. The fix: cancellation became a status-checked idempotent operation, the saga waited in `COMPENSATING` with retries for up to 24 hours, and anything still uncancelled went to an ops queue with the provider's reference. They also reordered the saga so the car, the most failure-prone provider, was booked first.

## Common follow-ups

- **"Can compensations run in parallel?"** Yes if they are independent; it shortens recovery. Run them in reverse order when later steps depend on earlier ones.
- **"What if a compensation would itself need compensating?"** That's a design smell. Make compensations simple, idempotent and goal-state based.
- **"How do you test this?"** Fault injection on each step and each compensation (timeouts, 500s, duplicates), and replay tests in the workflow engine.
- **"What do you tell the customer?"** Model it in the domain: "order cancelled, refund in progress" is a legitimate state.

## Pitfalls

- Treating a timeout as either success or failure without checking.
- New idempotency key per retry.
- In-memory saga state that disappears on restart.
- Placing the riskiest step after the pivot.
- Infinite retries with no alert; stuck sagas silently accumulate.
- No semantic locks, so other flows act on half-done sagas.
