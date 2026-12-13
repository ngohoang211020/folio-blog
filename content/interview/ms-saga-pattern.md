---
title: Orchestration vs choreography sagas — how do you choose?
topic: microservices
kind: concept
difficulty: hard
tags: [saga, distributed-transactions, orchestration, choreography, temporal, compensation, workflow]
order: 20
spokenAnswer: >-
  A saga is a sequence of local transactions, each in one service, where every step that might need undoing has a
  compensating action, instead of a distributed two phase commit. There are two ways to coordinate it. In choreography
  there is no coordinator. Each service listens for events and reacts, so order service emits OrderCreated, inventory
  reserves stock and emits StockReserved, payment reacts to that, and so on. It is loosely coupled and great for simple
  flows with two or three steps, but as the flow grows the logic is spread across services, nobody can see the whole
  process, and you risk cyclic event dependencies. In orchestration a central orchestrator, either a persisted state
  machine or a workflow engine like Temporal or Camunda, sends commands to each service and decides the next step,
  including timeouts, retries and compensation. I use orchestration for core multi step flows like checkout or
  onboarding, where visibility, timeouts and auditing matter, and choreography for loosely related side effects like
  notifications, analytics or search indexing. Either way the rules are the same. Every step must be idempotent,
  commands and events go through an outbox, compensations are designed up front and are semantic, like refunding
  rather than deleting, and because sagas have no isolation I use explicit pending states so other flows do not act on
  half finished work.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Both styles implement the same idea: **local transactions + compensations + reliable messaging**. The difference is **where the process logic lives**.

- **Choreography**: logic distributed in event handlers. Low coupling, low visibility. Good for short flows and fan-out side effects.
- **Orchestration**: logic in one component with persisted state. Explicit, testable, observable. Good for long, branching, business-critical flows.

A pragmatic system uses both: an orchestrated core process that publishes domain events which other services consume choreographically.

## Saga fundamentals

A saga `T1, T2, ..., Tn` has compensations `C1 ... Cn-1`. Steps fall into three kinds:

| Step kind | Meaning | Example |
|---|---|---|
| Compensatable | Can be semantically undone | Reserve stock (release), authorize card (void) |
| Pivot | Point of no return; if it succeeds, the saga must complete | Capture payment, ship the parcel |
| Retriable | After the pivot; must eventually succeed, retried until it does | Send confirmation, award loyalty points |

Order steps so risky, compensatable work happens **before** the pivot.

Sagas lack **isolation**: other transactions see intermediate state. Countermeasures:

- **Semantic lock**: a status like `PENDING_PAYMENT` that other flows respect.
- **Commutative updates**: design operations so order does not matter (increment/decrement).
- **Re-read value / version check** before acting on data that might have changed.
- **Pessimistic view**: reorder steps to minimize the effect of dirty reads (do the reservation before showing "available").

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

Strengths: no central component, each service autonomous, easy to add a new listener (e.g. analytics) without touching anyone.

Weaknesses that show up around 4 to 5 steps:

- **No single place describes the process.** To answer "why is order 812 stuck?" you correlate events across several services' logs.
- **Implicit coupling**: Payment must know that `StockReserved` means "now charge". Renaming or reordering steps requires coordinated changes across teams.
- **Timeouts are awkward**: who notices that `PaymentAuthorized` never arrived? Each service needs its own timers.
- **Cyclic dependencies** between services' events make changes risky.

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

The orchestrator persists per-instance state, sends commands (via outbox), receives replies, and owns timeouts and compensation. Options:

| Implementation | Fit |
|---|---|
| Hand-rolled state machine in a DB table | Few flows, team wants no new infra |
| Spring State Machine | In-process state handling; persistence is your job |
| Temporal | Durable execution: write the flow as code, the engine persists every step and replays on failure |
| Camunda 8 / Zeebe | BPMN models, business-visible processes, human tasks |
| AWS Step Functions | Serverless, AWS-native integrations |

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

The workflow code looks synchronous, but Temporal persists each completed activity in an event history. If the worker crashes, another worker replays the history and resumes exactly where it stopped. Workflow code must therefore be **deterministic**: no `Instant.now()`, `Random` or direct I/O; use `Workflow.currentTimeMillis()`, `Workflow.sleep()` and activities.

## How to choose

| Criterion | Choreography | Orchestration |
|---|---|---|
| Number of steps | 2 to 4 | 4+ or branching |
| Visibility / audit | Needs tracing and event correlation | State per instance, queryable |
| Timeouts and deadlines | Each service handles its own | Centralized, easy |
| Coupling | Services couple to each other's events | Orchestrator couples to participants' APIs |
| Change cost of reordering steps | High, many services | Low, one place |
| Risk of a central bottleneck | None | Orchestrator must be HA and scalable |
| Team topology | Independent teams, loose flows | One team owns the business process |
| Typical use | Notifications, search indexing, analytics | Checkout, onboarding, loan approval, provisioning |

Rule of thumb: **if the business can draw the process on a whiteboard and asks "where is my order in it?", orchestrate it.**

## Production story

An insurance onboarding flow started choreographed: Application, KYC, Underwriting, Policy and Billing services reacting to each other's events. After a year it had 11 event types, two retry loops and no owner. A support question like "why has this customer been pending for six days?" took an engineer an hour of log searching; the answer was usually a lost or never-emitted event between KYC and Underwriting. The team moved the core to a Temporal workflow owned by the Onboarding team with explicit timers ("if KYC has not answered in 48 hours, escalate to manual review"), kept choreography for welcome emails and CRM sync, and exposed workflow status in the support tool. Stuck applications became visible in a dashboard, and median time to resolve support tickets about onboarding dropped from hours to minutes.

## Common follow-ups

- **"Is the orchestrator a single point of failure?"** It is stateful but its state is persisted; run multiple instances, and the engine (Temporal, Camunda) is itself clustered.
- **"Doesn't orchestration create a god service?"** Only if business logic leaks into it. The orchestrator decides *sequence*; participants own *rules and data*.
- **"How do participants stay idempotent?"** Every command carries a saga or step id; participants record handled ids, and the orchestrator can safely retry.
- **"How do you version long-running sagas?"** Run old instances on the old definition; Temporal has workflow versioning (`Workflow.getVersion`), BPMN engines version process definitions.
- **"What if a compensation fails?"** Retry with backoff; if it still cannot succeed, move to a manual-intervention state and alert.

## Pitfalls

- Choreography for a long, critical flow, then rebuilding orchestration from logs during every incident.
- Orchestrators that send commands directly instead of through an outbox, losing commands on crash.
- Compensations added as an afterthought, or modelled as deletes.
- Non-deterministic workflow code in Temporal (system time, random UUIDs) breaking replay.
- No timeouts on steps, so sagas wait forever for a reply that will never come.
- Ignoring the isolation gap and letting other processes act on `PENDING` data.
