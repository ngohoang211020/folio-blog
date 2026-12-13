---
title: Explain Kafka delivery semantics, consumer groups and how you avoid duplicate processing.
topic: microservices
kind: concept
difficulty: hard
tags: [kafka, messaging, idempotency]
order: 40
spokenAnswer: >-
  A topic is split into partitions; ordering is guaranteed only within a partition, so I choose the key, like order id,
  to keep related events ordered. In a consumer group each partition is assigned to one consumer, so parallelism is
  bounded by the partition count. Delivery is at least once by default: if a consumer processes a message and crashes
  before committing the offset, it gets reprocessed. At most once happens if you commit before processing. Exactly once
  exists within Kafka using idempotent producers and transactions for read-process-write between topics, but once you
  touch an external database it's back to at least once, so consumers must be idempotent, using a processed-events table
  or upserts. On the producer I set acks all, idempotence enabled, and handle poison messages with a retry topic and a
  dead letter topic so one bad message doesn't block the partition.
createdAt: 2026-12-13T00:00:00.000Z
---

## Core concepts
- **Partition** = unit of ordering and parallelism. Key → partition (murmur2 hash).
- **Consumer group**: each partition → exactly one consumer in the group. Consumers > partitions → idle.
- **Offsets** committed per partition; rebalancing on join/leave (cooperative sticky assignor reduces stop-the-world).

## Semantics

| Mode | How | Risk |
|---|---|---|
| At most once | commit before processing | data loss |
| **At least once** (default practice) | process then commit | duplicates → idempotent consumer |
| Exactly once (Kafka→Kafka) | `enable.idempotence=true` + transactions + `read_committed` | only inside Kafka |

## Producer settings
```properties
acks=all
enable.idempotence=true
max.in.flight.requests.per.connection=5
min.insync.replicas=2   # topic/broker, with replication.factor=3
```

## Consumer practices
- Idempotency: `INSERT … ON CONFLICT DO NOTHING` on event id, or natural upserts.
- Poison pills: Spring Kafka `DefaultErrorHandler` + `DeadLetterPublishingRecoverer`, non-blocking retry topics.
- Lag monitoring (Burrow / consumer lag metrics), scale by partitions.
- Long processing → tune `max.poll.interval.ms` / `max.poll.records` to avoid rebalance loops.
