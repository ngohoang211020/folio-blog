---
title: RabbitMQ vs Kafka — how do they differ and when would you choose each?
topic: messaging
kind: concept
difficulty: medium
tags: [rabbitmq, kafka, amqp, messaging]
order: 10
spokenAnswer: >-
  RabbitMQ is a message broker with smart routing: producers publish to exchanges, which route to queues by binding rules,
  and once a consumer acknowledges a message it's gone. It's great for task queues, request-reply, per-message routing,
  priorities, and delayed or dead-lettered messages, with low latency at moderate throughput. Kafka is a distributed
  append-only log: messages are retained for a configured time regardless of consumption, consumers track their own
  offsets, and ordering is per partition. That makes it ideal for event streaming, very high throughput, replaying
  history, event sourcing and feeding many independent consumers like analytics or search indexing. My rule: if I need a
  work queue with flexible routing, RabbitMQ; if events are a shared source of truth that many teams consume and replay,
  Kafka.
createdAt: 2026-12-13T00:00:00.000Z
---

| | RabbitMQ | Kafka |
|---|---|---|
| Model | broker: exchanges → queues | distributed commit log: topics → partitions |
| Message after consume | removed (acked) | retained (time/size), re-readable |
| Consumer state | broker tracks acks | consumer tracks offsets |
| Ordering | per queue (with 1 consumer) | per partition (by key) |
| Routing | direct, topic, fanout, headers exchanges | by key → partition; consumers filter |
| Throughput | 10k–100k msg/s per node | millions msg/s (batching, sequential IO) |
| Replay | no (streams plugin: yes) | yes, reset offsets |
| Extras | priorities, TTL, DLX, delayed msgs, RPC | compaction, Kafka Streams, Connect, exactly-once (Kafka-to-Kafka) |
| Typical use | job queues, commands, RPC, routing | event streaming, CDC, analytics, event sourcing |

**Answering well:** both deliver at-least-once in practice → idempotent consumers either way. Mention operational cost: Kafka (KRaft, partitions, rebalancing) vs RabbitMQ (queue mirroring → quorum queues).
