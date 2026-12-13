---
title: "The Dual-Write Problem: a service commits to its DB, then crashes before publishing to Kafka. How do you fix it without 2PC?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, outbox, cdc, idempotency, consistency, kafka, debezium, inbox]
order: 70
spokenAnswer: >-
  The root problem is two writes into two systems with no shared transaction, the database and Kafka. If I commit and
  then crash before publishing, the event is lost and downstream services never learn about the payment. If I publish
  first and the transaction then rolls back, I've announced something that never happened. Putting the Kafka send inside
  a Transactional method doesn't help, because the send isn't rolled back with the database. Two-phase commit would
  technically solve it, but it's slow, it blocks on the coordinator, and Kafka doesn't take part in XA anyway. The
  standard answer is the transactional outbox. In the same local transaction I write the business change and an event
  row into an outbox table, so either both exist or neither does. A separate relay then publishes those rows. The best
  relay is CDC, Debezium reading the Postgres write-ahead log with its outbox event router, because it's low latency and
  adds no polling load. The simpler option is a poller that selects batches with FOR UPDATE SKIP LOCKED. Either way the
  guarantee is at-least-once, so consumers have to be idempotent, usually with an inbox table of processed event ids
  written in the same transaction as the side effect. And I key events by aggregate id so ordering per entity holds.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Whenever one operation must change **state in a database** and **notify the world through a broker**, you have a dual write. Without a shared transaction, any crash, timeout or rollback between the two writes leaves them inconsistent: lost events or phantom events. The fix is to turn two writes into **one local write** (business row plus outbox row in the same transaction) and to move publishing into an asynchronous, retryable relay. That trades exactly-once dreams for **at-least-once delivery plus idempotent consumers**, which is the pragmatic definition of "effectively once" in distributed systems.

## Why the naive approaches fail

| Approach | Failure mode |
|---|---|
| Commit DB, then send to Kafka | Crash, deploy or broker outage between the two: **lost event** |
| Send to Kafka, then commit DB | Constraint violation or rollback after send: **phantom event** |
| `kafkaTemplate.send()` inside `@Transactional` | The send is not part of the DB transaction; still phantom or lost |
| `@TransactionalEventListener(AFTER_COMMIT)` then send | Better ordering, but a crash after commit still loses the event |
| 2PC / XA | Blocking protocol, coordinator is a single point of failure, Kafka doesn't support XA |
| Kafka transactions | Atomic only across Kafka partitions and consumer offsets, not your database |

```mermaid
sequenceDiagram
  participant S as Payment service
  participant DB as PostgreSQL
  participant K as Kafka
  S->>DB: INSERT payment, COMMIT
  Note over S: pod OOM-killed here
  S--xK: PaymentCompleted never sent
  Note over DB,K: DB says paid, nobody downstream knows
```

## The transactional outbox

```mermaid
flowchart LR
  API["POST /payments"] --> TX["Local transaction"]
  TX --> P[("payments")]
  TX --> O[("outbox")]
  O --> R["Relay: Debezium or poller"]
  R --> K[["Kafka: payment.events"]]
  K --> C["Consumer + inbox table"]
```

### Schema

```sql
CREATE TABLE outbox (
    id             UUID PRIMARY KEY,
    aggregatetype  TEXT        NOT NULL,   -- routes to topic, e.g. "payment"
    aggregateid    TEXT        NOT NULL,   -- Kafka key: preserves per-entity order
    type           TEXT        NOT NULL,   -- "PaymentCompleted"
    payload        JSONB       NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

The column names above match what Debezium's outbox event router expects by default, which saves configuration.

### Writing it (Spring Boot 3)

```java
@Service
@RequiredArgsConstructor
public class PaymentService {
    private final PaymentRepository payments;
    private final OutboxRepository outbox;
    private final ObjectMapper json;

    @Transactional
    public PaymentId pay(PayCommand cmd) {
        Payment p = payments.save(Payment.capture(cmd));
        outbox.save(new OutboxEvent(
                UUID.randomUUID(),
                "payment",
                p.id().toString(),
                "PaymentCompleted",
                json.valueToTree(new PaymentCompleted(p.id(), p.orderId(), p.amount()))));
        return p.id();   // both rows commit together, or neither does
    }
}
```

No Kafka client is touched in the request path. The API stays available even when Kafka is down; events pile up in the outbox and drain when it returns.

## Relay options

### Option A: CDC with Debezium (preferred at scale)

Debezium's PostgreSQL connector reads the WAL through a logical replication slot (`pgoutput` plugin), sees the committed insert into `outbox`, and the `EventRouter` single message transform turns it into a Kafka record: topic derived from `aggregatetype`, key from `aggregateid`, value from `payload`.

```properties
connector.class=io.debezium.connector.postgresql.PostgresConnector
plugin.name=pgoutput
table.include.list=public.outbox
transforms=outbox
transforms.outbox.type=io.debezium.transforms.outbox.EventRouter
transforms.outbox.route.topic.replacement=${routedByValue}.events
```

Properties: latency in the tens of milliseconds, no polling queries, strict commit order. Operational cost: Kafka Connect cluster, and you must watch the replication slot. A stalled connector makes Postgres retain WAL, which can fill the disk. Alert on slot lag (`pg_replication_slots` and `pg_wal_lsn_diff`). Since rows are only needed for the WAL, you can delete them right after insert or partition the table by day and drop old partitions.

### Option B: polling publisher

```java
@Scheduled(fixedDelay = 200)
@Transactional
public void relay() {
    List<OutboxEvent> batch = outbox.lockBatch(100);  // see query below
    for (OutboxEvent e : batch) {
        kafka.send(e.topic(), e.aggregateId(), e.payload().toString()).join(); // wait for ack
    }
    outbox.deleteAll(batch);   // delete only after Kafka acked (acks=all)
}
```

```sql
SELECT * FROM outbox
ORDER BY created_at
LIMIT 100
FOR UPDATE SKIP LOCKED;
```

`SKIP LOCKED` lets several relay instances work in parallel without blocking each other. Caveats: if the relay sends then crashes before deleting, the batch is re-sent (duplicates are expected); and with multiple pollers, strict ordering per aggregate is only guaranteed if one relay handles a given aggregate (e.g. partition outbox rows by hash of `aggregateid`). Producer settings: `acks=all`, `enable.idempotence=true` (the default since Kafka 3.0) to avoid broker-level duplicates from producer retries.

| Aspect | Debezium CDC | Polling publisher |
|---|---|---|
| Latency | ~tens of ms | Poll interval |
| DB load | Reads WAL, negligible | Repeated queries, index on `created_at` |
| Ordering | Commit order | Per relay; needs care with many relays |
| Infra | Kafka Connect, slot monitoring | Just the app |
| Good for | High volume, many services | Small teams, low volume |

## The consumer side: idempotency (inbox)

At-least-once means duplicates *will* happen: relay retries, consumer rebalances before offset commit, redeliveries after crashes.

```java
@KafkaListener(topics = "payment.events", groupId = "shipping")
@Transactional
public void on(ConsumerRecord<String, String> rec) {
    UUID eventId = UUID.fromString(new String(rec.headers().lastHeader("id").value()));
    // INSERT ... ON CONFLICT DO NOTHING returns 0 rows if already processed
    if (inbox.tryInsert(eventId) == 0) return;
    shipments.createFor(parse(rec.value()));   // same DB transaction as the inbox insert
}
```

Alternatives to an inbox table: natural idempotency (upsert by business key, "set status to SHIPPED" instead of "increment"), or a version check that ignores older events.

## Production story

An order service published `OrderPlaced` right after the JPA commit. During a Kafka broker rolling upgrade, sends failed for about 90 seconds; the code logged the error and moved on. Roughly 1,200 orders were paid but never reached the warehouse. Finance found the gap in a nightly reconciliation two days later. The team introduced an outbox with Debezium, backfilled the missing events from the orders table, and added a reconciliation check comparing order counts with downstream shipment counts per hour. Since then, a Kafka outage only delays fulfilment instead of silently dropping it.

## Common follow-ups

- **"Can Kafka transactions solve this?"** Only for read-process-write flows that stay inside Kafka (consume, produce, commit offsets atomically). As soon as an external database is involved, you're back to outbox/inbox.
- **"What about listen-to-yourself / event sourcing?"** Write only the event to Kafka and have your own service consume it to update the DB. That works but makes your own reads eventually consistent and turns Kafka into the source of truth.
- **"Is there an outbox without a table?"** On Postgres, `pg_logical_emit_message` writes a message straight into the WAL inside the transaction, and Debezium can capture it. It saves table maintenance but is Postgres-specific.
- **"How big should the payload be?"** Carry what consumers need (event-carried state transfer) but avoid huge blobs; Kafka's default max message size is about 1 MB.
- **"Ordering across aggregates?"** Not guaranteed and rarely needed. Per-aggregate ordering via the key is the realistic contract.

## Pitfalls

- Deleting outbox rows before Kafka acknowledges the send.
- Using the auto-increment id as the event id; consumers need a stable, globally unique id.
- Forgetting the outbox in a second code path (batch job, admin endpoint) that changes the same data.
- Letting a replication slot stall unnoticed until the disk fills.
- Assuming "exactly-once" and writing non-idempotent consumers (e.g. `balance = balance + amount`).
- Ignoring schema evolution of `payload`; it's a public contract like any API.
