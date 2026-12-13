---
title: SQS vs SNS vs EventBridge vs Kinesis vs MSK — how do you choose?
topic: aws
kind: concept
difficulty: medium
tags: [aws, messaging, sqs, kafka]
order: 20
spokenAnswer: >-
  SQS is a queue for decoupling work between a producer and competing consumers: at-least-once, scales without
  management, with FIFO queues when I need ordering per message group and deduplication. SNS is pub-sub fan-out: one
  message pushed to many subscribers, often SNS to several SQS queues so each consumer has its own buffer. EventBridge is
  an event bus with content-based routing rules, schema registry and SaaS integrations, good for event-driven
  integration with lower throughput. Kinesis Data Streams and MSK, managed Kafka, are ordered, replayable logs with
  partitions, for high-throughput streaming, event sourcing, or when multiple consumers need to re-read history. My rule:
  task queue, SQS; fan-out, SNS plus SQS; routing between domains, EventBridge; streaming and replay, Kafka or Kinesis.
createdAt: 2026-12-13T00:00:00.000Z
---

| Service | Model | Ordering | Replay | Typical use |
|---|---|---|---|---|
| **SQS** Standard / FIFO | queue, pull, competing consumers | FIFO per group | no | background jobs, buffering |
| **SNS** | pub/sub push | FIFO topics | no | fan-out to SQS/Lambda/HTTP/email |
| **EventBridge** | event bus + rules | no | archive & replay | cross-domain integration, SaaS events |
| **Kinesis** | partitioned log | per shard | yes (retention) | clickstream, analytics |
| **MSK** (Kafka) | partitioned log | per partition | yes | event streaming, Kafka ecosystem |

## SQS details worth knowing
- Visibility timeout > processing time; DLQ after `maxReceiveCount`.
- Long polling (`WaitTimeSeconds=20`) to reduce cost.
- Message size 256 KB → store payload in S3 (claim-check pattern).
- Consumers must be idempotent (at-least-once).
