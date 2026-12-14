---
title: "Saga Rollback Failures: what happens if a compensating transaction itself fails or times out?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, saga, compensation, dlq, idempotency, temporal, orchestration, forward-recovery]
order: 80
spokenAnswer: >-
  You can't roll back a compensation. So compensations must be designed to succeed in the end. First, they are
  idempotent. A refund sent twice with the same idempotency key gives one refund, so a retry is always safe. Second,
  they are retried with exponential backoff and jitter, because most failures are short lived: a timeout, a deploy, a
  rate limit. Third, the orchestrator saves the saga state. If the orchestrator crashes, it picks up where it stopped.
  That is exactly what a workflow engine like Temporal, or a state table, gives me. Timeouts need special care. A call
  that timed out may have actually worked. So before I retry, I check the real status using the idempotency key. If the
  retries run out, the saga moves to a compensation failed state. The message goes to a dead letter queue. An alert
  pages someone, with a runbook and an ops tool to fix it by hand. Just as important is needing fewer compensations. I
  order the steps around a pivot transaction. Risky steps that can fail come first. After the pivot, there are only
  steps that are retried until they succeed. That is called forward recovery. And I use semantic locks, like a pending
  status, so nobody acts on half-finished state while the saga runs.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A saga replaces one distributed ACID transaction with a series of local transactions. Each one has a **compensating action** that undoes it in business terms. Compensations are business operations (refund, release, cancel), not database rollbacks. They can fail for the same reasons as any remote call. There is no "undo the undo". So the design goal is that **compensations succeed in the end**. They are idempotent, retried with backoff, driven by durable state, and they check the real status after a timeout instead of repeating blindly. When automation runs out, the saga must stop in a clear, visible state that humans can resolve. The best sagas are also *structured* so that late steps never need compensation.

## Anatomy of an order saga

| Step | Service | Action | Compensation | Type |
|---|---|---|---|---|
| 1 | Order | Create order `PENDING` | Mark `CANCELLED` | Compensatable |
| 2 | Inventory | Reserve items | Release the reservation | Compensatable |
| 3 | Payment | Authorize the card | Void the authorization | Compensatable |
| 4 | Payment | **Capture** | (refund, which is costly) | **Pivot** |
| 5 | Shipping | Create shipment | None; retry until it succeeds | Retriable |
| 6 | Order | Mark `CONFIRMED` | None; retry until it succeeds | Retriable |

The **pivot** is the point of no return. Steps before it can be compensated. Steps after it must be retriable, because the business has committed. Put the steps most likely to fail (stock checks, fraud checks, credit limits) *before* the pivot.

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
| Transient | The PSP returns 503, a network timeout, a pod restart | Retry with backoff and jitter |
| Ambiguous timeout | Void request sent, no response came back | Check status by idempotency key before retrying |
| Business rejection | Refund refused because the authorization already expired | Often success in disguise; treat it as done |
| Semantic conflict | A later step already used the reservation | Needs a different compensation, or a human |
| Permanent bug | The compensation code throws an NPE | Stop, alert, fix, then resume |
| Orchestrator crash | The process dies in the middle of compensating | Resume from the saved state |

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

The status check makes the operation **convergent**. It moves toward a goal state instead of sending commands blindly.

### 2. Durable orchestration with retries

A workflow engine saves every step. So retries survive restarts, and the code reads top to bottom. Here is an example with Temporal's Java SDK:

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

Without Temporal, you build the same idea yourself. You need a `saga_instance` table (`saga_id`, `state`, `current_step`, `attempts`, `next_attempt_at`, `last_error`). You need a scheduler that picks due rows with `FOR UPDATE SKIP LOCKED`. And you need the outbox pattern for the commands it sends.

### 3. Timeouts are not failures

If a void times out, the PSP may have voided it anyway. Retrying with the **same idempotency key** is safe if the provider supports keys. If not, check the status first. Never make a new key for each attempt. That turns a retry into a second operation.

### 4. When retries run out

- Save `COMPENSATION_FAILED` with the error and with the steps that did and did not finish.
- Publish to a DLQ topic, or to a "stuck sagas" table that an ops UI reads.
- Alert with a link to the runbook. Typical operator actions: retry now, mark the step as done (after checking by hand), or apply another compensation (refund instead of void).
- Report on the age and count of stuck sagas. A growing number is an incident.

### 5. Semantic locks and countermeasures

While a saga runs, records are `PENDING` or `RESERVED`. Other flows treat them that way: a pending order can't be shipped, and reserved stock isn't sold twice. This is how sagas stand in for isolation. Without it, other transactions read in-between state (the "dirty read" problem of sagas).

### 6. Natural safety nets

Many real-world compensations have a built-in expiry. Card authorizations lapse after some days. Inventory reservations can carry a TTL. Hotel holds expire. Design reservations with TTLs. Then a failed compensation turns into a delayed one.

## Orchestration vs choreography for compensation

| Aspect | Orchestration | Choreography |
|---|---|---|
| Who triggers compensation | The orchestrator, explicitly | Services react to failure events |
| Visibility of state | One place | Spread across services |
| Handling compensation failure | Central retries and DLQ | Each service retries; "stuck" sagas are harder to see |
| Coupling | The orchestrator knows all steps | Services know events |
| Good for | Long business flows with many steps | Short flows with few participants |

## Production story

A travel booking platform reserved a flight, a hotel, and a car, and then charged the customer. When the car provider rejected the booking, compensations cancelled the hotel and the flight. But the hotel provider was having an outage, and its cancel API timed out. The original code treated the timeout as success and marked the saga cancelled. Later, customers were billed no-show fees. The fix had three parts. Cancellation became an idempotent operation that checks status first. The saga waited in `COMPENSATING`, with retries, for up to 24 hours. Anything still not cancelled went to an ops queue with the provider's reference. They also reordered the saga, so the car (the provider most likely to fail) was booked first.

## Common follow-ups

- **"Can compensations run in parallel?"** Yes, if they are independent. It makes recovery shorter. Run them in reverse order when later steps depend on earlier ones.
- **"What if a compensation would itself need compensating?"** That's a design smell. Keep compensations simple, idempotent, and based on a goal state.
- **"How do you test this?"** Inject faults into each step and each compensation (timeouts, 500s, duplicates). Also run replay tests in the workflow engine.
- **"What do you tell the customer?"** Model it in the domain. "Order cancelled, refund in progress" is a real, valid state.

## Pitfalls

- Treating a timeout as success or as failure without checking.
- A new idempotency key for each retry.
- Saga state kept in memory, which disappears on restart.
- Putting the riskiest step after the pivot.
- Endless retries with no alert. Stuck sagas pile up quietly.
- No semantic locks, so other flows act on half-done sagas.
