---
title: "The Dual-Write Problem: a service commits to its DB, then crashes before publishing to Kafka. How do you fix it without 2PC?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, outbox, cdc, idempotency, consistency]
order: 70
spokenAnswer: >-
  The root problem is two writes to two systems with no shared transaction: the database and Kafka. If I commit and
  crash before publishing, the event is lost; if I publish first and the transaction rolls back, I've announced something
  that never happened. Two-phase commit would fix it but is slow, blocks on the coordinator, and Kafka doesn't really
  participate in XA anyway. The standard answer is the transactional outbox: in the same local transaction I write the
  business change and an event row into an outbox table, so they're atomic. A separate relay publishes the outbox rows,
  ideally Debezium reading the write-ahead log, or a polling publisher with skip locked. That gives at-least-once delivery,
  so consumers must be idempotent, using an inbox table of processed event ids or natural upserts, and I key events by
  aggregate id to keep per-entity ordering.
createdAt: 2026-12-13T00:00:00.000Z
---

## Why naive approaches fail

| Approach | Failure |
|---|---|
| commit DB → send Kafka | crash in between → **lost event** |
| send Kafka → commit DB | rollback → **phantom event** |
| send inside `@Transactional` | Kafka send isn't rolled back with the DB |
| 2PC / XA | slow, coordinator SPOF, poor broker support |

## Solution: Outbox + relay + idempotent consumer

```java
@Transactional
public void pay(PayCommand cmd) {
    var payment = payments.save(Payment.from(cmd));
    outbox.save(new OutboxEvent(UUID.randomUUID(), "Payment", payment.id(),
                                "PaymentCompleted", json(payment)));   // same tx = atomic
}
```

- **Relay**: Debezium outbox event router (reads WAL, low latency) or a poller:
  `SELECT … FROM outbox ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED`.
- **Kafka key** = aggregate id → ordering per payment.
- **Consumer**: insert `event_id` into `processed_events` in the same tx as the side effect; duplicate key → skip.
- **Housekeeping**: delete/partition old outbox rows; monitor relay lag.

**Follow-up they may ask:** "Can Kafka transactions solve it?" Only for Kafka→Kafka (read-process-write). With an external DB you're back to outbox/inbox.
