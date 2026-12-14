---
title: What problem does the Transactional Outbox pattern solve, and how do you implement it?
topic: microservices
kind: concept
difficulty: medium
tags: [outbox, kafka, consistency, cdc, debezium, inbox, idempotency, dual-write]
order: 10
spokenAnswer: >-
  It solves the dual write problem. A service needs to update its database and publish an event. If it does those as
  two separate steps, one can succeed while the other fails. Either the order is saved but the OrderPlaced event is
  lost, so downstream services never hear about it. Or the event goes out for a transaction that later rolled back.
  There is no transaction that covers both PostgreSQL and Kafka. So the fix is to stop writing to two systems. In the
  same local transaction as the business change, I insert a row into an outbox table that describes the event. Either
  both commit, or neither does. A separate relay then publishes outbox rows to Kafka. It can be a poller that selects
  unpublished rows with for update skip locked. Or better, it can be change data capture with Debezium reading the
  write ahead log. That gives low latency and no polling load. Delivery is at least once, because the relay can crash
  after publishing but before marking the row. So consumers must be idempotent. Usually they keep an inbox table of
  processed event ids, written in the same transaction as their side effect. I keep events ordered per aggregate by
  using the aggregate id as the partition key. And I clean up old outbox rows, so the table stays small.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The outbox turns "write to the DB **and** publish to the broker" into just "write to the DB". That single write is atomic. A relay process then moves committed outbox rows to the broker **at least once**. Consumers remove duplicates. What you get: no lost events, no phantom events for rolled-back transactions, ordering per aggregate, and no distributed transaction.

## The dual-write problem

```java
@Transactional
public void place(Order order) {
    orders.save(order);
    kafka.send("orders", order.id(), new OrderPlaced(order));  // inside the tx, but Kafka is not part of it
}
```

No matter how you order these two operations, something can go wrong:

| Sequence | Failure | Result |
|---|---|---|
| Send inside the tx, then commit | The commit fails (constraint, deadlock, node crash) | An event is published for an order that does not exist |
| Commit, then send | The broker is down, the app crashes, or the send times out | The order exists, but nobody downstream knows |
| `@TransactionalEventListener(AFTER_COMMIT)` then send | The app crashes after the commit | Same as above, the event is lost |

Retrying the send in memory does not help. The JVM can die at any moment. And the fact "this event still needs sending" lived only in memory.

## How the outbox works

```mermaid
flowchart LR
    A["Order service<br/>BEGIN<br/>INSERT orders<br/>INSERT outbox<br/>COMMIT"] --> DB[("PostgreSQL<br/>WAL")]
    DB --> R["Relay<br/>Debezium or poller"]
    R --> K["Kafka topic order.events<br/>key = aggregate_id"]
    K --> C1["Billing<br/>inbox dedupe"]
    K --> C2["Shipping<br/>inbox dedupe"]
```

### Schema

```sql
CREATE TABLE outbox (
  id              UUID PRIMARY KEY,              -- also the event id consumers dedupe on
  aggregate_type  TEXT        NOT NULL,          -- routes to topic, e.g. "Order"
  aggregate_id    TEXT        NOT NULL,          -- Kafka key, preserves per-aggregate order
  type            TEXT        NOT NULL,          -- "OrderPlaced"
  payload         JSONB       NOT NULL,
  headers         JSONB,                         -- traceparent, schema version
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  published_at    TIMESTAMPTZ                    -- only used by the polling relay
);
CREATE INDEX outbox_unpublished ON outbox (created_at) WHERE published_at IS NULL;
```

### Writing (Spring Boot 3)

```java
@Service
@RequiredArgsConstructor
class OrderService {
    private final OrderRepository orders;
    private final OutboxRepository outbox;
    private final ObjectMapper json;

    @Transactional
    public Order place(PlaceOrder cmd) {
        Order order = orders.save(Order.from(cmd));
        var event = new OrderPlaced(order.id(), order.customerId(), order.totalCents(), Instant.now());
        outbox.save(new OutboxEvent(
                UUID.randomUUID(), "Order", order.id().toString(),
                "OrderPlaced", json.valueToTree(event), currentTraceHeaders()));
        return order;                         // both rows commit or neither does
    }
}
```

The event is a **public contract**. It is not your JPA entity turned into JSON. Give it a version, and keep it backward compatible.

## Relay option 1: polling publisher

```java
@Scheduled(fixedDelay = 200)
@Transactional
public void publishBatch() {
    List<OutboxEvent> batch = jdbc.query("""
        SELECT * FROM outbox
         WHERE published_at IS NULL
         ORDER BY created_at
         LIMIT 100
         FOR UPDATE SKIP LOCKED""", mapper);   // several relay instances can run safely
    for (OutboxEvent e : batch) {
        kafka.send(topicFor(e), e.aggregateId(), e.toRecordValue()).get(5, TimeUnit.SECONDS);
        // crash here => row stays unpublished => resent later => duplicate, by design
    }
    jdbc.batchUpdate("UPDATE outbox SET published_at = now() WHERE id = ?", ids(batch));
}
```

Some caveats:

- **Ordering with concurrent writers.** `created_at` order is not commit order. A transaction that started earlier can commit later. With `SKIP LOCKED` and several relays, two events for the same aggregate could go out of order. You can fix this in a few ways. Split relays by `hash(aggregate_id)`. Or run a single active relay (a leader). Or have consumers check aggregate versions.
- **Load.** Polling every 200 ms is fine for hundreds of events per second. Above that, CDC scales better.
- **Cleanup.** Delete published rows, or drop old partitions (for example, daily partitions dropped after 7 days). A bloated outbox full of dead tuples slows down the polling query.

## Relay option 2: CDC with Debezium

Debezium's PostgreSQL connector reads the **logical replication stream**. It uses a replication slot and the `pgoutput` plugin. It turns each committed `INSERT` into the outbox into a Kafka record. The **Outbox Event Router** SMT routes by `aggregate_type`. It uses `aggregate_id` as the key and `id` as an event id header.

The advantages: events go out in **commit order**, latency is in the tens of milliseconds, and there are no polling queries. The relay can even delete rows right after the insert. Debezium still sees the insert in the WAL, so the table stays empty.

The costs and gotchas:

- You have to run Kafka Connect (or Debezium Server).
- If the connector stalls, the **replication slot** stops moving forward. PostgreSQL then keeps WAL until the disk fills. Alert on slot lag (`pg_replication_slots`), and set `max_slot_wal_keep_size`.
- A failover of the primary needs slot handling. PostgreSQL 17 adds logical slot failover support, but check your managed service.

| | Polling publisher | CDC (Debezium) |
|---|---|---|
| Latency | The poll interval (100 ms to seconds) | Tens of ms |
| Ordering | Needs care with concurrent writers | Commit order |
| DB load | Repeated queries + updates | Reads the WAL, minimal |
| Infra | Nothing extra | Kafka Connect, a replication slot |
| Throughput | Moderate | High |
| Failure mode | A backlog in the table | WAL retention keeps growing |

## Consumer side: idempotency (the inbox)

The relay is at least once by nature. Kafka consumers are at least once too. So you do this:

```java
@KafkaListener(topics = "order.events", groupId = "billing")
@Transactional
public void on(ConsumerRecord<String, String> rec) {
    UUID eventId = UUID.fromString(header(rec, "id"));
    int fresh = jdbc.update(
        "INSERT INTO inbox(consumer, event_id) VALUES ('billing', ?) ON CONFLICT DO NOTHING", eventId);
    if (fresh == 0) return;            // duplicate
    billing.handle(parse(rec.value()));// side effect in the same DB tx as the inbox insert
}
```

What if the side effect lives in another system, like an email or a payment API? Then pass the event id to that system as the **idempotency key**.

## Production story

On a marketplace, sellers complained that new listings sometimes never showed up in search. The listing service committed to PostgreSQL and then called `kafkaTemplate.send()` without waiting. During broker maintenance and pod evictions, those sends got dropped. About 0.05% of listings were missing, a few hundred a day. The team added an outbox with Debezium and the Outbox Event Router, keyed by listing id. They also added an inbox in the search indexer. Missing listings dropped to zero. A one-time backfill sent events again for all listings changed in the last 30 days. That was safe only because the indexer was idempotent. The first week also taught a lesson. A paused connector grew the WAL by 80 GB over a weekend, so the team added slot lag alerts.

## Common follow-ups

- **"Why not Kafka transactions?"** They are atomic across Kafka partitions. They are not atomic across PostgreSQL and Kafka.
- **"Why not `@TransactionalEventListener`?"** It is fine for side effects inside the same process. But the event lives in memory, and it is lost if the process dies after the commit. Spring Modulith's event publication registry stores it, which is basically an outbox.
- **"Event sourcing?"** If the event store is the source of truth, publishing from it also removes the dual write. The outbox is the lighter option for services that store state.
- **"What goes in the payload?"** Enough for consumers to act without calling you back (event-carried state transfer). But leave out internal fields you will want to change.
- **"How do you handle schema changes?"** Version the event type, use a schema registry, and keep changes additive.

## Pitfalls

- Serializing JPA entities as events. This leaks internal structure and causes lazy-loading issues.
- Several polling relays without splitting by aggregate, which reorders events.
- Never cleaning the outbox table.
- Forgetting consumer idempotency because "we use an outbox".
- Ignoring replication slot lag with Debezium until the disk fills.
- Publishing to Kafka from inside the transaction "as well, just to be fast". That brings phantom events back.
