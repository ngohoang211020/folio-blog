---
title: RabbitMQ vs Kafka — how do they differ and when would you choose each?
topic: messaging
kind: concept
difficulty: medium
tags: [rabbitmq, kafka, amqp, messaging, event-streaming, architecture]
order: 10
spokenAnswer: >-
  The core difference is the storage model. RabbitMQ is a message broker with smart routing. Producers publish to
  exchanges, and bindings route copies into queues. The broker pushes messages to consumers and tracks
  acknowledgements. Once a message is acked, it is gone. That makes it great for work queues, commands, request reply,
  routing per message, priorities, TTLs and dead lettering. It has low latency at moderate throughput. Kafka is a
  distributed append only log. Topics are split into partitions. Records are kept for a set time or size, no matter who
  read them. Consumers pull and track their own offsets. Ordering is guaranteed per partition, so per key. Kafka batches
  and writes sequentially, so it handles very high throughput. And because data is kept, many independent consumer
  groups can read the same events and replay history. So I pick RabbitMQ when I need a task queue with flexible
  routing, retries per message, and a quick setup. I pick Kafka when events are a shared source of truth that several
  teams consume. Also when I need replay, CDC, or stream processing, or when the volume is high. In both cases,
  delivery is at least once in practice. So consumers must be idempotent, whichever one I choose.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **RabbitMQ: a smart broker with simple consumers.** The broker routes messages. It tracks the state of each message (ready, unacked). It redelivers, dead-letters, and deletes. Think of a *queue of work items*.
- **Kafka: a simple broker with smart consumers.** The broker appends records to partitioned logs and serves byte ranges. Consumers decide where to read from. Think of a *durable stream of facts that you can replay*.
- Choose by **semantics first** (task queue vs event log). Then look at throughput, ecosystem, and your team's operating skills. Below about 50k msg/s, throughput alone rarely decides it.

## Side-by-side

| | RabbitMQ (4.x) | Kafka (3.x / 4.x) |
|---|---|---|
| Model | exchanges → bindings → queues | topics → partitions (append-only logs) |
| Delivery | pushes to consumers, limited by prefetch | consumers pull batches |
| After consumption | the message is deleted on ack | kept by time/size, or compacted by key |
| Consumer state | the broker tracks acks for each message | the consumer group commits offsets per partition |
| Ordering | FIFO per queue, broken by competing consumers or requeue | per partition, so per key |
| Scaling consumers | add consumers to a queue (competing consumers) | at most one consumer per partition per group |
| Routing | rich: direct, topic, fanout, headers, alternate exchanges | key → partition; consumers filter |
| Per-message features | TTL, priorities, DLX, delayed retries, delivery limits | none per message; retries through retry topics |
| Replay | no for queues; yes with Streams | yes, reset offsets or seek by timestamp |
| Throughput (rough) | tens of thousands msg/s per queue, more with many queues | hundreds of thousands to millions msg/s per cluster |
| Replication | quorum queues (Raft) | partition replicas, ISR, `acks=all` + `min.insync.replicas` |
| Coordination | built-in clustering | KRaft (ZooKeeper removed in Kafka 4.0) |
| Ecosystem | AMQP 0-9-1, AMQP 1.0, MQTT, STOMP | Connect, Streams, Schema Registry, ksqlDB, Debezium |
| Exactly-once | no | transactions for consume-transform-produce inside Kafka |

## Why Kafka is fast and replayable

- **Sequential I/O.** Each partition is a set of segment files. Producers append, and consumers read in sequence. Disks and the OS page cache love that.
- **Batching and compression** on the producer (`linger.ms`, `batch.size`, zstd/lz4) spread network and disk costs over many records.
- **Zero-copy** reads (`sendfile`) move bytes from the page cache straight to the socket for plaintext traffic.
- **No bookkeeping per message.** The broker does not track who read what. A consumer group's position is just an offset per partition, stored in `__consumer_offsets`.
- **Retention does not depend on consumption.** So a new consumer group (say, a fraud model) can start from the beginning of the topic months later.

The flip side: operations on single messages are awkward. You cannot "delay this one message 30 seconds" or "retry only this record" unless you build retry topics. And a slow record blocks its partition (head-of-line blocking). Kafka 4.0 introduced **share groups** (KIP-932, early access). They give queue-like semantics with acks per record, which narrows the gap. But they are newer and less battle-tested.

## Why RabbitMQ is good at work queues

- The broker **pushes** each message to one of many competing consumers. It balances the load through prefetch.
- Each message is acked, rejected, requeued, or dead-lettered on its own. So one poison message does not block the others.
- Routing is declarative. One publish can land in several queues based on patterns, with no filtering on the consumer side.
- Latency at modest load is very low (under a millisecond to a few ms).

The flip side: long queues are expensive. There is no replay of consumed messages (except with Streams). And fan-out to many consumers means one copy of the queue per consumer.

```mermaid
flowchart TB
  subgraph RabbitMQ
    P1["Producer"] --> EX{{"Exchange"}}
    EX --> QA[("Queue A")]
    EX --> QB[("Queue B")]
    QA --> W1["Worker 1"]
    QA --> W2["Worker 2"]
    QB --> AU["Audit"]
  end
  subgraph Kafka
    P2["Producer"] --> T["Topic orders: P0 P1 P2"]
    T --> G1["Group billing reads offsets"]
    T --> G2["Group search reads offsets"]
    T --> G3["Group analytics replays from 0"]
  end
```

## Code: the same event in both worlds (Spring Boot 3)

```java
// RabbitMQ: route by key; each queue has competing consumers.
@Service
class RabbitPublisher {
    private final RabbitTemplate rabbit;
    RabbitPublisher(RabbitTemplate rabbit) { this.rabbit = rabbit; }

    void orderCreated(OrderCreated e) {
        rabbit.convertAndSend("orders", "order.created." + e.region(), e,
                new CorrelationData(e.id().toString()));   // publisher confirm correlation
    }
}

@RabbitListener(queues = "order-fulfilment", concurrency = "4-16")
void fulfil(OrderCreated e) { fulfilment.start(e); }   // container acks on success

// Kafka: key by orderId so every event of one order stays ordered in one partition.
@Service
class KafkaPublisher {
    private final KafkaTemplate<String, OrderCreated> kafka;
    KafkaPublisher(KafkaTemplate<String, OrderCreated> kafka) { this.kafka = kafka; }

    CompletableFuture<SendResult<String, OrderCreated>> orderCreated(OrderCreated e) {
        return kafka.send("orders", e.id().toString(), e);   // acks=all, idempotence on by default in 3.x clients
    }
}

@KafkaListener(topics = "orders", groupId = "fulfilment", concurrency = "6")  // <= partition count
void fulfil(OrderCreated e) { fulfilment.start(e); }
```

## Decision guide

| Requirement | Lean towards |
|---|---|
| Background jobs, sending email, image processing | RabbitMQ |
| Request/reply, RPC-style commands | RabbitMQ |
| Complex routing by attributes, priorities, TTL per message | RabbitMQ |
| Many independent teams consume the same events | Kafka |
| Replay, backfill, reprocessing after a bug fix | Kafka (or RabbitMQ Streams) |
| CDC with Debezium, data platform integration | Kafka |
| Stream processing, joins, windows | Kafka (Streams, Flink) |
| Strict per-entity ordering at scale | Kafka (partition by key) |
| Small team, low volume, you need it running today | RabbitMQ, or a managed service of either |

```mermaid
flowchart TD
  A["Is the message a command for one worker or a fact for many readers?"] -->|"command, task"| R["RabbitMQ"]
  A -->|"fact, event"| B{"Need replay or many consumer groups?"}
  B -->|"yes"| K["Kafka"]
  B -->|"no"| C{"Volume above tens of thousands per second or CDC?"}
  C -->|"yes"| K
  C -->|"no"| R
```

## Production story

A logistics company started with RabbitMQ for everything. It worked well for job dispatch. But more and more teams wanted shipment events: billing, ETA prediction, customer notifications, the data lake. Each one needed its own queue bound to the exchange. Any team that joined late had no history. Then a bug corrupted ETA predictions, and there was no way to reprocess the last week. So they moved domain events to Kafka. They keyed them by shipment id, kept them for 7 days, and added a compacted "latest state" topic for new consumers. They kept RabbitMQ for dispatching driver tasks. There, retries per message, priorities, and fair dispatch mattered more. Running both is common. It is perfectly reasonable when you use each one for what it is good at.

## Common follow-ups

- **Can Kafka do priorities or delayed messages?** Not natively. You fake it with a separate topic per priority, or with retry topics and back-off (Spring Kafka `@RetryableTopic`).
- **How do you scale Kafka consumers beyond the partition count?** Inside one group, you cannot (until share groups). Plan partitions up front. Or process in parallel inside one consumer while keeping per-key order (for example, Confluent Parallel Consumer).
- **Which one loses fewer messages?** Both are durable when configured right. Kafka needs `acks=all`, `min.insync.replicas=2`, and replication factor 3. RabbitMQ needs quorum queues, persistent messages, and publisher confirms. A bad config loses messages in either one.
- **Exactly-once?** Kafka transactions give exactly-once for Kafka-to-Kafka pipelines. Any side effect outside Kafka still needs idempotency.
- **What about Pulsar, NATS, SQS?** Pulsar mixes both models. SQS/SNS are a managed queue and fan-out. NATS JetStream is lightweight streaming. The same decision axes apply.

## Pitfalls

- Choosing Kafka for a simple job queue, and then building retries, delays, and DLQs by hand.
- Choosing RabbitMQ as an event store, and then finding out there is no replay.
- Too few Kafka partitions, which caps consumer parallelism forever (adding more later changes the key-to-partition mapping).
- Assuming ordering in RabbitMQ with multiple consumers.
- Forgetting idempotency because "the broker guarantees delivery".
- Comparing benchmark numbers without matching durability settings.
