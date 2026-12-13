---
title: Design the checkout flow of an e-commerce platform (order, payment, inventory).
topic: system-design
kind: concept
difficulty: hard
tags: [saga, payments, idempotency, consistency]
order: 50
spokenAnswer: >-
  Checkout spans order, inventory and payment services, so I can't use one database transaction. I'd use a saga. The
  order service creates the order in pending state, then inventory reserves stock with a time-limited reservation, then
  payment authorizes the card through the payment provider. If everything succeeds, the order is confirmed and payment is
  captured later at shipping. If a step fails, compensating actions run, like releasing the reservation or voiding the
  authorization. Every call carries an idempotency key, because clients and the payment provider retry. Events are
  published with the transactional outbox so state changes and messages can't diverge. I'd use orchestration for checkout
  because the flow is business-critical and easier to observe in one place, and a reconciliation job compares our payment
  records with the provider's daily.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
sequenceDiagram
  participant C as Client
  participant O as Order (orchestrator)
  participant I as Inventory
  participant P as Payment
  C->>O: POST /checkout (Idempotency-Key)
  O->>O: create order PENDING (+ outbox)
  O->>I: reserve items (TTL 15 min)
  I-->>O: reserved
  O->>P: authorize amount
  alt authorized
    P-->>O: ok
    O->>O: CONFIRMED
  else declined / timeout
    P-->>O: fail
    O->>I: release reservation (compensate)
    O->>O: CANCELLED
  end
```

## Key points
- **Idempotency-Key** header persisted with response → safe client retries; pass idempotency keys to PSP.
- **Outbox** + CDC/poller → exactly-once *effect* with at-least-once delivery; consumers dedupe.
- **Inventory**: reservation with expiry; atomic conditional decrement; oversell guard.
- **Payment**: authorize → capture; handle "unknown" outcome (timeout) by querying PSP status, never blindly retry a charge.
- **Orchestration vs choreography**: orchestration for core checkout (visibility, timeouts), choreography for side effects (email, loyalty).
- **Reconciliation** job vs PSP settlement reports.
- Observability: trace id across services; state machine per order.
