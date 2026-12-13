---
title: RabbitMQ vs Kafka — how do they differ and when would you choose each?
topic: messaging
kind: concept
difficulty: medium
tags: [rabbitmq, kafka, amqp, messaging, event-streaming, architecture]
order: 10
spokenAnswer: >-
  The core difference is the storage model. RabbitMQ is a message broker with smart routing. Producers publish to
  exchanges, bindings route copies into queues, the broker pushes messages to consumers and tracks acknowledgements, and
  once a message is acked it is gone. That makes it great for work queues, commands, request reply, per message routing,
  priorities, TTLs and dead lettering, with low latency at moderate throughput. Kafka is a distributed append only log.
  Topics are split into partitions, records are retained for a configured time or size no matter who read them,
  consumers pull and track their own offsets, and ordering is guaranteed per partition, so per key. Because it batches
  and writes sequentially it handles very high throughput, and because data is retained, many independent consumer
  groups can read the same events and replay history. So I pick RabbitMQ when I need a task queue with flexible routing,
  per message retries and quick setup. I pick Kafka when events are a shared source of truth that several teams
  consume, when I need replay, CDC, or stream processing, or when the volume is high. In both cases delivery is at least
  once in practice, so consumers must be idempotent regardless of which one I choose.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **RabbitMQ: smart broker, simple consumers.** The broker routes, tracks per-message state (ready, unacked), redelivers, dead-letters and deletes. Think *queue of work items*.
- **Kafka: simple broker, smart consumers.** The broker appends records to partitioned logs and serves byte ranges; consumers decide where to read from. Think *durable, replayable stream of facts*.
- Choose by **semantics first** (task queue vs event log), then by throughput, ecosystem and operational skills. Throughput alone is rarely the deciding factor below ~50k msg/s.

## Side-by-side

| | RabbitMQ (4.x) | Kafka (3.x / 4.x) |
|---|---|---|
| Model | exchanges → bindings → queues | topics → partitions (append-only logs) |
| Delivery | push to consumers, bounded by prefetch | consumers pull batches |
| After consumption | message deleted on ack | retained by time/size, or compacted by key |
| Consumer state | broker tracks per-message acks | consumer group commits offsets per partition |
| Ordering | FIFO per queue, broken by competing consumers or requeue | per partition, so per key |
| Scaling consumers | add consumers to a queue (competing consumers) | at most one consumer per partition per group |
| Routing | rich: direct, topic, fanout, headers, alternate exchanges | key → partition; consumers filter |
| Per-message features | TTL, priorities, DLX, delayed retries, delivery limits | none per message; retries via retry topics |
| Replay | no for queues; yes with Streams | yes, reset offsets or seek by timestamp |
| Throughput (rough) | tens of thousands msg/s per queue, more with many queues | hundreds of thousands to millions msg/s per cluster |
| Replication | quorum queues (Raft) | partition replicas, ISR, `acks=all` + `min.insync.replicas` |
| Coordination | built-in clustering | KRaft (ZooKeeper removed in Kafka 4.0) |
| Ecosystem | AMQP 0-9-1, AMQP 1.0, MQTT, STOMP | Connect, Streams, Schema Registry, ksqlDB, Debezium |
| Exactly-once | no | transactions for consume-transform-produce within Kafka |

## Why Kafka is fast and replayable

- **Sequential I/O.** Each partition is a set of segment files; producers append, consumers read sequentially. Disks and the OS page cache love that.
- **Batching and compression** on the producer (`linger.ms`, `batch.size`, zstd/lz4) amortize network and disk costs.
- **Zero-copy** reads (`sendfile`) move bytes from page cache to socket for plaintext traffic.
- **No per-message bookkeeping.** The broker does not track who read what; a consumer group's position is just an offset per partition stored in `__consumer_offsets`.
- **Retention is independent of consumption**, so a new consumer group (say, a fraud model) can start from the beginning of the topic months later.

The flip side: per-message operations are awkward. You cannot "delay this one message 30 seconds" or "retry only this record" without building retry topics, and a slow record blocks its partition (head-of-line blocking). Kafka 4.0 introduced **share groups** (KIP-932, early access) that give queue-like semantics with per-record acks, narrowing the gap, but they are newer and less battle-tested.

## Why RabbitMQ is good at work queues

- The broker **pushes** each message to one of many competing consumers and load-balances via prefetch.
- Each message is individually acked, rejected, requeued or dead-lettered, so one poison message does not block others.
- Routing is declarative: one publish can land in several queues based on patterns, with no consumer-side filtering.
- Latency at modest load is very low (sub-millisecond to a few ms).

The flip side: long queues are expensive, there is no replay of consumed messages (except with Streams), and fan-out to many consumers means one queue copy per consumer.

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
| Background jobs, email sending, image processing | RabbitMQ |
| Request/reply, RPC-ish commands | RabbitMQ |
| Complex routing by attributes, priorities, per-message TTL | RabbitMQ |
| Many independent teams consume the same events | Kafka |
| Replay, backfill, reprocessing after a bug fix | Kafka (or RabbitMQ Streams) |
| CDC with Debezium, data platform integration | Kafka |
| Stream processing, joins, windows | Kafka (Streams, Flink) |
| Strict per-entity ordering at scale | Kafka (partition by key) |
| Small team, low volume, need it running today | RabbitMQ, or a managed service of either |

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

A logistics company started with RabbitMQ for everything. It worked well for job dispatch, but as more teams wanted shipment events (billing, ETA prediction, customer notifications, the data lake), each one needed its own queue bound to the exchange, and any team that joined late had no history. When a bug corrupted ETA predictions, there was no way to reprocess the last week. They moved domain events to Kafka (keyed by shipment id, 7-day retention, compacted "latest state" topic for new consumers) and kept RabbitMQ for driver task dispatch, where per-message retries, priorities and fair dispatch mattered more. Running both is common and perfectly reasonable when each is used for what it is good at.

## Common follow-ups

- **Can Kafka do priorities or delayed messages?** Not natively. You emulate with separate topics per priority or retry topics with back-off (Spring Kafka `@RetryableTopic`).
- **How do you scale consumers in Kafka beyond partitions?** You cannot within one group (until share groups); plan partitions up front, or process in parallel within a consumer while preserving per-key order (e.g. Confluent Parallel Consumer).
- **Which one loses fewer messages?** Both are durable when configured right: Kafka with `acks=all`, `min.insync.replicas=2`, replication factor 3; RabbitMQ with quorum queues, persistent messages and publisher confirms. Misconfiguration loses messages in either.
- **Exactly-once?** Kafka transactions give exactly-once for Kafka-to-Kafka pipelines. Any external side effect still needs idempotency.
- **What about Pulsar, NATS, SQS?** Pulsar mixes both models; SQS/SNS are managed queue and fan-out; NATS JetStream is lightweight streaming. Same decision axes apply.

## Pitfalls

- Choosing Kafka for a simple job queue and then building retries, delays and DLQs by hand.
- Choosing RabbitMQ as an event store and discovering there is no replay.
- Too few Kafka partitions, capping consumer parallelism forever (increasing them later changes key-to-partition mapping).
- Assuming ordering in RabbitMQ with multiple consumers.
- Forgetting idempotency because "the broker guarantees delivery".
- Comparing benchmark numbers without matching durability settings.
