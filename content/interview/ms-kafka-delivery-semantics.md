---
title: Explain Kafka delivery semantics, consumer groups and how you avoid duplicate processing.
topic: messaging
kind: concept
difficulty: hard
tags: [kafka, messaging, idempotency, exactly-once, consumer-groups, spring-kafka, dead-letter-topic]
order: 40
spokenAnswer: >-
  A topic is split into partitions. Ordering is guaranteed only inside one partition. So I choose the key carefully,
  for example the order id. Then all events for one order land in the same partition, in order. In a consumer group,
  each partition goes to exactly one consumer. So the partition count caps parallelism, and extra consumers sit idle.
  Delivery semantics come from when you commit the offset. If I commit before processing and then crash, the message
  is lost. That is at most once. If I process and then commit, a crash in between means the message comes again. That
  is at least once, and it is the normal choice. Exactly once exists inside Kafka. It uses the idempotent producer and
  transactions for consume, transform and produce between topics, and consumers read committed only. But as soon as I
  write to an external database or call an API, I am back to at least once. So the consumer must be idempotent. For
  example, I record processed event ids in the same database transaction, or I use natural upserts. On the producer
  side, I make sure acks is all and idempotence is on. I use replication factor three with min in sync replicas two.
  And I handle poison messages with limited retries and a dead letter topic, so one bad record does not block the
  partition.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Used in a sane way, Kafka gives you **at-least-once** delivery. It gives you **exactly-once** only for Kafka-to-Kafka pipelines that use transactions. And **nothing stops duplicates** at the edge where you write to your database or call downstream APIs. So the real-world contract looks like this: durable producer settings, consumers that process and then commit, **idempotent processing**, keyed partitions for ordering, and a dead-letter plan for poison pills.

## Under the hood

### Partitions and keys

- A topic is a set of append-only logs, called partitions. Each record has an **offset** inside its partition.
- Keyed records go to `murmur2(key) % numPartitions`. Same key means same partition, in order. Records with a null key are spread by the sticky partitioner. It fills a batch for one partition, then moves on.
- **Adding partitions changes the mapping** for existing keys. If you rely on per-key ordering, plan the partition count up front. Over-provision a bit, for example 12 to 48 for a busy topic.

### Replication and durability

- Each partition has a leader and followers. The **ISR** (in-sync replicas) are the followers that caught up within `replica.lag.time.max.ms` (30 s by default).
- With `acks=all`, the leader acknowledges only after all ISR members have the record. Use `min.insync.replicas=2` with `replication.factor=3`. Then a write needs at least two copies, and you can lose one broker without data loss or downtime.
- Since Kafka 3.0, producers default to `acks=all` and `enable.idempotence=true`. Kafka 4.0 runs only in KRaft mode (no ZooKeeper).

### Idempotent producer

The broker gives each producer an id. The producer numbers each batch per partition. Say an ack gets lost and the producer retries. The broker sees a duplicate sequence number and drops it. This removes duplicates **caused by producer retries**. With `max.in.flight.requests.per.connection <= 5`, it also keeps the order. But it does not deduplicate if your application calls `send()` twice.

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

- The group coordinator gives each partition to exactly one member. If you have more consumers than partitions, some consumers sit idle.
- Rebalances happen when members join, leave, or miss deadlines. A member misses a deadline when it sends no heartbeat within `session.timeout.ms` (45 s default), or calls no `poll()` within `max.poll.interval.ms` (5 min default).
- The cooperative sticky assignor moves only the partitions that need to move. It does not revoke everything. Kafka 4.0 also makes the new consumer rebalance protocol generally available (KIP-848, `group.protocol=consumer`). It moves assignment logic to the broker and makes rebalances incremental by default.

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
| At most once | Commit the offset, then process | A crash after the commit loses records |
| **At least once** | Process, then commit | A crash before the commit processes records again |
| Exactly once (Kafka to Kafka) | Idempotent producer + transactions + `isolation.level=read_committed`, with offsets committed inside the transaction | Atomic: output records and consumed offsets commit together |
| "Effectively once" to a DB | At least once + an idempotent consumer | Duplicates arrive, but they have no effect |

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

In Kafka Streams, this is just `processing.guarantee=exactly_once_v2`. The guarantee covers only Kafka state. A side effect inside `process()`, like sending an email, can still happen twice.

## Idempotent consumers in practice

Spring Kafka (Boot 3.x) turns off auto-commit by default. It commits after the listener returns (ack mode `BATCH`). Combine that with an inbox table, written in the same database transaction as the side effect:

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

There are other ways too. You can use natural upserts (`INSERT ... ON CONFLICT (order_id) DO UPDATE ... WHERE version < EXCLUDED.version`). Or you can pass the event id as an idempotency key to a downstream API.

## Poison messages and retries

Some records always fail, for example because of a bad schema or a missing reference. With naive retry, such a record blocks its partition forever. Spring Kafka gives you options:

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

- **Blocking retries** (shown above) keep the order. But they stall the partition during the backoff.
- **Non-blocking retries** (`@RetryableTopic`) move the record to `orders-retry-0`, `-retry-1`, ..., and then `-dlt`. The main partition keeps flowing. You lose strict ordering for that key, so use it only when ordering does not matter for failures.
- Use `ErrorHandlingDeserializer`. Then a corrupt payload goes to the DLT, and the consumer does not crash in a loop.
- Monitor the DLT size, and have a replay tool ready.

## Configuration cheat sheet

| Setting | Recommended | Why |
|---|---|---|
| `acks` | `all` (default since 3.0) | Wait for the ISR |
| `enable.idempotence` | `true` (default since 3.0) | No duplicates from retries |
| `replication.factor` / `min.insync.replicas` | 3 / 2 | Survive the loss of one broker |
| `enable.auto.commit` | `false` (Spring default) | Commit after processing |
| `auto.offset.reset` | `earliest` for new groups that must not miss data | The default is `latest` |
| `max.poll.records` / `max.poll.interval.ms` | Size them so a batch finishes well within the interval | Avoid rebalance loops |
| `isolation.level` | `read_committed` if producers use transactions | Skip aborted records |

## Production story

A billing consumer sometimes took 6 to 8 minutes per batch when a downstream tax API slowed down. That went past `max.poll.interval.ms` (5 minutes). So the group kicked the consumer out and gave its partitions to another instance. That instance processed the same 500 records again, and it also stalled. The result was a rebalance storm, and customers got duplicate invoices. The fixes were `max.poll.records=50`, a 2-second timeout plus a circuit breaker on the tax API, an inbox table for idempotency, and an alert on consumer lag and rebalance rate. Duplicate invoices dropped to zero. In later slowdowns, lag recovered within minutes.

## Common follow-ups

- **"How do you get global ordering?"** Use one partition. That caps throughput at one consumer. Usually you only need per-entity ordering, so key by the entity id.
- **"How do you scale consumers past the partition count?"** Add partitions (this breaks the key mapping). Or process in parallel inside one consumer, keyed by entity (Confluent Parallel Consumer).
- **"What happens if a broker dies with `acks=1`?"** The leader acknowledged before the followers copied the record. If the leader dies, an unclean or even a normal failover can lose the record.
- **"How do you replay?"** Reset the group's offsets (`kafka-consumer-groups --reset-offsets --to-datetime`). This is safe only because the consumers are idempotent.
- **"Schema evolution?"** Use Schema Registry with backward-compatible Avro or Protobuf. Add optional fields, and never reuse a field for a new meaning.

## Pitfalls

- Assuming exactly-once also covers your database writes.
- Committing offsets asynchronously before processing finishes (a manual `ack` in the wrong place).
- Doing slow I/O per record with no timeouts. This breaks the poll interval and causes rebalance storms.
- Sending keyless events for an entity whose ordering matters.
- Unlimited retries on a poison pill, which block a partition.
- `min.insync.replicas=1` with `acks=all`. It silently drops you to single-copy durability.
