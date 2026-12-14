---
title: "Application-to-Application Communication (Part 4): E-Commerce Architecture & 20 Interview Q&As"
excerpt: "A full Spring Boot e-commerce communication blueprint (API Gateway, Kafka, Redis, Postgres Outbox), failure playbooks, a technology decision matrix, and 20 Senior Java interview Q&As."
category: "system-design"
tags:
  - system-design
  - ecommerce-architecture
  - spring-boot
  - kafka
  - microservices
  - interview-questions
  - java
status: "published"
featured: true
series: "Application-to-Application Communication"
part: 4
createdAt: "2026-12-04T12:00:00.000Z"
updatedAt: "2026-12-04T12:00:00.000Z"
---

> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3:** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4 (Current):** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-4-ecommerce-architecture-interviews`  
**Meta description:** A complete Java Spring Boot microservices architecture example that combines REST, Kafka, PostgreSQL Outbox, and Redis. It includes failure-handling playbooks, a protocol selection matrix, and 20 Senior Backend interview questions.

---

In Parts 1–3, we covered a lot. We looked at synchronous protocols ([REST & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)), asynchronous brokers ([RabbitMQ & Kafka](/posts/application-communication-part-2-rabbitmq-kafka-messaging)), and the basics of reliability ([Idempotency, Outbox & Saga](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)).

In **Part 4**, we bring all of those choices together into one concrete **Spring Boot E-Commerce Architecture**. We walk through 6 real production failure scenarios. Then we share a practical **Decision-Making Matrix**. We finish with **20 Senior Backend Developer Interview Questions & Answers**.

---

## Chapter 11: Real-World E-Commerce Architecture in Java Spring Boot

### System Topology

Each business service owns its own PostgreSQL schema. Each one uses Redis for fast idempotency/status caching and for rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)). The services talk to each other asynchronously over **Apache Kafka**, using the Transactional Outbox pattern.

```mermaid
flowchart TB
    Client["Web / Mobile Client"] -->|HTTPS REST + SSE| GW["API Gateway (Rate Limit + JWT)"]
    GW -->|"Sync REST"| OrderSvc["Order Service (Spring Boot)"]
    GW -->|"Sync gRPC / REST"| InvRead["Inventory Query Cache"]

    OrderSvc -->|ACID TX| OrderDB[("PostgreSQL: orders + outbox")]
    OrderSvc -.->|Idempotency Cache| Redis[("Redis Cluster")]
    OrderDB -->|Debezium / Poller| Kafka[["Apache Kafka Event Bus"]]

    Kafka -->|"orders.events"| PaySvc["Payment Service"]
    Kafka -->|"payments.events"| InvSvc["Inventory Service"]
    Kafka -->|"payments.events"| OrderSvc
    Kafka -->|"orders / payments"| NotifSvc["Notification Service"]

    PaySvc -->|ACID TX| PayDB[("PostgreSQL: payments + processed_events")]
    PaySvc -->|HTTPS + Resilience4j| PSP["External Payment Gateway"]
    InvSvc -->|ACID TX| InvDB[("PostgreSQL: inventory + processed_events")]
    NotifSvc -->|SMTP / Push API| Providers["Email / SMS Providers"]
```

### Complete Order Lifecycle Sequence

1. **The client submits checkout** (`POST /api/v1/orders`) with an `Idempotency-Key`.
2. **Order Service** checks Redis/DB for the idempotency key. It saves `Order(status=PENDING)` + `outbox_events(ORDER_CREATED)` in **one PostgreSQL transaction**. Then it returns `202 Accepted` right away (`{ orderId, status: "PENDING" }`).
3. **Outbox Relay / Debezium** publishes `ORDER_CREATED` to the Kafka topic `orders.events`, keyed by `orderId`.
4. **Payment Service** consumes `ORDER_CREATED` and checks `processed_events`. It authorizes the charge with the external PSP. Resilience4j timeout, retry, and circuit breaker protect this call. Then it saves `Payment` + `outbox_events(PAYMENT_SUCCESS | PAYMENT_FAILED)`.
5. **Inventory Service** consumes `PAYMENT_SUCCESS` and reserves stock (`UPDATE inventory SET available = available - qty WHERE sku = ? AND available >= qty`). It emits `INVENTORY_RESERVED`. If stock runs out, it emits `INVENTORY_DEPLETED` instead, which triggers a Saga refund.
6. **Order Service** consumes `INVENTORY_RESERVED` or `PAYMENT_FAILED`. It sets the final order state (`CONFIRMED` or `CANCELLED`). It also pushes live status updates to the client over **SSE** (`/api/v1/orders/{id}/stream`).
7. **Notification Service** consumes the final events (`CONFIRMED`, `CANCELLED`) on its own. It sends confirmation emails or failure alerts.

```mermaid
sequenceDiagram
    autonumber
    participant C as "Customer"
    participant GW as "API Gateway"
    participant O as "Order Service"
    participant K as "Apache Kafka"
    participant P as "Payment Service"
    participant I as "Inventory Service"
    participant N as "Notification Service"

    C->>GW: "POST /api/v1/orders (Idempotency-Key)"
    GW->>O: "Forward Authenticated Request"
    O->>O: "TX: Save Order PENDING + Outbox ORDER_CREATED"
    O-->>C: "202 Accepted (PENDING)"
    O->>K: "Publish ORDER_CREATED"

    K-->>P: "Deliver ORDER_CREATED"
    P->>P: "TX: Idempotency Check + Charge PSP + Outbox PAYMENT_SUCCESS"
    P->>K: "Publish PAYMENT_SUCCESS"

    K-->>I: "Deliver PAYMENT_SUCCESS"
    I->>I: "TX: Deduct Stock + Outbox INVENTORY_RESERVED"
    I->>K: "Publish INVENTORY_RESERVED"

    K-->>O: "Deliver INVENTORY_RESERVED"
    O->>O: "Update Order -> CONFIRMED"
    K-->>N: "Deliver ORDER_CONFIRMED"
    N->>C: "Send Receipt Email / Push"
```

### Standardized Event Payloads

Every Kafka event carries envelope metadata (`eventId`, `correlationId`, `causationId`, `schemaVersion`, `occurredAt`). This metadata is used for distributed tracing and idempotency:

```json
{
  "eventId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "eventType": "ORDER_CREATED",
  "schemaVersion": 1,
  "correlationId": "trace-9c2d1f8a",
  "causationId": "req-001928",
  "occurredAt": "2026-12-04T12:00:00.120Z",
  "payload": {
    "orderId": "8f14e45f-ea71-4090-9b93-22a1c3f11200",
    "customerId": "cust-48219",
    "currency": "USD",
    "totalAmountCents": 14900,
    "items": [
      { "sku": "MECH-KB-01", "quantity": 1, "unitPriceCents": 14900 }
    ]
  }
}
```

```json
{
  "eventId": "2d931510-d99f-494a-8c67-87feb05e1594",
  "eventType": "PAYMENT_FAILED",
  "schemaVersion": 1,
  "correlationId": "trace-9c2d1f8a",
  "causationId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "occurredAt": "2026-12-04T12:00:01.450Z",
  "payload": {
    "orderId": "8f14e45f-ea71-4090-9b93-22a1c3f11200",
    "reasonCode": "CARD_DECLINED",
    "retryable": false
  }
}
```

### Spring Boot Service Implementation Sketch

```java
@RestController
@RequestMapping("/api/v1/orders")
public class OrderCheckoutController {

    private final OrderCheckoutService checkoutService;

    public OrderCheckoutController(OrderCheckoutService checkoutService) {
        this.checkoutService = checkoutService;
    }

    @PostMapping
    public ResponseEntity<OrderAcceptedResponse> checkout(
            @Valid @RequestBody CheckoutRequest request,
            @RequestHeader("Idempotency-Key") String idempotencyKey) {
        OrderAcceptedResponse response = checkoutService.submitOrder(request, idempotencyKey);
        return ResponseEntity.accepted().body(response);
    }
}

@Service
public class OrderCheckoutService {

    private final StringRedisTemplate redis;
    private final OrderRepository orderRepo;
    private final OutboxRepository outboxRepo;
    private final ObjectMapper mapper;

    public OrderCheckoutService(
            StringRedisTemplate redis,
            OrderRepository orderRepo,
            OutboxRepository outboxRepo,
            ObjectMapper mapper) {
        this.redis = redis;
        this.orderRepo = orderRepo;
        this.outboxRepo = outboxRepo;
        this.mapper = mapper;
    }

    @Transactional
    public OrderAcceptedResponse submitOrder(CheckoutRequest req, String idempotencyKey) {
        String cacheKey = "order:idem:" + idempotencyKey;
        String existingOrderId = redis.opsForValue().get(cacheKey);
        if (existingOrderId != null) {
            return new OrderAcceptedResponse(UUID.fromString(existingOrderId), "PENDING");
        }

        // Enforce DB uniqueness on idempotencyKey too in case Redis key expired or evicted
        Order order = orderRepo.findByIdempotencyKey(idempotencyKey)
                .orElseGet(() -> persistOrderAndOutbox(req, idempotencyKey));

        redis.opsForValue().setIfAbsent(cacheKey, order.getId().toString(), Duration.ofHours(24));
        return new OrderAcceptedResponse(order.getId(), order.getStatus().name());
    }

    private Order persistOrderAndOutbox(CheckoutRequest req, String idempotencyKey) {
        Order saved = orderRepo.save(Order.createPending(req.customerId(), req.items(), idempotencyKey));
        outboxRepo.save(OutboxRecord.forOrderCreated(saved, mapper));
        return saved;
    }
}
```

### Failure-Scenario Playbook

1. **Payment Timeout**: Payment Service sets a strict 3-second HTTP timeout on calls to the external PSP. It also sends `orderId` as the PSP idempotency key. On timeout, it has two options. It can retry once with backoff. Or it can ask the PSP for the status (`GET /charges?idempotency_key=...`) before it decides the payment failed. Either way, it avoids blind double-charges.
2. **Duplicate Events**: Every Kafka consumer runs an atomic `INSERT INTO processed_events ... ON CONFLICT DO NOTHING` inside its `@Transactional` business block. Duplicate deliveries get acknowledged and safely thrown away.
3. **Consumer Failure (Pod Crash Mid-Processing)**: We use `enable-auto-commit: false`, and manual acknowledgment runs *after* the database commit. So a crashing pod never moves the consumer group offset forward. Kafka rebalances that partition to a healthy pod. That pod processes the message again cleanly, thanks to idempotency.
4. **Broker Unavailable**: Order Service still commits customer orders + `outbox_events` rows into PostgreSQL. Checkout stays available. When Kafka comes back, the Outbox Relay/Debezium catches up on its own and drains the backlog.
5. **Database Transaction Failure**: Say `OrderRepository.save()` or `OutboxRepository.save()` fails. The whole `@Transactional` block rolls back. No partial order is stored, and no phantom `ORDER_CREATED` event goes out. The client gets a `5xx` and can safely retry with the same `Idempotency-Key`.
6. **Service Unavailable (e.g., Inventory or Notification Down)**: Kafka keeps events on disk for the retention window (for example, 7 days). Order checkout is not affected (`202 Accepted`). When the down services restart, they catch up on their own from their last committed offset.

---

## Chapter 12: Decision-Making Guide

No single protocol fits every workload. Choose based on these factors: **latency budget**, **coupling tolerance**, **throughput**, **consistency requirements**, **payload contracts**, and how mature your team is at operations (**team operational maturity**).

### Communication Technology Selection Matrix

| Requirement | Recommended Technology | Why It Fits |
| :--- | :--- | :--- |
| Get a customer profile or catalog page | **REST (HTTP + JSON)** | Cacheable (`ETag` / CDN), works natively in browsers, easy to debug |
| Internal microservice RPC with high fan-out and low latency | **gRPC (HTTP/2 + Protobuf)** | Multiplexed binary framing, small payloads, strict `.proto` contracts, deadlines |
| Background email, invoice PDF, or scheduled job | **RabbitMQ** | Balances load across workers (`prefetch`), routing exchanges, TTL retry queues & DLQ |
| High-throughput event streaming, CDC & fan-out to many consumers | **Apache Kafka** | Append-only partitioned log, independent consumer groups, replay, high throughput |
| Real-time two-way chat or live collaboration | **WebSocket** | Full-duplex long-lived socket frames, started with an HTTP Upgrade |
| Live order tracking or AI token streaming from server to client | **Server-Sent Events (SSE)** | One-way push over plain HTTP, with built-in browser `Last-Event-ID` reconnect |
| Third-party payment / SaaS callback (Stripe, GitHub) | **Webhook (HTTPS + HMAC)** | Event-driven external integration with no constant polling |
| End-of-day bank settlement / batch ERP reconciliation | **SFTP + Batch Files** | Standard, audited exchange format (CSV/XML/ISO 20022) that legacy institutions use |

---

## Chapter 13: 20 Senior Backend Developer Interview Questions & Answers

### 1. What is the difference between synchronous and asynchronous communication?
In **synchronous** communication, the caller sends a request and waits for a response before it finishes its step. This ties availability and tail latency together. In **asynchronous** communication, the producer hands a message or event to a broker. It moves on as soon as the broker confirms the message is saved. The work is decoupled in time.

### 2. REST vs gRPC: how do you decide between them?
REST is an HTTP architectural style that uses JSON. It is best for public/browser APIs, simple CRUD, and HTTP caching. gRPC is a binary RPC framework over HTTP/2 with Protobuf schemas. It is ideal for low-latency internal microservice meshes, for teams in many languages that need strict contracts, and for built-in streaming.

### 3. RabbitMQ vs Kafka: why aren't they interchangeable?
RabbitMQ is a smart **message queue** broker. It routes messages through exchanges into queues and deletes them once they are ACKed. Kafka is a distributed **commit log**. It appends immutable records to partitioned topics and keeps them for days or weeks. Because of this, many independent consumer groups can read and replay offsets at their own pace.

### 4. What happens if a consumer crashes while processing a message?
For critical workloads, auto-commit/auto-ack must be turned off. Then the unacknowledged message, or the uncommitted Kafka offset, is not marked as done. The broker notices the closed connection, or the missed consumer heartbeat/rebalance. It then sends the message again to another healthy consumer instance.

### 5. How do you prevent duplicate message processing?
Combine **at-least-once** delivery with an **idempotent consumer**. Save the incoming `eventId` in a `processed_events` table with a unique key. Do it inside the **same local ACID transaction** as your business table updates (`INSERT ... ON CONFLICT DO NOTHING`). Another option is to use natural unique constraints from the domain (like `UNIQUE(order_id)` on a payment ledger).

### 6. What is idempotency?
It is a property of an operation. If you apply it many times, you get the exact same end state and side effect as applying it once. In distributed systems, idempotency makes retries safe. This works for REST APIs (`Idempotency-Key` headers) and for async message consumers (`eventId` deduplication).

### 7. How do you guarantee reliable event publishing when updating a database?
Avoid dual writes. Use the **Transactional Outbox Pattern**. You save the domain state and an outbox event row in one local ACID database transaction. Then you publish asynchronously, through a polling relay or Debezium CDC.

### 8. What is the Outbox Pattern and what are its two publishing mechanisms?
It stores outgoing domain events in an `outbox_events` SQL table, inside the service's local database transaction. The events then reach the broker in one of two ways. The first is a **Polling Publisher** (`SELECT ... FOR UPDATE SKIP LOCKED`). The second is **Change Data Capture (CDC)**, for example Debezium reading PostgreSQL WAL logs.

### 9. What is eventual consistency?
It is a consistency model. After a write completes in one service, replicas and downstream services do not show the change right away. But they are guaranteed to reach a consistent state over time, as long as updates stop. For example, an Order moves from `PENDING` to `CONFIRMED` a few milliseconds after Payment & Inventory process their events.

### 10. How do you handle distributed transactions across microservices without 2PC?
Use the **Saga Pattern**. Break the multi-service workflow into local ACID transactions. Each step either emits events or runs under an orchestrator. When a later step fails, you run idempotent **compensating transactions**. These are semantic undos, like `ReleaseInventory` or `RefundPayment`.

### 11. How do Kafka consumer groups work?
A consumer group splits the work across topic partitions. Kafka gives each partition to **exactly one consumer instance** in that group. This is how you scale in parallel. Separate consumer groups (for example, `payment-service` vs `analytics`) keep their own offsets. Each group gets every message in the topic.

### 12. How does Kafka guarantee message ordering?
Kafka guarantees strict FIFO ordering **within a single partition**. Do you want all events for one entity (`orderId` or `accountId`) in strict order? Then use that entity ID as the Kafka message key. Consistent hashing sends all its events to the same partition.

### 13. What happens when a message cannot be processed (poison pill)?
If you retry malformed JSON or invalid business states forever, you block partitions or burn CPU. Instead, send non-retryable errors to a **Dead-Letter Queue (DLQ)** or **Dead-Letter Topic (DLT)**. Do the same for messages that go past the max retry attempts. Add alert monitoring. This way, healthy messages keep moving. Engineers can inspect the bad payloads, fix them, and replay them.

### 14. How do you handle service-to-service timeouts cleanly?
Always set explicit connect timeouts, socket/read timeouts, and **propagated request deadlines** (for example, headers with the remaining budget, or gRPC deadlines). Only retry idempotent operations, and limit the retries. Use exponential backoff + jitter. Then stalled dependencies cannot use up all your upstream threads.

### 15. What is a Circuit Breaker?
It is a stateful resilience proxy (`CLOSED` -> `OPEN` -> `HALF_OPEN`). It watches the downstream error rate and slow-call rate over a sliding window. When failures cross a threshold, it switches to `OPEN`. Then it fails requests right away, without waiting for network timeouts. This gives the failing service room to recover.

### 16. What is the Saga Pattern, and when do you pick Choreography vs Orchestration?
A Saga coordinates multi-service transactions with local commits plus compensating rollbacks. Pick **Choreography** for simple, reactive flows of 2–4 steps with little coupling. Pick **Orchestration** when workflows get complex: 5+ steps, branching, timeouts, or a need to see the state clearly.

### 17. How do you avoid cascading failures across microservices?
Combine four layers. First, **strict timeouts & deadlines**. Second, **Circuit Breakers** (fail fast). Third, **Bulkheads**: give each dependency its own thread pool or semaphores, so one slow downstream cannot starve the others. Fourth, **load shedding / rate limiting** at edge gateways. Also use async decoupling wherever you don't strictly need a synchronous answer.

### 18. How do you handle message retries without breaking ordering or overloading downstream systems?
First, separate temporary errors from permanent ones. Use exponential backoff with random jitter. Cap the max attempts, then move the message to a DLQ. In RabbitMQ, use TTL delay exchanges + DLX. In Kafka, you have two options. You can pause the consumer briefly for short local retries. Or you can send failed keys to non-blocking retry topics. In that case, check entity versions so you drop old, out-of-order updates.

### 19. When should you choose REST over messaging?
Choose REST when the caller needs an immediate, synchronous confirmation or data. For example, to render a UI or make an authorization decision (`GET /orders/{id}`, `POST /auth/token`, catalog search). Also choose it when you expose clean public or partner HTTP APIs.

### 20. How would you design communication between 10 microservices?
Start by splitting the traffic into two groups. The first group is **queries/commands that need immediate answers**. Use REST at the edge Gateway, and REST or gRPC internally, with timeouts, bulkheads, and circuit breakers. The second group is **cross-domain workflows & notifications**. Use a Kafka event backbone with Transactional Outbox, schema versioning, `correlationId` tracing, idempotent consumers, and DLTs. Avoid shared databases. Keep Sagas separate where you need multi-step rollbacks. Use RabbitMQ or dedicated worker queues for delayed background jobs like email/SMS.

---

## Series Conclusion

Reliable application-to-application communication is not about picking one magic framework. A senior backend architecture picks the right tool for each job. **REST** for clean edge resources. **gRPC** for tight internal contracts and streams. **RabbitMQ** for routed task queues. **Apache Kafka** for durable event backbones. And **Outbox + Idempotency + Sagas + Circuit Breakers** to keep things correct when networks fail, because they always do sooner or later.

Want to read more on this knowledge base? Check out:
- [Java Backend Engineering Handbook](/books/java-backend-handbook)
- [System Design Field Guide](/books/system-design-field-guide)
- [Designing a Distributed Rate Limiter with Redis Lua & Token Buckets](/posts/designing-distributed-rate-limiter)
