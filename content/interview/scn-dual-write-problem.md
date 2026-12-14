---
title: "The Dual-Write Problem: a service commits to its DB, then crashes before publishing to Kafka. How do you fix it without 2PC?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, outbox, cdc, idempotency, consistency, kafka, debezium, inbox]
order: 70
spokenAnswer: >-
  The root problem is two writes into two systems, the database and Kafka, with no shared transaction. If I commit and
  then crash before I publish, the event is lost. Downstream services never learn about the payment. If I publish first
  and the transaction then rolls back, I've announced something that never happened. Putting the Kafka send inside a
  Transactional method doesn't help, because the send is not rolled back with the database. Two-phase commit would solve
  it on paper. But it's slow, it blocks on the coordinator, and Kafka doesn't take part in XA anyway. The standard answer
  is the transactional outbox. In the same local transaction, I write the business change and an event row into an
  outbox table. So either both exist or neither does. A separate relay then publishes those rows. The best relay is CDC.
  That means Debezium reads the Postgres write-ahead log with its outbox event router. It has low latency and adds no
  polling load. The simpler option is a poller that selects batches with FOR UPDATE SKIP LOCKED. Either way, the
  guarantee is at-least-once. So consumers have to be idempotent. Usually that means an inbox table of processed event
  ids, written in the same transaction as the side effect. And I key events by aggregate id, so ordering per entity
  holds.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Say one operation must change **state in a database** and also **tell the world through a broker**. That is a dual write. There is no shared transaction between the two. So any crash, timeout, or rollback between the two writes leaves them out of sync. You get lost events or phantom events. The fix is to turn two writes into **one local write**: the business row plus an outbox row, in the same transaction. Then you move publishing into an async relay that can retry. You give up the dream of exactly-once. In return, you get **at-least-once delivery plus idempotent consumers**. In distributed systems, that is the practical meaning of "effectively once".

## Why the naive approaches fail

| Approach | Failure mode |
|---|---|
| Commit DB, then send to Kafka | A crash, deploy, or broker outage between the two: **lost event** |
| Send to Kafka, then commit DB | A constraint violation or rollback after the send: **phantom event** |
| `kafkaTemplate.send()` inside `@Transactional` | The send is not part of the DB transaction, so you still get phantom or lost events |
| `@TransactionalEventListener(AFTER_COMMIT)` then send | Better ordering, but a crash after commit still loses the event |
| 2PC / XA | A blocking protocol, the coordinator is a single point of failure, and Kafka doesn't support XA |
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

These column names match what Debezium's outbox event router expects by default. That saves you some configuration.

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

The request path never touches a Kafka client. So the API stays available even when Kafka is down. Events pile up in the outbox and drain when Kafka comes back.

## Relay options

### Option A: CDC with Debezium (preferred at scale)

CDC means change data capture. Debezium's PostgreSQL connector reads the WAL through a logical replication slot (the `pgoutput` plugin). It sees the committed insert into `outbox`. Then the `EventRouter` single message transform turns that row into a Kafka record. The topic comes from `aggregatetype`, the key from `aggregateid`, and the value from `payload`.

```properties
connector.class=io.debezium.connector.postgresql.PostgresConnector
plugin.name=pgoutput
table.include.list=public.outbox
transforms=outbox
transforms.outbox.type=io.debezium.transforms.outbox.EventRouter
transforms.outbox.route.topic.replacement=${routedByValue}.events
```

What you get: latency in the tens of milliseconds, no polling queries, and strict commit order. What it costs to run: a Kafka Connect cluster, and you must watch the replication slot. If the connector stalls, Postgres keeps the WAL around, and that can fill the disk. Alert on slot lag (`pg_replication_slots` and `pg_wal_lsn_diff`). The rows only need to reach the WAL. So you can delete them right after insert, or partition the table by day and drop old partitions.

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

`SKIP LOCKED` lets several relay instances work in parallel without blocking each other. There are two caveats. First, if the relay sends and then crashes before deleting, the batch gets sent again. So expect duplicates. Second, with many pollers, strict ordering per aggregate only holds if one relay handles a given aggregate. For example, you can partition outbox rows by a hash of `aggregateid`. For the producer, set `acks=all` and `enable.idempotence=true` (the default since Kafka 3.0). This avoids broker-level duplicates from producer retries.

| Aspect | Debezium CDC | Polling publisher |
|---|---|---|
| Latency | ~tens of ms | The poll interval |
| DB load | Reads the WAL, so very small | Repeated queries, needs an index on `created_at` |
| Ordering | Commit order | Per relay; needs care with many relays |
| Infra | Kafka Connect, slot monitoring | Just the app |
| Good for | High volume, many services | Small teams, low volume |

## The consumer side: idempotency (inbox)

At-least-once means duplicates *will* happen. They come from relay retries, consumer rebalances before the offset commit, and redeliveries after crashes.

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

You have other options besides an inbox table. One is natural idempotency: upsert by business key, or "set status to SHIPPED" instead of "increment". Another is a version check that ignores older events.

## Production story

An order service published `OrderPlaced` right after the JPA commit. During a rolling upgrade of the Kafka brokers, sends failed for about 90 seconds. The code logged the error and moved on. About 1,200 orders were paid but never reached the warehouse. Finance found the gap two days later, in a nightly reconciliation. The team added an outbox with Debezium. They backfilled the missing events from the orders table. They also added an hourly reconciliation check that compares order counts with downstream shipment counts. Since then, a Kafka outage only delays fulfilment. It no longer drops orders silently.

## Common follow-ups

- **"Can Kafka transactions solve this?"** Only for read-process-write flows that stay inside Kafka (consume, produce, and commit offsets atomically). Once an external database is involved, you're back to outbox and inbox.
- **"What about listen-to-yourself / event sourcing?"** You write only the event to Kafka. Then your own service consumes it to update the DB. That works. But your own reads become eventually consistent, and Kafka becomes the source of truth.
- **"Is there an outbox without a table?"** On Postgres, `pg_logical_emit_message` writes a message straight into the WAL inside the transaction. Debezium can capture it. It saves table maintenance, but it only works on Postgres.
- **"How big should the payload be?"** Carry what consumers need (event-carried state transfer). But avoid huge blobs. Kafka's default max message size is about 1 MB.
- **"Ordering across aggregates?"** It is not guaranteed, and you rarely need it. Ordering per aggregate, through the key, is the realistic contract.

## Pitfalls

- Deleting outbox rows before Kafka acknowledges the send.
- Using the auto-increment id as the event id. Consumers need a stable, globally unique id.
- Forgetting the outbox in a second code path (a batch job, an admin endpoint) that changes the same data.
- Letting a replication slot stall unnoticed until the disk fills.
- Assuming "exactly-once" and writing consumers that are not idempotent (for example, `balance = balance + amount`).
- Ignoring schema evolution of `payload`. It is a public contract, like any API.
