---
title: Explain Kafka delivery semantics, consumer groups and how you avoid duplicate processing.
topic: messaging
kind: concept
difficulty: hard
tags: [kafka, messaging, idempotency, exactly-once, consumer-groups, spring-kafka, dead-letter-topic]
order: 40
spokenAnswer: >-
  A topic is split into partitions, and ordering is guaranteed only within a partition, so I choose the key carefully,
  for example the order id, so all events for one order land in the same partition in order. In a consumer group each
  partition is assigned to exactly one consumer, so parallelism is capped by the partition count, and extra consumers sit
  idle. Delivery semantics come from when you commit the offset. If I commit before processing and crash, the message is
  lost, that is at most once. If I process and then commit, a crash in between means the message is redelivered, that
  is at least once, and it is the normal choice. Exactly once exists inside Kafka with the idempotent producer and
  transactions for consume, transform and produce between topics, with consumers reading committed only. But as soon
  as I write to an external database or call an API, I am back to at least once, so the consumer must be idempotent, for
  example by recording processed event ids in the same database transaction or by using natural upserts. On the producer
  side I make sure acks is all with idempotence on, and replication factor three with min insync replicas two. And I
  handle poison messages with bounded retries and a dead letter topic, so one bad record does not block the partition.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Kafka gives you **at-least-once** delivery when used sanely, **exactly-once** only for Kafka-to-Kafka pipelines using transactions, and **nothing stops duplicates** at the boundary to your database or downstream APIs. So the real-world contract is: durable producer settings, process-then-commit consumers, **idempotent processing**, keyed partitioning for ordering, and a dead-letter strategy for poison pills.

## Under the hood

### Partitions and keys

- A topic is a set of append-only logs (partitions). Each record has an **offset** within its partition.
- Keyed records go to `murmur2(key) % numPartitions`. Same key, same partition, ordered. Null-key records are spread by the sticky partitioner (fills a batch for one partition, then moves on).
- **Adding partitions changes the mapping** for existing keys. If you rely on per-key ordering, plan the partition count up front (over-provision moderately, e.g. 12 to 48 for a busy topic).

### Replication and durability

- Each partition has a leader and followers; the **ISR** (in-sync replicas) are followers caught up within `replica.lag.time.max.ms` (30 s default).
- With `acks=all`, the leader acknowledges after all ISR members have the record. `min.insync.replicas=2` with `replication.factor=3` means a write needs at least two copies, so you tolerate one broker loss without data loss or downtime.
- Since Kafka 3.0 producers default to `acks=all` and `enable.idempotence=true`. Kafka 4.0 runs in KRaft mode only (no ZooKeeper).

### Idempotent producer

The broker assigns a producer id; the producer numbers each batch per partition. On a retry after a lost ack, the broker sees a duplicate sequence number and drops it. This eliminates duplicates **caused by producer retries**, and with `max.in.flight.requests.per.connection <= 5` it also preserves ordering. It does not deduplicate if your application calls `send()` twice.

### Consumer groups and rebalancing

```mermaid
flowchart LR
    subgraph T["Topic orders - 4 partitions"]
      P0[P0]
      P1[P1]
      P2[P2]
      P3[P3]
    end
    P0 --> C1["Consumer 1"]
    P1 --> C1
    P2 --> C2["Consumer 2"]
    P3 --> C3["Consumer 3"]
    C4["Consumer 4 idle"]
```

- The group coordinator assigns each partition to exactly one member. More consumers than partitions means idle consumers.
- Rebalances happen when members join, leave, or miss deadlines: no heartbeat within `session.timeout.ms` (45 s default) or no `poll()` within `max.poll.interval.ms` (5 min default).
- The cooperative sticky assignor moves only the partitions that need to move instead of revoking everything. Kafka 4.0 also makes the new consumer rebalance protocol (KIP-848, `group.protocol=consumer`) generally available, which moves assignment logic to the broker and makes rebalances incremental by default.

## Delivery semantics

```mermaid
sequenceDiagram
    participant K as Kafka
    participant C as Consumer
    participant DB as Database
    K->>C: poll, records 100..149
    C->>DB: process 100..149
    Note over C: crash here
    Note over K: offset 100 still committed
    K->>C: after rebalance, records 100..149 again
    C->>DB: process again, duplicates unless idempotent
```

| Mode | How | Failure outcome |
|---|---|---|
| At most once | Commit offset, then process | Crash after commit loses records |
| **At least once** | Process, then commit | Crash before commit reprocesses records |
| Exactly once (Kafka to Kafka) | Idempotent producer + transactions + `isolation.level=read_committed`, offsets committed inside the transaction | Atomic: output records and consumed offsets commit together |
| "Effectively once" to a DB | At least once + idempotent consumer | Duplicates arrive but have no effect |

### Exactly-once in Kafka Streams or consume-transform-produce

```java
producer.initTransactions();
while (running) {
    var records = consumer.poll(Duration.ofMillis(500));
    producer.beginTransaction();
    for (var r : records) {
        producer.send(new ProducerRecord<>("payments-enriched", r.key(), enrich(r.value())));
    }
    // consumed offsets become part of the same atomic transaction
    producer.sendOffsetsToTransaction(nextOffsets(records), consumer.groupMetadata());
    producer.commitTransaction();     // abortTransaction() on error
}
```

In Kafka Streams this is just `processing.guarantee=exactly_once_v2`. The guarantee covers Kafka state only; a side effect such as sending an email inside `process()` can still happen twice.

## Idempotent consumers in practice

Spring Kafka (Boot 3.x) disables auto-commit by default and commits after the listener returns (ack mode `BATCH`). Combine that with an inbox table in the same database transaction as the side effect:

```java
@KafkaListener(topics = "orders", groupId = "billing")
@Transactional                                      // DB transaction
public void onOrderPlaced(OrderPlaced event, @Header(KafkaHeaders.RECEIVED_KEY) String key) {
    // PRIMARY KEY (consumer, event_id) makes duplicates a no-op
    int inserted = jdbc.update("""
        INSERT INTO processed_event(consumer, event_id) VALUES ('billing', ?)
        ON CONFLICT DO NOTHING""", event.eventId());
    if (inserted == 0) return;                      // already handled
    invoices.createFor(event);                      // business side effect in the same tx
}
// If the DB tx commits and the app dies before the offset commit,
// the redelivered record hits the inbox row and is skipped.
```

Other approaches: natural upserts (`INSERT ... ON CONFLICT (order_id) DO UPDATE ... WHERE version < EXCLUDED.version`), or passing the event id as an idempotency key to a downstream API.

## Poison messages and retries

A record that always fails (bad schema, missing reference) blocks its partition forever under naive retry. Spring Kafka options:

```java
@Bean
DefaultErrorHandler errorHandler(KafkaTemplate<Object, Object> template) {
    var recoverer = new DeadLetterPublishingRecoverer(template);   // publishes to <topic>-dlt
    var backoff = new ExponentialBackOffWithMaxRetries(3);
    backoff.setInitialInterval(500);
    backoff.setMultiplier(2.0);
    var handler = new DefaultErrorHandler(recoverer, backoff);
    handler.addNotRetryableExceptions(DeserializationException.class, ValidationException.class);
    return handler;
}
```

- **Blocking retries** (above) keep order but stall the partition during backoff.
- **Non-blocking retries** (`@RetryableTopic`) move the record to `orders-retry-0`, `-retry-1`, ..., then `-dlt`, so the main partition keeps flowing. You lose strict ordering for that key, so use it only when ordering does not matter for failures.
- Use `ErrorHandlingDeserializer` so a corrupt payload goes to the DLT instead of crash-looping the consumer.
- Monitor DLT size and have a replay tool.

## Configuration cheat sheet

| Setting | Recommended | Why |
|---|---|---|
| `acks` | `all` (default since 3.0) | Wait for ISR |
| `enable.idempotence` | `true` (default since 3.0) | No duplicates from retries |
| `replication.factor` / `min.insync.replicas` | 3 / 2 | Survive one broker loss |
| `enable.auto.commit` | `false` (Spring default) | Commit after processing |
| `auto.offset.reset` | `earliest` for new groups that must not miss data | Default is `latest` |
| `max.poll.records` / `max.poll.interval.ms` | Size so a batch finishes well within the interval | Avoid rebalance loops |
| `isolation.level` | `read_committed` if producers use transactions | Skip aborted records |

## Production story

A billing consumer occasionally took 6 to 8 minutes per batch when a downstream tax API slowed down. That exceeded `max.poll.interval.ms` (5 minutes), the consumer was kicked from the group, its partitions were reassigned, and the same 500 records were processed again by another instance, which also stalled. The result was a rebalance storm and customers receiving duplicate invoices. Fixes: `max.poll.records=50`, a 2-second timeout plus circuit breaker on the tax API, an inbox table for idempotency, and an alert on consumer lag and rebalance rate. Duplicate invoices went to zero and lag recovered within minutes during later slowdowns.

## Common follow-ups

- **"How do you get global ordering?"** One partition, which caps throughput at one consumer. Usually you only need per-entity ordering, so key by entity id.
- **"How do you scale consumers past the partition count?"** Add partitions (breaks key mapping), or process in parallel within a consumer keyed by entity (Confluent Parallel Consumer).
- **"What happens if a broker dies with `acks=1`?"** The leader acknowledged before followers copied; if it dies, an unclean or normal failover can lose the record.
- **"How do you replay?"** Reset the group's offsets (`kafka-consumer-groups --reset-offsets --to-datetime`), which is safe only because consumers are idempotent.
- **"Schema evolution?"** Schema Registry with backward-compatible Avro or Protobuf; add optional fields, never repurpose them.

## Pitfalls

- Assuming exactly-once covers your database writes.
- Committing offsets asynchronously before processing completes (manual `ack` in the wrong place).
- Doing slow I/O per record without timeouts, causing poll interval violations and rebalance storms.
- Keyless events for an entity whose ordering matters.
- Unbounded retries on a poison pill blocking a partition.
- `min.insync.replicas=1` with `acks=all`, which silently degrades to single-copy durability.
