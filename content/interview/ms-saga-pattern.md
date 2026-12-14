---
title: Orchestration vs choreography sagas — how do you choose?
topic: microservices
kind: concept
difficulty: hard
tags: [saga, distributed-transactions, orchestration, choreography, temporal, compensation, workflow]
order: 20
spokenAnswer: >-
  A saga is a sequence of local transactions, each one inside one service. Every step that might need undoing has a
  compensating action. We use it instead of a distributed two phase commit. There are two ways to coordinate it. In
  choreography, there is no coordinator. Each service listens for events and reacts. So the order service emits
  OrderCreated, inventory reserves stock and emits StockReserved, payment reacts to that, and so on. It is loosely
  coupled, and it is great for simple flows with two or three steps. But as the flow grows, the logic spreads across
  services. Nobody can see the whole process, and you risk cyclic event dependencies. In orchestration, a central
  orchestrator sends commands to each service and decides the next step. It can be a persisted state machine, or a
  workflow engine like Temporal or Camunda. It also handles timeouts, retries and compensation. I use orchestration for
  core multi step flows like checkout or onboarding, where visibility, timeouts and auditing matter. I use
  choreography for loosely related side effects, like notifications, analytics or search indexing. Either way, the
  rules are the same. Every step must be idempotent. Commands and events go through an outbox. Compensations are
  designed up front, and they are semantic, like a refund instead of a delete. And because sagas have no isolation, I
  use explicit pending states, so other flows do not act on half finished work.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Both styles build the same idea: **local transactions + compensations + reliable messaging**. The difference is **where the process logic lives**.

- **Choreography**: the logic is spread across event handlers. Low coupling, but low visibility. It is good for short flows and fan-out side effects.
- **Orchestration**: the logic lives in one component with stored state. It is explicit, testable, and easy to observe. It is good for long, branching, business-critical flows.

A practical system uses both. An orchestrated core process publishes domain events, and other services consume them in a choreographed way.

## Saga fundamentals

A saga `T1, T2, ..., Tn` has compensations `C1 ... Cn-1`. Steps come in three kinds:

| Step kind | Meaning | Example |
|---|---|---|
| Compensatable | Can be undone in a business sense | Reserve stock (release it), authorize a card (void it) |
| Pivot | The point of no return. If it succeeds, the saga must complete | Capture the payment, ship the parcel |
| Retriable | Comes after the pivot. It must succeed in the end, so you retry until it does | Send a confirmation, award loyalty points |

Order the steps so that risky, compensatable work happens **before** the pivot.

Sagas have no **isolation**. Other transactions can see the in-between state. Here is how you push back:

- **Semantic lock**: a status like `PENDING_PAYMENT` that other flows respect.
- **Commutative updates**: design operations so the order does not matter (increment/decrement).
- **Re-read value / version check**: check again before you act on data that might have changed.
- **Pessimistic view**: reorder steps to reduce the effect of dirty reads (do the reservation before you show "available").

## Choreography

```mermaid
sequenceDiagram
    participant O as Order
    participant I as Inventory
    participant P as Payment
    participant S as Shipping
    O->>I: event OrderCreated
    I->>P: event StockReserved
    P->>S: event PaymentAuthorized
    S->>O: event ShipmentScheduled
    Note over P: on failure emits PaymentFailed
    P-->>I: event PaymentFailed, release stock
    P-->>O: event PaymentFailed, cancel order
```

The strengths: there is no central component, and each service is autonomous. You can easily add a new listener (for example, analytics) without touching anyone else.

The weaknesses show up at around 4 to 5 steps:

- **No single place describes the process.** To answer "why is order 812 stuck?", you match events across the logs of several services.
- **Hidden coupling.** Payment must know that `StockReserved` means "now charge". If you rename or reorder steps, several teams must change things together.
- **Timeouts are awkward.** Who notices that `PaymentAuthorized` never arrived? Each service needs its own timers.
- **Cyclic dependencies** between the events of different services make changes risky.

## Orchestration

```mermaid
stateDiagram-v2
    [*] --> ReservingStock
    ReservingStock --> AuthorizingPayment: StockReserved
    ReservingStock --> Cancelled: OutOfStock
    AuthorizingPayment --> Confirmed: PaymentAuthorized
    AuthorizingPayment --> ReleasingStock: PaymentFailed or timeout
    ReleasingStock --> Cancelled: StockReleased
    Confirmed --> [*]
    Cancelled --> [*]
```

The orchestrator stores state for each saga instance. It sends commands (through an outbox) and receives replies. It also owns timeouts and compensation. Your options:

| Implementation | Fit |
|---|---|
| A hand-written state machine in a DB table | Few flows, and the team wants no new infra |
| Spring State Machine | State handling inside the process. Persistence is your job |
| Temporal | Durable execution. You write the flow as code. The engine stores every step and replays it after a failure |
| Camunda 8 / Zeebe | BPMN models, processes the business can see, human tasks |
| AWS Step Functions | Serverless, with native AWS integrations |

### Temporal-style orchestration in Java

```java
@WorkflowInterface
public interface CheckoutWorkflow {
    @WorkflowMethod
    OrderResult checkout(CheckoutRequest req);
}

public class CheckoutWorkflowImpl implements CheckoutWorkflow {
    private final InventoryActivities inventory = Workflow.newActivityStub(InventoryActivities.class,
        ActivityOptions.newBuilder()
            .setStartToCloseTimeout(Duration.ofSeconds(10))
            .setRetryOptions(RetryOptions.newBuilder().setMaximumAttempts(5).build())
            .build());
    private final PaymentActivities payment = Workflow.newActivityStub(PaymentActivities.class,
        ActivityOptions.newBuilder().setStartToCloseTimeout(Duration.ofSeconds(30)).build());

    @Override
    public OrderResult checkout(CheckoutRequest req) {
        Saga saga = new Saga(new Saga.Options.Builder().setParallelCompensation(false).build());
        try {
            String reservationId = inventory.reserve(req.orderId(), req.items());
            saga.addCompensation(inventory::release, reservationId);

            String authId = payment.authorize(req.orderId(), req.amount(), req.idempotencyKey());
            saga.addCompensation(payment::voidAuthorization, authId);

            payment.capture(authId);           // pivot: after this we only move forward
            return OrderResult.confirmed(req.orderId());
        } catch (ActivityFailure e) {
            saga.compensate();                 // runs compensations in reverse order
            return OrderResult.cancelled(req.orderId(), e.getMessage());
        }
    }
}
```

The workflow code looks synchronous. But Temporal stores each finished activity in an event history. If the worker crashes, another worker replays the history and continues exactly where it stopped. So workflow code must be **deterministic**. Do not use `Instant.now()`, `Random`, or direct I/O. Use `Workflow.currentTimeMillis()`, `Workflow.sleep()`, and activities instead.

## How to choose

| Criterion | Choreography | Orchestration |
|---|---|---|
| Number of steps | 2 to 4 | 4+ or branching |
| Visibility / audit | Needs tracing and event correlation | State per instance, which you can query |
| Timeouts and deadlines | Each service handles its own | Central and easy |
| Coupling | Services couple to each other's events | The orchestrator couples to the participants' APIs |
| Cost of reordering steps | High, many services change | Low, one place changes |
| Risk of a central bottleneck | None | The orchestrator must be HA and scalable |
| Team topology | Independent teams, loose flows | One team owns the business process |
| Typical use | Notifications, search indexing, analytics | Checkout, onboarding, loan approval, provisioning |

A rule of thumb: **if the business can draw the process on a whiteboard and asks "where is my order in it?", orchestrate it.**

## Production story

An insurance onboarding flow started out choreographed. The Application, KYC, Underwriting, Policy, and Billing services reacted to each other's events. After a year, it had 11 event types, two retry loops, and no owner. A support question like "why has this customer been pending for six days?" cost an engineer an hour of log searching. Usually the answer was an event between KYC and Underwriting that got lost or was never sent. The team moved the core into a Temporal workflow, owned by the Onboarding team. It had explicit timers, like "if KYC has not answered in 48 hours, escalate to manual review". They kept choreography for welcome emails and CRM sync. They also showed the workflow status in the support tool. Stuck applications became visible in a dashboard. The median time to resolve onboarding support tickets dropped from hours to minutes.

## Common follow-ups

- **"Is the orchestrator a single point of failure?"** It has state, but that state is stored. Run several instances. The engine itself (Temporal, Camunda) is also clustered.
- **"Doesn't orchestration create a god service?"** Only if business logic leaks into it. The orchestrator decides the *sequence*. The participants own the *rules and data*.
- **"How do participants stay idempotent?"** Every command carries a saga or step id. Participants record the ids they handled, so the orchestrator can retry safely.
- **"How do you version long-running sagas?"** Let old instances run on the old definition. Temporal has workflow versioning (`Workflow.getVersion`). BPMN engines version their process definitions.
- **"What if a compensation fails?"** Retry with backoff. If it still cannot succeed, move it to a manual-intervention state and send an alert.

## Pitfalls

- Using choreography for a long, critical flow, and then rebuilding the process from logs during every incident.
- Orchestrators that send commands directly instead of through an outbox. They lose commands when they crash.
- Compensations added as an afterthought, or modeled as deletes.
- Non-deterministic workflow code in Temporal (system time, random UUIDs) that breaks replay.
- No timeouts on steps, so sagas wait forever for a reply that will never come.
- Ignoring the isolation gap and letting other processes act on `PENDING` data.
