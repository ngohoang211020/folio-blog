---
title: SQS vs SNS vs EventBridge vs Kinesis vs MSK — how do you choose?
topic: aws
kind: concept
difficulty: medium
tags: [aws, messaging, sqs, sns, eventbridge, kinesis, kafka, msk]
order: 20
spokenAnswer: >-
  I group them by model. SQS is a queue: producers drop tasks, competing consumers pull and delete them, and each message
  is processed by one consumer. It's fully managed, scales without capacity planning, gives at-least-once delivery, and
  FIFO queues add ordering per message group plus deduplication. SNS is push-based pub-sub fan-out: one publish goes to
  many subscribers, and the classic pattern is SNS into several SQS queues so each consumer gets its own buffer, retries
  and dead letter queue. EventBridge is an event bus with content-based routing rules, schema discovery, archive and
  replay, scheduling and native SaaS integrations, so I use it for routing domain events between teams and accounts when
  throughput is moderate. Kinesis Data Streams and MSK, which is managed Kafka, are partitioned, ordered, replayable logs.
  Many consumer groups can read the same data independently and rewind, which is what I need for high-throughput
  streaming, event sourcing or analytics pipelines. Between those two, Kinesis is simpler and AWS-native, MSK gives me
  the Kafka ecosystem like Kafka Streams and Connect. My rule of thumb: a task to do, SQS; one event many listeners, SNS
  plus SQS; routing across domains, EventBridge; a stream to replay, Kafka or Kinesis.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| Need | Choose |
|---|---|
| Work queue, decouple producer and worker, absorb spikes | **SQS** (FIFO if ordering/dedupe per key) |
| Fan-out one message to many independent consumers | **SNS → SQS** per consumer |
| Route events by content across services, accounts, SaaS | **EventBridge** |
| High-throughput ordered stream with replay, AWS-native | **Kinesis Data Streams** |
| Kafka semantics and ecosystem (Streams, Connect, Schema Registry) | **MSK** (provisioned or serverless) |

The core distinction is **queue (message consumed and deleted) vs log (message retained, consumers track offsets)**, and **push vs pull**.

## Mental model

```mermaid
flowchart LR
  subgraph Queue["Queue: SQS"]
    P1[Producer] --> Q[[queue]] --> C1[Worker 1]
    Q --> C2[Worker 2]
  end
  subgraph FanOut["Pub/sub: SNS + SQS"]
    P2[Producer] --> T((SNS topic))
    T --> QA[[billing queue]] --> BA[Billing]
    T --> QB[[email queue]] --> BB[Email]
  end
  subgraph Bus["Event bus: EventBridge"]
    P3[Producer] --> EB{{bus + rules}}
    EB -->|"source=orders, detail.total > 1000"| FR[Fraud Lambda]
    EB -->|"detail-type=OrderShipped"| SF[Step Functions]
  end
  subgraph Log["Log: Kinesis / Kafka"]
    P4[Producer] --> S[("partitioned log, retained")]
    S --> G1["Consumer group A (offsets)"]
    S --> G2["Consumer group B (replays from yesterday)"]
  end
```

## Service by service

### SQS

- **Standard**: practically unlimited throughput, at-least-once, best-effort ordering (duplicates and reordering possible).
- **FIFO**: ordering within a `MessageGroupId`, deduplication within a 5-minute window (`MessageDeduplicationId` or content-based); throughput limits per queue are lower (high-throughput mode raises them substantially). Parallelism = number of active message groups.
- **Visibility timeout** (default 30 s, max 12 h): received messages are hidden; if not deleted in time they reappear. Set it above worst-case processing time, or extend it while processing.
- **Retention**: default 4 days, up to 14 days. **Message size**: up to 1 MiB (raised from the long-standing 256 KB in 2025), larger via the S3 claim-check pattern (the Extended Client Library).
- **DLQ** via redrive policy after `maxReceiveCount`; **redrive** back to the source queue after fixing the bug.
- **Long polling** (`WaitTimeSeconds=20`) cuts empty receives and cost.
- **Delay queues** / per-message delay up to 15 minutes.

### SNS

- Push to SQS, Lambda, HTTP(S), email, SMS, mobile push, Firehose.
- **Subscription filter policies** on message attributes or body, so each queue gets only relevant messages.
- **FIFO topics** (only to FIFO SQS queues) for ordered fan-out.
- No storage: if a subscriber is unavailable, SNS retries per its delivery policy; that's why SQS behind SNS is the durable pattern.

### EventBridge

- Event buses (default, custom, partner/SaaS), **rules** with rich content-based patterns (prefix, numeric ranges, exists, anything-but).
- Targets: Lambda, SQS, SNS, Step Functions, API destinations (HTTP with auth), other buses, cross-account and cross-region.
- **Archive and replay**, **schema registry** with discovery and code bindings, **Pipes** (point-to-point source → filter → enrich → target), **Scheduler** for millions of one-off or cron schedules.
- Latency is typically higher than SQS/SNS (tens to hundreds of ms) and per-account throughput quotas apply; not for very high-volume streams.

### Kinesis Data Streams

- **Shards**: each shard accepts about 1 MB/s or 1,000 records/s writes and serves 2 MB/s reads (shared across consumers unless using **enhanced fan-out**, which gives each consumer its own 2 MB/s per shard).
- Ordering per partition key (within a shard). Retention 24 hours default, up to 365 days.
- On-demand mode autoscales capacity; provisioned mode for predictable cost.
- Consumers: KCL (uses DynamoDB for leases/checkpoints), Lambda, Firehose, Managed Flink.

### MSK (managed Kafka)

- Real Apache Kafka: topics, partitions, consumer groups, offsets, compaction, transactions, exactly-once processing in Kafka Streams.
- **Provisioned** (you pick broker types, storage, tiered storage) or **MSK Serverless** (capacity managed, with some config limits). **MSK Connect** for Kafka Connect (Debezium CDC, S3 sinks).
- Retention as long as you want (tiered storage makes long retention cheap).
- More knobs and more responsibility than Kinesis (partition counts, client configs, upgrades).

## Comparison table

| | SQS | SNS | EventBridge | Kinesis | MSK |
|---|---|---|---|---|---|
| Model | queue, pull | pub/sub, push | event bus, push | log, pull | log, pull |
| Consumers per message | one | all subscribers | all matching rules | all consumer apps | all consumer groups |
| Ordering | FIFO per group | FIFO topics | none | per shard / key | per partition |
| Replay | no (redrive DLQ only) | no | archive + replay | yes, within retention | yes, within retention |
| Throughput | very high | very high | moderate (quotas) | per shard, scale by shards | per broker/partition, very high |
| Routing/filtering | none | attribute/body filters | rich rules | consumer-side | consumer-side |
| Ops burden | none | none | none | low | medium |
| Typical latency | ms | ms | tens-hundreds ms | ~70-200 ms (lower with EFO) | single-digit ms possible |

## Java example: SQS consumer with Spring Cloud AWS

```java
@Component
class ShipmentListener {
    private final ShipmentService service;
    ShipmentListener(ShipmentService service) { this.service = service; }

    // Spring Cloud AWS 3.x: long polling, concurrency and acknowledgement handled by the container
    @SqsListener(value = "shipments-queue", maxConcurrentMessages = "20", maxMessagesPerPoll = "10")
    void onMessage(ShipmentRequested msg, @Header("MessageGroupId") Optional<String> group) {
        // At-least-once delivery: make processing idempotent (conditional insert keyed by msg.eventId())
        service.handle(msg);
        // returning normally acknowledges (deletes) the message; throwing leaves it to reappear after visibility timeout
    }
}
```

```java
// Fan-out publish with SNS; subscribers' queues apply filter policies on "eventType"
snsClient.publish(PublishRequest.builder()
        .topicArn(ordersTopicArn)
        .message(json.writeValueAsString(event))
        .messageAttributes(Map.of("eventType", MessageAttributeValue.builder()
                .dataType("String").stringValue("OrderShipped").build()))
        .build());
```

## Deep dives

### Delivery semantics and idempotency

All of these are **at-least-once** in practice. SQS FIFO deduplicates within 5 minutes on the producer side; Kafka offers idempotent producers and transactions within Kafka. None of them makes your database side effect exactly-once, so consumers store processed IDs or use conditional writes.

### Ordering vs parallelism

Ordering is always scoped: SQS FIFO per message group, Kinesis per shard, Kafka per partition. Choose the key (e.g. `orderId`) so related events stay ordered while unrelated ones run in parallel. A poison message in an ordered group blocks that group until it's moved to a DLQ.

### Combining services

- **Outbox → Kafka/MSK** for domain events, **EventBridge** for cross-team routing, **SQS** per consuming service.
- **EventBridge Pipes** from DynamoDB Streams or SQS to targets with filtering and enrichment, without glue Lambdas.
- **SNS + SQS** is still the cheapest, simplest fan-out with independent retries per consumer.

## Production story

An order platform used one SQS queue with three different services polling it, expecting each to see every message. Each message went to only one of them, so roughly two-thirds of emails and invoices silently never happened. Switching to SNS with one SQS queue per service (plus a DLQ each) fixed the fan-out. Later, analytics needed to reprocess six months of order events after a bug; SNS/SQS can't replay, so domain events moved to MSK with long retention via tiered storage, while SQS stayed for work queues. The lesson: queues are for work, logs are for history.

## Common follow-ups

- **"SQS vs Kafka for a work queue?"** SQS: per-message ack, visibility timeout, DLQ, no partitions to manage. Kafka: per-partition offsets, a slow message blocks its partition, but you get replay and very high throughput.
- **"Kinesis vs MSK?"** Kinesis if you want minimal ops and AWS integrations; MSK if you need Kafka APIs, Kafka Streams, Connect, compaction, or portability.
- **"How do you handle large payloads?"** Claim-check: store in S3, send a pointer.
- **"How do you scale SQS consumers?"** Autoscale on `ApproximateNumberOfMessagesVisible` and age of oldest message; Lambda event source mappings scale automatically.

## Pitfalls

- Visibility timeout shorter than processing time, causing duplicate processing.
- Expecting SQS to broadcast to multiple consumers.
- Using EventBridge for very high-volume telemetry and hitting quotas and costs.
- One FIFO message group for everything, which serializes the whole system.
- Non-idempotent consumers on at-least-once infrastructure.
- No DLQ, or a DLQ nobody alerts on.
