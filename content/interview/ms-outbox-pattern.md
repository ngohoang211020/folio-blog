---
title: What problem does the Transactional Outbox pattern solve, and how do you implement it?
topic: microservices
kind: concept
difficulty: medium
tags: [outbox, kafka, consistency, cdc, debezium, inbox, idempotency, dual-write]
order: 10
spokenAnswer: >-
  It solves the dual write problem. A service needs to update its database and publish an event, and if it does those
  as two separate operations, one can succeed while the other fails. Either the order is saved but the OrderPlaced
  event is lost, so downstream services never hear about it, or the event goes out for a transaction that later rolled
  back. There is no transaction spanning PostgreSQL and Kafka, so the fix is to stop writing to two systems. In the same
  local transaction as the business change I insert a row into an outbox table describing the event. Either both commit
  or neither does. A separate relay then publishes outbox rows to Kafka, either a poller that selects unpublished rows
  with for update skip locked, or better, change data capture with Debezium reading the write ahead log, which gives
  low latency and no polling load. Delivery is at least once, since the relay can crash after publishing but before
  marking the row, so consumers must be idempotent, typically with an inbox table of processed event ids written in
  the same transaction as their side effect. I keep events ordered per aggregate by using the aggregate id as the
  partition key, and I clean up old outbox rows so the table stays small.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The outbox turns "write to the DB **and** publish to the broker" into "write to the DB", which is atomic. A relay process then moves committed outbox rows to the broker **at least once**. Consumers dedupe. You get: no lost events, no phantom events for rolled-back transactions, per-aggregate ordering, and no distributed transaction.

## The dual-write problem

```java
@Transactional
public void place(Order order) {
    orders.save(order);
    kafka.send("orders", order.id(), new OrderPlaced(order));  // inside the tx, but Kafka is not part of it
}
```

Every ordering of these two operations has a failure mode:

| Sequence | Failure | Result |
|---|---|---|
| Send inside tx, then commit | Commit fails (constraint, deadlock, node crash) | Event published for an order that does not exist |
| Commit, then send | Broker unavailable, app crashes, send times out | Order exists, nobody downstream knows |
| `@TransactionalEventListener(AFTER_COMMIT)` then send | App crashes after commit | Same as above, event lost |

Retrying the send in memory does not help: the JVM can die at any moment, and the information "this event still needs sending" only lived in memory.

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

The event is a **public contract**, not your JPA entity serialized. Version it and keep it backward compatible.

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

Caveats:

- **Ordering with concurrent writers.** `created_at` order is not commit order; a transaction that started earlier can commit later. With `SKIP LOCKED` and multiple relays, two events for the same aggregate could be published out of order. Mitigate by partitioning relays by `hash(aggregate_id)`, or by a single active relay (leader), or by consumers checking aggregate versions.
- **Load.** Polling every 200 ms is fine for hundreds of events per second; beyond that, CDC scales better.
- **Cleanup.** Delete or partition-drop published rows (e.g. daily partitions, drop after 7 days). A bloated outbox with dead tuples slows the polling query.

## Relay option 2: CDC with Debezium

Debezium's PostgreSQL connector reads the **logical replication stream** (via a replication slot, `pgoutput` plugin) and turns each committed `INSERT` into the outbox into a Kafka record. The **Outbox Event Router** SMT routes by `aggregate_type`, uses `aggregate_id` as the key and `id` as an event id header.

Advantages: events emitted in **commit order**, latency in the tens of milliseconds, no polling queries. The relay can even delete rows right after insert (Debezium still sees the insert in the WAL), so the table stays empty.

Costs and gotchas:

- You operate Kafka Connect (or Debezium Server).
- A stalled connector keeps the **replication slot** from advancing, and PostgreSQL retains WAL until disk fills. Alert on slot lag (`pg_replication_slots`) and set `max_slot_wal_keep_size`.
- Failover of the primary needs slot handling (PostgreSQL 17 adds logical slot failover support; check your managed service).

| | Polling publisher | CDC (Debezium) |
|---|---|---|
| Latency | Poll interval (100 ms to seconds) | Tens of ms |
| Ordering | Needs care with concurrent writers | Commit order |
| DB load | Repeated queries + updates | Reads WAL, minimal |
| Infra | None extra | Kafka Connect, replication slot |
| Throughput | Moderate | High |
| Failure mode | Backlog in table | WAL retention growth |

## Consumer side: idempotency (the inbox)

The relay is at least once by nature, and Kafka consumers are at least once too. So:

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

If the side effect is in another system (an email, a payment API), pass the event id as the **idempotency key** to that system instead.

## Production story

A marketplace had sellers complaining that new listings sometimes never appeared in search. The listing service committed to PostgreSQL and then called `kafkaTemplate.send()` without waiting; during broker maintenance and pod evictions, sends were dropped. Roughly 0.05% of listings, a few hundred a day, were missing. They introduced an outbox with Debezium and the Outbox Event Router, keyed by listing id, and an inbox in the search indexer. Missing listings went to zero, and a one-time backfill re-emitted events for all listings changed in the previous 30 days, which was safe precisely because the indexer was idempotent. The first week also produced a lesson: a paused connector grew WAL by 80 GB over a weekend, so slot lag alerts were added.

## Common follow-ups

- **"Why not Kafka transactions?"** They are atomic across Kafka partitions, not across PostgreSQL and Kafka.
- **"Why not `@TransactionalEventListener`?"** Fine for in-process side effects, but the event lives in memory and is lost if the process dies after commit. Spring Modulith's event publication registry persists it, which is essentially an outbox.
- **"Event sourcing?"** If the event store is the source of truth, publishing from it removes the dual write too; the outbox is the lighter option for state-stored services.
- **"What goes in the payload?"** Enough for consumers to act without calling back (event-carried state transfer), but not internal fields you will want to change.
- **"How do you handle schema changes?"** Version the event type, use a schema registry, keep changes additive.

## Pitfalls

- Serializing JPA entities as events, leaking internal structure and lazy-loading issues.
- Multiple polling relays without per-aggregate partitioning, causing reordering.
- Never cleaning the outbox table.
- Forgetting consumer idempotency because "we use an outbox".
- Ignoring replication slot lag with Debezium until the disk fills.
- Publishing to Kafka from inside the transaction "as well, just to be fast", which brings back phantom events.
