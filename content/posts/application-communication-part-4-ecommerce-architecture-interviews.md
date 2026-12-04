---
title: "Application-to-Application Communication (Part 4): E-Commerce Architecture & 20 Interview Q&As"
excerpt: "End-to-end Spring Boot e-commerce communication blueprint (API Gateway, Kafka, Redis, Postgres Outbox), failure playbooks, technology decision matrix, and 20 Senior Java interview Q&As."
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
**Meta description:** Complete Java Spring Boot microservices architecture example combining REST, Kafka, PostgreSQL Outbox, and Redis. Includes failure-handling playbooks, a protocol selection matrix, and 20 Senior Backend interview questions.

---

Across Parts 1–3, we covered synchronous protocols ([REST & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)), asynchronous brokers ([RabbitMQ & Kafka](/posts/application-communication-part-2-rabbitmq-kafka-messaging)), and reliability foundations ([Idempotency, Outbox & Saga](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)).

In **Part 4**, we synthesize all of those choices into a concrete **Spring Boot E-Commerce Architecture**, walk through 6 real production failure scenarios, present a practical **Decision-Making Matrix**, and close with **20 Senior Backend Developer Interview Questions & Answers**.

---

## Chapter 11: Real-World E-Commerce Architecture in Java Spring Boot

### System Topology

Each business service owns its own PostgreSQL schema, uses Redis for fast idempotency/status caching and rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)), and communicates asynchronously over **Apache Kafka** via the Transactional Outbox pattern.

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

1. **Client submits checkout** (`POST /api/v1/orders`) with `Idempotency-Key`.
2. **Order Service** checks Redis/DB for the idempotency key, saves `Order(status=PENDING)` + `outbox_events(ORDER_CREATED)` in **one PostgreSQL transaction**, and immediately returns `202 Accepted` (`{ orderId, status: "PENDING" }`).
3. **Outbox Relay / Debezium** publishes `ORDER_CREATED` to Kafka topic `orders.events` keyed by `orderId`.
4. **Payment Service** consumes `ORDER_CREATED`, checks `processed_events`, authorizes the charge with the external PSP (protected by Resilience4j timeout, retry, and circuit breaker), and persists `Payment` + `outbox_events(PAYMENT_SUCCESS | PAYMENT_FAILED)`.
5. **Inventory Service** consumes `PAYMENT_SUCCESS`, reserves stock (`UPDATE inventory SET available = available - qty WHERE sku = ? AND available >= qty`), and emits `INVENTORY_RESERVED` (or `INVENTORY_DEPLETED` to trigger a Saga refund).
6. **Order Service** consumes `INVENTORY_RESERVED` or `PAYMENT_FAILED` and updates the final order state (`CONFIRMED` or `CANCELLED`), pushing live status updates to the client over **SSE** (`/api/v1/orders/{id}/stream`).
7. **Notification Service** consumes terminal events (`CONFIRMED`, `CANCELLED`) independently and sends confirmation emails or failure alerts.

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

Every Kafka event carries envelope metadata (`eventId`, `correlationId`, `causationId`, `schemaVersion`, `occurredAt`) for distributed tracing and idempotency:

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

1. **Payment Timeout**: Payment Service enforces a strict 3-second HTTP timeout to the external PSP and forwards `orderId` as the PSP idempotency key. On timeout, Payment Service either retries once with backoff or queries PSP status (`GET /charges?idempotency_key=...`) before concluding failure, avoiding blind double-charges.
2. **Duplicate Events**: Every Kafka consumer runs an atomic `INSERT INTO processed_events ... ON CONFLICT DO NOTHING` inside its `@Transactional` business block. Duplicate deliveries are acknowledged and discarded safely.
3. **Consumer Failure (Pod Crash Mid-Processing)**: Because `enable-auto-commit: false` and manual acknowledgment run *after* the database commit, a crashing pod never advances the consumer group offset. Kafka rebalances that partition to a healthy pod, which reprocesses cleanly using idempotency.
4. **Broker Unavailable**: Order Service still commits customer orders + `outbox_events` rows into PostgreSQL without losing checkout availability. Once Kafka recovers, the Outbox Relay/Debezium catches up automatically and drains the backlog.
5. **Database Transaction Failure**: If `OrderRepository.save()` or `OutboxRepository.save()` fails, the entire `@Transactional` block rolls back—no partial order is stored and no phantom `ORDER_CREATED` event is emitted. Client receives `5xx` and safely retries with the same `Idempotency-Key`.
6. **Service Unavailable (e.g., Inventory or Notification Down)**: Kafka buffers events on disk across retention windows (e.g., 7 days). Order checkout remains unaffected (`202 Accepted`), and downed services automatically catch up from their last committed offset upon restart.

---

## Chapter 12: Decision-Making Guide

No single protocol fits every workload. Choose based on **latency budget**, **coupling tolerance**, **throughput**, **consistency requirements**, **payload contracts**, and **team operational maturity**.

### Communication Technology Selection Matrix

| Requirement | Recommended Technology | Why It Fits |
| :--- | :--- | :--- |
| Retrieve customer profile or catalog page | **REST (HTTP + JSON)** | Cacheable (`ETag` / CDN), browser-native, simple debugging |
| Internal high-fanout, low-latency microservice RPC | **gRPC (HTTP/2 + Protobuf)** | Multiplexed binary framing, compact payloads, strict `.proto` contracts, deadlines |
| Background email, invoice PDF, or scheduled job | **RabbitMQ** | Worker load-leveling (`prefetch`), routing exchanges, TTL retry queues & DLQ |
| High-throughput event streaming, CDC & multi-consumer fan-out | **Apache Kafka** | Append-only partitioned log, independent consumer groups, replay, high throughput |
| Real-time bidirectional chat or live collaboration | **WebSocket** | Full-duplex persistent socket frames initiated over HTTP Upgrade |
| Server-to-client live order tracking or AI token streaming | **Server-Sent Events (SSE)** | Unidirectional push over plain HTTP with built-in browser `Last-Event-ID` reconnect |
| Third-party payment / SaaS callback (Stripe, GitHub) | **Webhook (HTTPS + HMAC)** | Event-driven external integration without continuous polling |
| End-of-day bank settlement / batch ERP reconciliation | **SFTP + Batch Files** | Standard audited exchange format (CSV/XML/ISO 20022) across legacy institutions |

---

## Chapter 13: 20 Senior Backend Developer Interview Questions & Answers

### 1. What is the difference between synchronous and asynchronous communication?
In **synchronous** communication, the caller sends a request and waits for a response before completing its logical step (coupling availability and tail latency). In **asynchronous** communication, the producer hands a message or event to a broker and proceeds immediately once the broker acknowledges persistence, decoupling execution in time.

### 2. REST vs gRPC — how do you decide between them?
REST is an HTTP architectural style best for public/browser APIs, simple CRUD, and HTTP caching using JSON. gRPC is a binary RPC framework over HTTP/2 with Protobuf schemas, ideal for low-latency internal microservice meshes, polyglot teams needing strict contracts, and native streaming.

### 3. RabbitMQ vs Kafka — why aren't they interchangeable?
RabbitMQ is a smart **message queue** broker: it routes messages through exchanges into queues and deletes them once ACKed. Kafka is a distributed **commit log**: it appends immutable records into partitioned topics retained for days/weeks, allowing multiple independent consumer groups to read and replay offsets at their own pace.

### 4. What happens if a consumer crashes while processing a message?
If auto-commit/auto-ack is disabled (which it must be for critical workloads), the unacknowledged message or uncommitted Kafka offset is not marked complete. The broker detects the closed connection or missed consumer heartbeat/rebalance and redelivers the message to another healthy consumer instance.

### 5. How do you prevent duplicate message processing?
Combine **at-least-once** delivery with an **idempotent consumer**: persist the incoming `eventId` in a unique-keyed `processed_events` table inside the **same local ACID transaction** as your business table updates (`INSERT ... ON CONFLICT DO NOTHING`), or use domain-natural unique constraints (like `UNIQUE(order_id)` on a payment ledger).

### 6. What is idempotency?
A property of an operation where applying it multiple times produces the exact same end state and side effect as applying it once. In distributed systems, idempotency makes retries safe across REST APIs (`Idempotency-Key` headers) and async message consumers (`eventId` deduplication).

### 7. How do you guarantee reliable event publishing when updating a database?
Avoid dual writes. Use the **Transactional Outbox Pattern** (persist domain state and an outbox event row in one local ACID database transaction) and publish asynchronously via a polling relay or Debezium CDC.

### 8. What is the Outbox Pattern and what are its two publishing mechanisms?
It stores outbound domain events in an `outbox_events` SQL table inside the service's local database transaction. Events are relayed to the broker either by a **Polling Publisher** (`SELECT ... FOR UPDATE SKIP LOCKED`) or **Change Data Capture (CDC)** (e.g., Debezium reading PostgreSQL WAL logs).

### 9. What is eventual consistency?
A consistency model where, after a write completes in one service, replicas or downstream services do not reflect the change instantaneously across the entire system, but are guaranteed to converge to a consistent state over time provided updates stop—for example, Order `PENDING` transitioning to `CONFIRMED` milliseconds after Payment & Inventory process events.

### 10. How do you handle distributed transactions across microservices without 2PC?
Use the **Saga Pattern**: decompose the multi-service workflow into local ACID transactions where each step emits events or executes under an orchestrator, paired with idempotent **compensating transactions** (semantic undos like `ReleaseInventory` or `RefundPayment`) when a downstream step fails.

### 11. How do Kafka consumer groups work?
A consumer group shares consumption across topic partitions: Kafka assigns each partition to **exactly one consumer instance** within that group for parallel scaling. Separate consumer groups (e.g., `payment-service` vs `analytics`) maintain independent offsets and each receive every message in the topic.

### 12. How does Kafka guarantee message ordering?
Kafka guarantees strict FIFO ordering **within a single partition**. To keep all events for a single entity (`orderId` or `accountId`) strictly ordered, pass that entity ID as the Kafka message key so consistent hashing routes all its events to the same partition.

### 13. What happens when a message cannot be processed (poison pill)?
Retrying malformed JSON or invalid business states indefinitely blocks partitions or burns CPU. Route non-retryable errors—and messages exceeding max retry attempts—into a **Dead-Letter Queue (DLQ)** or **Dead-Letter Topic (DLT)** with alert monitoring, allowing healthy messages to keep moving and engineers to inspect/replay fixed payloads.

### 14. How do you handle service-to-service timeouts cleanly?
Always set explicit connect timeouts, socket/read timeouts, and **propagated request deadlines** (e.g., remaining budget headers or gRPC deadlines). Bound retries exclusively to idempotent operations with exponential backoff + jitter so stalled dependencies do not exhaust upstream threads.

### 15. What is a Circuit Breaker?
A stateful resilience proxy (`CLOSED` -> `OPEN` -> `HALF_OPEN`) that monitors downstream error/slow-call rates over a sliding window. When failures cross a threshold, it trips `OPEN` and fails requests immediately without waiting for network timeouts, giving the failing service breathing room to recover.

### 16. What is the Saga Pattern, and when do you pick Choreography vs Orchestration?
Saga coordinates multi-service transactions via local commits plus compensating rollbacks. Pick **Choreography** for simple 2–4 step reactive flows with minimal coupling; pick **Orchestration** when workflows grow complex (5+ steps, branching, timeouts, explicit state visibility).

### 17. How do you avoid cascading failures across microservices?
Combine four layers: **strict timeouts & deadlines**, **Circuit Breakers** (fail fast), **Bulkheads** (isolate thread pools/semaphores per dependency so one slow downstream cannot starve others), and **load shedding / rate limiting** at edge gateways alongside async decoupling where synchronous answers aren't strictly required.

### 18. How do you handle message retries without breaking ordering or overloading downstream systems?
Distinguish transient vs permanent errors; apply exponential backoff with randomized jitter; cap max attempts before moving to a DLQ. In RabbitMQ, use TTL delay exchanges + DLX; in Kafka, either pause the consumer briefly for short local retries or route failed keys to non-blocking retry topics while enforcing entity version checks to drop stale out-of-order updates.

### 19. When should you choose REST over messaging?
Choose REST when the caller requires immediate synchronous confirmation or data to render a UI/make an authorization decision (`GET /orders/{id}`, `POST /auth/token`, catalog search), or when exposing clean public/partner HTTP APIs.

### 20. How would you design communication between 10 microservices?
Start by separating **queries/commands needing immediate answers** (REST at the edge Gateway, REST or gRPC internally with timeouts, bulkheads, and circuit breakers) from **cross-domain workflows & notifications** (Kafka event backbone with Transactional Outbox, schema versioning, `correlationId` tracing, idempotent consumers, and DLTs). Avoid shared databases, isolate Sagas where multi-step rollbacks apply, and use RabbitMQ or dedicated worker queues for delayed background jobs like email/SMS.

---

## Series Conclusion

Reliable application-to-application communication is not about picking a single silver-bullet framework. Senior backend architecture matches **REST** for clean edge resources, **gRPC** for tight internal contracts and streams, **RabbitMQ** for routed task queues, **Apache Kafka** for durable event backbones, and **Outbox + Idempotency + Sagas + Circuit Breakers** to guarantee correctness when networks inevitably fail.

For deeper reading across this knowledge base, check out:
- [Java Backend Engineering Handbook](/books/java-backend-handbook)
- [System Design Field Guide](/books/system-design-field-guide)
- [Designing a Distributed Rate Limiter with Redis Lua & Token Buckets](/posts/designing-distributed-rate-limiter)
