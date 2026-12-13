---
title: What problem does the Transactional Outbox pattern solve, and how do you implement it?
topic: microservices
kind: concept
difficulty: medium
tags: [outbox, kafka, consistency, cdc]
order: 10
spokenAnswer: >-
  It solves the dual-write problem: a service needs to update its database and publish an event, and if I do both
  separately, one can succeed while the other fails, so other services miss the event or see an event for a change that
  was rolled back. With the outbox, I write the business change and an outbox row in the same local transaction. A
  separate relay then publishes outbox rows to Kafka, either a poller, or better, change data capture with Debezium
  reading the database log. Delivery is at least once, so consumers must be idempotent, for example by storing processed
  event ids. I also keep events ordered per aggregate by using the aggregate id as the Kafka partition key, and clean up
  old outbox rows.
createdAt: 2026-12-13T00:00:00.000Z
---

## The dual-write problem
```java
orderRepo.save(order);          // commits
kafka.send("orders", event);    // fails → nobody knows the order exists
```

## Outbox

```sql
CREATE TABLE outbox (
  id UUID PRIMARY KEY,
  aggregate_type TEXT, aggregate_id TEXT,
  type TEXT, payload JSONB,
  created_at TIMESTAMPTZ DEFAULT now()
);
```

```java
@Transactional
public void place(Order o) {
    orders.save(o);
    outbox.save(OutboxEvent.of("Order", o.id(), "OrderPlaced", toJson(o)));  // same tx
}
```

| Relay option | Pros | Cons |
|---|---|---|
| Polling publisher (`SELECT … FOR UPDATE SKIP LOCKED`) | simple | latency, DB load |
| **CDC (Debezium outbox event router)** | low latency, no polling | infra (Kafka Connect) |

## Consumer side (Inbox / idempotent consumer)
- `processed_events(event_id PK)` inserted in the same tx as the side effect → duplicates ignored.
- Partition key = aggregate id → per-aggregate ordering.
