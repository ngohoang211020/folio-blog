---
title: SQS vs SNS vs EventBridge vs Kinesis vs MSK — how do you choose?
topic: aws
kind: concept
difficulty: medium
tags: [aws, messaging, sqs, sns, eventbridge, kinesis, kafka, msk]
order: 20
spokenAnswer: >-
  I group them by model. SQS is a queue. Producers drop tasks into it. Competing consumers pull and delete them, and
  each message is processed by one consumer. It is fully managed and scales without capacity planning. It gives at
  least once delivery, and FIFO queues add ordering per message group plus deduplication. SNS is push based pub sub fan
  out. One publish goes to many subscribers. The classic pattern is SNS into several SQS queues. That way each consumer
  gets its own buffer, retries, and dead letter queue. EventBridge is an event bus with content based routing rules. It
  has schema discovery, archive and replay, scheduling, and native SaaS integrations. So I use it to route domain
  events between teams and accounts when throughput is moderate. Kinesis Data Streams and MSK, which is managed Kafka,
  are partitioned, ordered logs that you can replay. Many consumer groups can read the same data on their own and
  rewind. That is what I need for high throughput streaming, event sourcing, or analytics pipelines. Between those two,
  Kinesis is simpler and native to AWS. MSK gives me the Kafka ecosystem, like Kafka Streams and Connect. My rule of
  thumb is this. A task to do, SQS. One event with many listeners, SNS plus SQS. Routing across domains, EventBridge. A
  stream to replay, Kafka or Kinesis.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| Need | Choose |
|---|---|
| A work queue that decouples producer and worker and absorbs spikes | **SQS** (FIFO if you need ordering or dedupe per key) |
| Fan out one message to many independent consumers | **SNS → SQS** per consumer |
| Route events by content across services, accounts, and SaaS | **EventBridge** |
| A high-throughput ordered stream with replay, native to AWS | **Kinesis Data Streams** |
| Kafka semantics and ecosystem (Streams, Connect, Schema Registry) | **MSK** (provisioned or serverless) |

The core difference is **queue vs log**. In a queue, a message is consumed and deleted. In a log, the message stays, and consumers track offsets. The second difference is **push vs pull**.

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

- **Standard**: practically unlimited throughput, at-least-once delivery, and best-effort ordering. Duplicates and reordering can happen.
- **FIFO**: ordering inside a `MessageGroupId`, and deduplication within a 5-minute window (`MessageDeduplicationId` or based on content). Throughput limits per queue are lower, though high-throughput mode raises them a lot. Your parallelism equals the number of active message groups.
- **Visibility timeout** (default 30 s, max 12 h): received messages are hidden. If you don't delete them in time, they come back. Set it above your worst-case processing time, or extend it while you process.
- **Retention**: 4 days by default, up to 14 days. **Message size**: up to 1 MiB (raised in 2025 from the long-standing 256 KB). For larger ones, use the S3 claim-check pattern (the Extended Client Library).
- **DLQ** through a redrive policy after `maxReceiveCount`. After you fix the bug, **redrive** messages back to the source queue.
- **Long polling** (`WaitTimeSeconds=20`) cuts empty receives and cost.
- **Delay queues** and per-message delay, up to 15 minutes.

### SNS

- Pushes to SQS, Lambda, HTTP(S), email, SMS, mobile push, and Firehose.
- **Subscription filter policies** on message attributes or body, so each queue gets only the messages it cares about.
- **FIFO topics** (only to FIFO SQS queues) for ordered fan-out.
- No storage. If a subscriber is down, SNS retries according to its delivery policy. That's why SQS behind SNS is the durable pattern.

### EventBridge

- Event buses (default, custom, partner/SaaS) and **rules** with rich content-based patterns (prefix, numeric ranges, exists, anything-but).
- Targets: Lambda, SQS, SNS, Step Functions, API destinations (HTTP with auth), and other buses, including cross-account and cross-region.
- You also get **archive and replay**, a **schema registry** with discovery and code bindings, **Pipes** (point-to-point: source, filter, enrich, target), and a **Scheduler** for millions of one-off or cron schedules.
- Latency is usually higher than SQS/SNS (tens to hundreds of ms), and throughput quotas per account apply. It is not for very high-volume streams.

### Kinesis Data Streams

- **Shards**: each shard takes about 1 MB/s or 1,000 records/s of writes and serves 2 MB/s of reads. Consumers share those reads, unless you use **enhanced fan-out**, which gives each consumer its own 2 MB/s per shard.
- Ordering is per partition key (within a shard). Retention is 24 hours by default, up to 365 days.
- On-demand mode scales capacity automatically. Provisioned mode gives predictable cost.
- Consumers: KCL (it uses DynamoDB for leases and checkpoints), Lambda, Firehose, Managed Flink.

### MSK (managed Kafka)

- Real Apache Kafka: topics, partitions, consumer groups, offsets, compaction, transactions, and exactly-once processing in Kafka Streams.
- **Provisioned** (you pick broker types, storage, tiered storage) or **MSK Serverless** (AWS manages capacity, with some config limits). **MSK Connect** runs Kafka Connect (Debezium CDC, S3 sinks).
- Retention as long as you want. Tiered storage makes long retention cheap.
- More knobs and more responsibility than Kinesis (partition counts, client configs, upgrades).

## Comparison table

| | SQS | SNS | EventBridge | Kinesis | MSK |
|---|---|---|---|---|---|
| Model | queue, pull | pub/sub, push | event bus, push | log, pull | log, pull |
| Consumers per message | one | all subscribers | all matching rules | all consumer apps | all consumer groups |
| Ordering | FIFO per group | FIFO topics | none | per shard / key | per partition |
| Replay | no (only DLQ redrive) | no | archive + replay | yes, within retention | yes, within retention |
| Throughput | very high | very high | moderate (quotas) | per shard, scale by adding shards | per broker/partition, very high |
| Routing/filtering | none | attribute/body filters | rich rules | on the consumer side | on the consumer side |
| Ops burden | none | none | none | low | medium |
| Typical latency | ms | ms | tens to hundreds of ms | ~70-200 ms (lower with EFO) | single-digit ms possible |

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

In practice, all of these are **at-least-once**. SQS FIFO deduplicates within 5 minutes on the producer side. Kafka offers idempotent producers and transactions inside Kafka. But none of them makes your database side effect exactly-once. So consumers store processed IDs or use conditional writes.

### Ordering vs parallelism

Ordering always has a scope. SQS FIFO orders per message group, Kinesis per shard, and Kafka per partition. Choose the key (for example, `orderId`) so related events stay in order while unrelated ones run in parallel. A poison message in an ordered group blocks that group until you move it to a DLQ.

### Combining services

- **Outbox to Kafka/MSK** for domain events, **EventBridge** for routing across teams, and **SQS** for each consuming service.
- **EventBridge Pipes** from DynamoDB Streams or SQS to targets, with filtering and enrichment, and no glue Lambdas.
- **SNS + SQS** is still the cheapest and simplest fan-out, with separate retries for each consumer.

## Production story

An order platform had one SQS queue with three different services polling it. The team expected each service to see every message. But each message went to only one of them. So about two-thirds of emails and invoices silently never happened. Switching to SNS with one SQS queue per service (plus a DLQ for each) fixed the fan-out. Later, analytics needed to reprocess six months of order events after a bug. SNS/SQS can't replay. So domain events moved to MSK, with long retention through tiered storage, and SQS stayed for work queues. The lesson: queues are for work, and logs are for history.

## Common follow-ups

- **"SQS vs Kafka for a work queue?"** SQS gives you an ack per message, a visibility timeout, a DLQ, and no partitions to manage. Kafka uses offsets per partition, and a slow message blocks its partition. But you get replay and very high throughput.
- **"Kinesis vs MSK?"** Kinesis if you want minimal ops and AWS integrations. MSK if you need Kafka APIs, Kafka Streams, Connect, compaction, or portability.
- **"How do you handle large payloads?"** Claim-check: store the payload in S3 and send a pointer.
- **"How do you scale SQS consumers?"** Autoscale on `ApproximateNumberOfMessagesVisible` and on the age of the oldest message. Lambda event source mappings scale automatically.

## Pitfalls

- A visibility timeout shorter than the processing time, which causes duplicate processing.
- Expecting SQS to broadcast to many consumers.
- Using EventBridge for very high-volume telemetry and running into quotas and costs.
- One FIFO message group for everything, which makes the whole system run one message at a time.
- Consumers that are not idempotent, on infrastructure that delivers at least once.
- No DLQ, or a DLQ that nobody alerts on.
