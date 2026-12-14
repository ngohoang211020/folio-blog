---
title: "Application-to-Application Communication (Part 2): RabbitMQ, Kafka & Messaging Channels"
excerpt: "A deep look at RabbitMQ message queues and Apache Kafka event streaming, a fair 10-point comparison, plus WebSockets, SSE, Webhooks, SFTP, and shared database pitfalls."
category: "backend"
tags:
  - rabbitmq
  - kafka
  - messaging
  - event-driven
  - spring-boot
  - websockets
  - webhooks
status: "published"
featured: true
series: "Application-to-Application Communication"
part: 2
createdAt: "2026-12-04T10:00:00.000Z"
updatedAt: "2026-12-04T10:00:00.000Z"
---

> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2 (Current):** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-2-rabbitmq-kafka-messaging`  
**Meta description:** Learn asynchronous messaging in Java Spring Boot. Understand RabbitMQ exchanges and DLQs, Apache Kafka partitions and consumer groups, RabbitMQ vs Kafka trade-offs, WebSockets, SSE, Webhooks, and SFTP.

---

In [Part 1](/posts/application-communication-part-1-rest-grpc-sync-async), we saw how synchronous REST and gRPC calls tie services together. One service's availability and tail latency affect the other. Now think about an e-commerce checkout. Sometimes it does not need the downstream work to finish right away. Sometimes many domains must react to the same business event, each on their own. In these cases, asynchronous messaging becomes essential.

But "use a message queue" is not one single choice. **RabbitMQ** is a smart broker, or message queue. **Apache Kafka** is a distributed, append-only event streaming log. They store and deliver messages in very different ways. In **Part 2**, we take both systems apart. We also look at WebSockets, SSE, Webhooks, SFTP, and the Shared Database anti-pattern.

---

## Chapter 5: Message Queue: RabbitMQ

### How a Message Broker Works

A **message broker** sits between producers and consumers, so they don't depend on each other directly. It accepts messages and routes them into durable buffers. Then it delivers them to workers at a pace they can handle.

In **RabbitMQ** (which usually speaks **AMQP 0-9-1**), producers **never publish directly to a queue**. Instead, they publish to an **Exchange**. The exchange checks its bindings and routing rules. Then it puts copies of the message into one or more **Queues**.

### The 4 RabbitMQ Exchange Types

1. **Direct Exchange**: Routes a message when its `routingKey` matches the binding key **exactly** (for example, `payment.process`). This is ideal for targeted worker queues.
2. **Topic Exchange**: Matches routing keys made of dot-separated words, with wildcards. `*` matches one word. `#` matches zero or more words. Example: `order.#` sends `order.created` and `order.cancelled.eu` to audit queues, while `order.created` also goes to billing.
3. **Fanout Exchange**: Sends every incoming message to **all** bound queues. It ignores the routing key. You can use it to clear local caches across pods or to fan out notifications.
4. **Headers Exchange**: Routes based on AMQP message header attributes (`x-match: all` or `any`), not routing keys. This is useful when you route on several metadata attributes at once.

```mermaid
flowchart LR
    Prod["Order Service (Producer)"] -->|"key: order.created"| Ex["Topic Exchange (orders.exchange)"]
    Ex -->|"binding: order.created"| QPay["Queue: payment.process"]
    Ex -->|"binding: order.*"| QNotif["Queue: notification.email"]
    QPay -->|Deliver| PayWorker["Payment Consumer (Manual ACK)"]
    PayWorker -->|"NACK (requeue=false)"| DLX["Dead-Letter Exchange (orders.dlx)"]
    DLX --> DLQ["Dead-Letter Queue (payment.dlq)"]
```

### Reliability Mechanics: ACKs, Durability, Prefetch & DLQs

- **Durable Queues & Persistent Messages**: If you declare a queue with `durable = true`, its metadata survives broker restarts. If you set the message delivery mode to `PERSISTENT`, the payload is written to disk. In clustered RabbitMQ, pair this with quorum queues. They replicate data with Raft for durability.
- **Manual Acknowledgment (`AckMode.MANUAL`)**: Never use auto-ack for important business work. With manual ack, say a consumer crashes in the middle of processing. RabbitMQ sees the closed channel. It then sends the unacknowledged message to another worker right away.
- **Prefetch (`basicQos`) & Concurrency**: With `prefetch = 10`, RabbitMQ pushes at most 10 unacknowledged messages to one consumer at a time. Without this limit, one fast pod could grab thousands of jobs into RAM while the other pods sit idle.
- **Retry Queues & Dead-Letter Queues (DLQ)**: Sometimes a message fails because of a temporary problem. You can route it through a Dead-Letter Exchange (`x-dead-letter-exchange`) into a TTL wait queue. After a delay (`5s`, `30s`), it goes back for another try. Messages that will never succeed ("poison pills") go to a **DLQ**, where an operator can inspect them.

### Java Spring Boot RabbitMQ Example

#### Topology Configuration

```java
@Configuration
public class RabbitTopologyConfig {

    public static final String ORDERS_EXCHANGE = "orders.topic.exchange";
    public static final String PAYMENT_QUEUE = "payment.process.queue";
    public static final String PAYMENT_DLX = "payment.dlx";
    public static final String PAYMENT_DLQ = "payment.process.dlq";

    @Bean
    public TopicExchange ordersExchange() {
        return ExchangeBuilder.topicExchange(ORDERS_EXCHANGE).durable(true).build();
    }

    @Bean
    public DirectExchange paymentDlx() {
        return ExchangeBuilder.directExchange(PAYMENT_DLX).durable(true).build();
    }

    @Bean
    public Queue paymentQueue() {
        return QueueBuilder.durable(PAYMENT_QUEUE)
                .quorum()
                .deadLetterExchange(PAYMENT_DLX)
                .deadLetterRoutingKey("payment.failed")
                .build();
    }

    @Bean
    public Queue paymentDlq() {
        return QueueBuilder.durable(PAYMENT_DLQ).quorum().build();
    }

    @Bean
    public Binding paymentBinding(Queue paymentQueue, TopicExchange ordersExchange) {
        return BindingBuilder.bind(paymentQueue).to(ordersExchange).with("order.created");
    }

    @Bean
    public Binding dlqBinding(Queue paymentDlq, DirectExchange paymentDlx) {
        return BindingBuilder.bind(paymentDlq).to(paymentDlx).with("payment.failed");
    }
}
```

#### Producer & Manual-Ack Consumer

```java
@Service
public class OrderMessagePublisher {

    private final RabbitTemplate rabbitTemplate;

    public OrderMessagePublisher(RabbitTemplate rabbitTemplate) {
        this.rabbitTemplate = rabbitTemplate;
    }

    public void dispatchOrderCreated(OrderCreatedEvent event) {
        rabbitTemplate.convertAndSend(
                RabbitTopologyConfig.ORDERS_EXCHANGE,
                "order.created",
                event,
                msg -> {
                    msg.getMessageProperties().setDeliveryMode(MessageDeliveryMode.PERSISTENT);
                    msg.getMessageProperties().setMessageId(event.eventId().toString());
                    return msg;
                });
    }
}

@Component
public class PaymentQueueConsumer {

    private final PaymentProcessor paymentProcessor;

    public PaymentQueueConsumer(PaymentProcessor paymentProcessor) {
        this.paymentProcessor = paymentProcessor;
    }

    @RabbitListener(
            queues = RabbitTopologyConfig.PAYMENT_QUEUE,
            ackMode = "MANUAL",
            concurrency = "3-10")
    public void onOrderCreated(
            OrderCreatedEvent event,
            Channel channel,
            @Header(AmqpHeaders.DELIVERY_TAG) long tag) throws IOException {
        try {
            paymentProcessor.charge(event);
            channel.basicAck(tag, false);
        } catch (TransientGatewayException ex) {
            // Requeue or route to delay retry exchange depending on retry header
            channel.basicNack(tag, false, true);
        } catch (InvalidCardException ex) {
            // Non-retryable business failure -> route straight to DLQ
            channel.basicReject(tag, false);
        }
    }
}
```

### Real-World RabbitMQ Scenarios

- **Transactional Emails & PDF Invoices**: Traffic spikes get spread out across background worker pools. Your HTTP APIs don't slow down.
- **Background Jobs & Web Scraping**: Fair dispatch (`prefetch=1`) spreads long-running jobs evenly across workers of different sizes.
- **Command-Style Payment & Fulfillment Tasks**: Complex routing by region, priority queue, or customer tier (`orders.vip.eu`).

---

## Chapter 6: Event Streaming: Apache Kafka

### What Apache Kafka Is

**Apache Kafka** is not a classic queue. A classic queue deletes a message once a consumer acknowledges it. Kafka does not. Kafka is a **distributed, partitioned, append-only commit log**. It is built for durable event streaming at high throughput.

### Core Kafka Architecture

```mermaid
flowchart LR
    Prod["Order Producer (key=customerId)"] --> P0["Topic: orders.events | Partition 0 [0,1,2,3]"]
    Prod --> P1["Topic: orders.events | Partition 1 [0,1,2]"]

    subgraph CG1["Consumer Group: payment-service (Reads all partitions)"]
        C1["Payment Instance 1"]
        C2["Payment Instance 2"]
    end

    subgraph CG2["Consumer Group: analytics-pipeline (Independent offsets)"]
        A1["ClickHouse Ingestor"]
    end

    P0 -->|Offset 3| C1
    P1 -->|Offset 2| C2
    P0 -->|Offset 1| A1
    P1 -->|Offset 0| A1
```

Here are the key building blocks:

- **Brokers & Cluster**: Kafka runs as a cluster of brokers. **KRaft** (Kafka Raft metadata mode) coordinates them. KRaft replaces the old ZooKeeper setup.
- **Topic & Partitions**: A Topic (`orders.events`) is split into $N$ ordered, immutable **Partitions**. Each record gets an **Offset** (`0, 1, 2, ...`) inside its partition. The offset only ever goes up.
- **Partitioning & Message Ordering**: Kafka guarantees **strict FIFO ordering only inside a single partition**. It does not guarantee order across a whole topic. So you pass `orderId` or `customerId` as the record **key**. Kafka hashes the key, so all events for that entity go to the same partition.
- **Consumer Groups**: A consumer group lets many instances read in parallel. The rule is simple: **inside one group, each partition goes to at most one consumer instance**. If you add more consumer instances than partitions, the extra ones sit idle. On the other hand, **different consumer groups** (`payment-service`, `analytics-pipeline`, `audit-log`) each read the exact same stream on their own. They move at their own pace and don't compete.
- **Offsets & Event Replay**: Kafka keeps events on disk based on **retention policies**. For example: 7 days, size limits, or **log compaction**, which keeps the latest state for each key. So after a bug fix, or when you add a new microservice, you can reset offsets. Then you **replay historical events** cleanly.
- **Replication & Durability**: Each partition has one **Leader** and $R-1$ **Followers**. Set `acks=all`, `enable.idempotence=true`, and broker/topic `min.insync.replicas=2` (with replication factor 3). With this setup, committed events survive the crash of a single broker. You lose no data.

### Java Spring Boot Kafka Example

#### Producer (`KafkaTemplate`)

```java
@Service
public class OrderKafkaProducer {

    private final KafkaTemplate<String, OrderCreatedEvent> kafkaTemplate;

    public OrderKafkaProducer(KafkaTemplate<String, OrderCreatedEvent> kafkaTemplate) {
        this.kafkaTemplate = kafkaTemplate;
    }

    public CompletableFuture<SendResult<String, OrderCreatedEvent>> publish(OrderCreatedEvent event) {
        // Key by orderId so all lifecycle events for one order land on the same partition
        return kafkaTemplate.send("orders.events", event.orderId().toString(), event);
    }
}
```

Here are the recommended Spring Boot `application.yml` reliability settings for the producer and consumer:

```yaml
spring:
  kafka:
    bootstrap-servers: kafka-1:9092,kafka-2:9092,kafka-3:9092
    producer:
      acks: all
      retries: 2147483647
      properties:
        enable.idempotence: true
        max.in.flight.requests.per.connection: 5
    consumer:
      group-id: inventory-service
      enable-auto-commit: false
      auto-offset-reset: earliest
    listener:
      ack-mode: manual_immediate
```

#### Consumer (`@KafkaListener` with Manual Offset Commit)

```java
@Component
public class InventoryKafkaConsumer {

    private final InventoryReservationService reservationService;

    public InventoryKafkaConsumer(InventoryReservationService reservationService) {
        this.reservationService = reservationService;
    }

    @KafkaListener(topics = "orders.events", groupId = "inventory-service", concurrency = "3")
    public void onOrderEvent(
            ConsumerRecord<String, OrderCreatedEvent> record,
            Acknowledgment ack) {
        OrderCreatedEvent event = record.value();
        reservationService.reserveItems(event);
        ack.acknowledge();
    }
}
```

### Why Kafka Excels in Specific Workloads

- **High-Throughput Event Streams**: Kafka uses sequential disk I/O, OS page-cache zero-copy (`sendfile`), and producer batching/compression. This lets it scale smoothly to millions of events per second.
- **Multiple Independent Consumers**: You publish `ORDER_CREATED` once. Billing, Inventory, Fraud ML, Search Indexing, and Data Warehouse each read it at their own speed.
- **Real-Time Analytics & Data Pipelines (CDC / Debezium)**: You stream database changelogs into Kafka Streams, Flink, or ClickHouse.
- **Auditability & Replay**: You can rebuild broken read projections. You can also start brand-new services from the stored event history.

---

## Chapter 7: RabbitMQ vs Apache Kafka

Neither RabbitMQ nor Kafka is better in every case. If you treat them as the same, you get fragile systems. For example, you might force Kafka to act like a priority job queue for each message. Or you might force RabbitMQ to store 30 days of analytics logs for replay.

| Dimension | RabbitMQ | Apache Kafka |
| :--- | :--- | :--- |
| **Messaging Model** | Smart broker pushes messages to competing workers | Dumb broker / smart consumer that pulls from an append-only log |
| **Message Storage** | In-memory queues with disk persistence/paging; **deleted on ACK** | Sequential immutable log segments on disk, kept whether read or not |
| **Retention** | Short-lived (until ACKed, TTL expires, or the queue overflows) | Time-based (`7d`), size-based, or key-compacted retention |
| **Consumer Behavior** | Competing consumers share one queue; delivery is tracked per message | Consumer groups own partitions; each group tracks its own offsets |
| **Ordering** | FIFO per queue (breaks when there are many competing consumers or requeues) | Strict FIFO per **partition** (kept across retries if the consumer pauses or routes to a retry topic) |
| **Throughput** | Built for low-latency routing and moderate-to-high task queues | Built for huge sequential throughput with batching & zero-copy |
| **Routing Capabilities** | Rich built-in routing (Direct, Topic wildcards, Fanout, Headers) | Simple topic + partition key routing (filtering happens in consumers/streams) |
| **Retry & Failure Handling** | Built-in NACK/requeue, TTL queues, and DLX/DLQ per message | The consumer must handle retries (local backoff, non-blocking retry topics, DLT) |
| **Event Replay** | Not possible once a message is consumed and ACKed | Built in: reset the consumer group offset to a timestamp or to offset `0` |
| **Operational Complexity** | Easier to run for small-to-medium setups; quorum queues for HA | More ops work from day one: partition planning, rebalance tuning, consumer lag monitoring |

### Practical Recommendations

- **Choose RabbitMQ when** you need any of these: spreading tasks across worker pools, complex routing rules, priority queues, per-message TTL/delays, or request-reply job flows where you can throw messages away once done.
- **Choose Apache Kafka when** you need any of these: sending high volumes of events to many independent services, strict ordering per entity, event replay, stream processing, or CDC data pipelines.
- **Hybrid Pattern**: Many mature Java platforms use both. **Kafka** is the central event backbone (`orders.events`, `payments.events`). **RabbitMQ** runs inside the Notification domain. There it handles fine-grained email/SMS retry backoff and priority queues.

---

## Chapter 8: Other Communication Methods

REST, gRPC, RabbitMQ, and Kafka are not the whole story. Senior backend engineers often work with four more mechanisms. Each one has clear strengths and real pitfalls.

### 1. WebSocket

- **How it works**: It starts as an HTTP `Upgrade: websocket` handshake. Then it turns into a long-lived, full-duplex TCP connection. Both client and server can push frames at any time.
- **Use cases**: Live chat, shared whiteboards, multiplayer game state, two-way trading terminals.
- **Limitations**: The connections hold state, so horizontal scaling gets harder. You need sticky sessions or a Redis/RabbitMQ STOMP pub-sub backplane across pods. It is also harder to cache or load balance behind standard L7 REST proxies.

### 2. Server-Sent Events (SSE)

- **How it works**: It is a normal HTTP response (`Content-Type: text/event-stream`) that stays open. The server pushes UTF-8 text events to the client, in one direction. The browser's `EventSource` reconnects automatically and can resume with `Last-Event-ID`.
- **Spring Boot example (`SseEmitter` / WebFlux `Flux<ServerSentEvent>`)**:

```java
@GetMapping(value = "/api/v1/orders/{orderId}/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
public Flux<ServerSentEvent<OrderStatusUpdate>> streamOrderStatus(@PathVariable UUID orderId) {
    return orderStatusStream.subscribe(orderId)
            .map(update -> ServerSentEvent.builder(update)
                    .id(update.eventId().toString())
                    .event("order-status")
                    .build());
}
```

- **Use cases**: Order tracking timelines, LLM token streaming, live operations dashboards.
- **Limitations**: One direction only (server to client). HTTP/1.1 limits how many connections a browser opens per origin (6 tabs). HTTP/2 makes this much less of a problem.

### 3. Webhooks (HTTP Callbacks)

- **How it works**: You don't poll Stripe or GitHub. Instead, you register an HTTPS callback URL. When an event happens, the third party sends a `POST` request to your endpoint.
- **Production requirements**:
  - Check the cryptographic **HMAC-SHA256 signature** (`Stripe-Signature`) before you trust the payload. Use a constant-time comparison.
  - Check that the timestamp is within the allowed window. This blocks replay attacks.
  - Put the raw, verified payload into RabbitMQ/Kafka and return `200 OK` fast. Slow webhook handlers make the sender retry, and you get duplicate deliveries.

### 4. SFTP / Batch File Transfer

- **How it works**: Systems exchange CSV, XML (ISO 20022), or JSON batch files on a schedule. They use the SSH File Transfer Protocol.
- **Use cases**: End-of-day bank settlements, clearinghouse reconciliation, ERP/legacy partner feeds.
- **Limitations**: High latency (minutes to 24 hours). Schema parsing breaks easily. You might read a file that is only half written (so write to `.tmp`, then do an atomic `rename`). And without file checksum tracking, you risk loading the same batch twice.

### 5. Shared Database (The Distributed Monolith Trap)

- **What it is**: Two or more services read and write directly to the same SQL tables.
- **Why it is an anti-pattern**:
  - **Schema coupling**: You change one column in `orders`, and Deployment B suddenly breaks.
  - **Hidden invariant leaks**: Another app skips the Order Service APIs and changes the status directly. No domain validation runs, and no domain events go out.
  - **Lock & pool contention**: Heavy analytics queries from Service B use up connection pools and take row locks. This hurts Service A's checkout SLA.
- **Exception**: It is only OK for a short time, as a migration seam (Strangler Fig). Even then, use strict read-only database views and have a clear plan to remove it.

---

## Frequently Asked Questions (Part 2)

**Why does RabbitMQ use Exchanges instead of publishing directly to Queues?**  
The extra layer protects producers from topology changes. Order Service only knows about `orders.topic.exchange`. Later, you can bind a Fraud queue or an Audit queue to that exchange. You don't change a single line of Order Service code.

**If I need strict ordering across 10,000 orders/sec in Kafka, how many partitions should I create?**  
Kafka keeps strict order *per partition*, not across all partitions. If you partition by `orderId` or `customerId`, all events for the same order arrive in order. At the same time, dozens of partitions can scale out across consumer instances.

**When is SSE better than WebSocket?**  
When updates only flow from server to client (live dashboards, AI response streaming, order status updates). SSE runs over plain HTTP. It works well through corporate proxies and CDNs. And it reconnects automatically.

---

## Part 2 Key Decisions & Next Step

- Use **RabbitMQ** for routed task queues, balancing load across workers, delays, and jobs you can throw away when done. Use **Apache Kafka** for durable event streams that many consumers read and can replay, and for high-throughput pipelines.
- Use **SSE** for server-push feeds and **WebSockets** for two-way real-time interaction. Use **Webhooks** for callbacks from external partners and **SFTP** for legacy financial batches. Avoid **Shared Databases** across service boundaries.
- **Next in Part 3:** How do you make communication truly reliable when you face crashes, duplicates, and network partitions? Read [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs).
