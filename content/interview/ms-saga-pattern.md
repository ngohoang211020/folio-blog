---
title: Orchestration vs choreography sagas — how do you choose?
topic: microservices
kind: concept
difficulty: hard
tags: [saga, distributed-transactions]
order: 20
spokenAnswer: >-
  A saga is a sequence of local transactions with compensating actions instead of a distributed two-phase commit. In
  choreography, each service listens to events and reacts, so there's no central coordinator, which is loosely coupled and
  works well for simple flows with few steps. But as the flow grows it becomes hard to see and debug, with cyclic event
  dependencies. In orchestration, a central orchestrator, often a state machine or a workflow engine like Temporal or
  Camunda, tells each service what to do and handles timeouts and compensations. I use orchestration for core,
  multi-step business flows like checkout or onboarding where visibility matters, and choreography for side effects like
  notifications or analytics. Either way, steps must be idempotent and compensations must be designed up front,
  including semantic ones like issuing a refund rather than deleting a record.
createdAt: 2026-12-13T00:00:00.000Z
---

| | Choreography | Orchestration |
|---|---|---|
| Control | distributed, event-driven | central orchestrator |
| Coupling | services know events | orchestrator knows services |
| Visibility | low (need tracing) | high (state per instance) |
| Complexity growth | explodes with steps | linear |
| Tools | Kafka events | Temporal, Camunda, AWS Step Functions, custom state machine |

## Design rules
- Every step **idempotent**; every forward step has a **compensation** (semantic undo: refund, release, cancel).
- Pivot transaction: after it, only forward recovery (retry until success).
- Timeouts per step; saga state persisted.
- Isolation is lacking → countermeasures: semantic locks (`PENDING` status), commutative updates, re-reading values.

```java
// Temporal-style orchestration (sketch)
public void checkout(Order o) {
    var saga = new Saga(new Saga.Options.Builder().build());
    try {
        inventory.reserve(o);    saga.addCompensation(inventory::release, o);
        payment.authorize(o);    saga.addCompensation(payment::voidAuth, o);
        orders.confirm(o);
    } catch (ActivityFailure e) {
        saga.compensate();
        throw e;
    }
}
```
