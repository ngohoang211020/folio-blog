---
title: "Application-to-Application Communication (Part 3): Reliability, Outbox, Saga & CQRS"
excerpt: "How to build reliable distributed communication in Java: delivery guarantees vs idempotent processing, retries with jitter, circuit breakers, Transactional Outbox, Saga orchestration, CQRS, and Event Sourcing."
category: "system-design"
tags:
  - distributed-systems
  - idempotency
  - outbox-pattern
  - saga-pattern
  - cqrs
  - event-sourcing
  - resilience4j
  - java
status: "published"
featured: true
series: "Application-to-Application Communication"
part: 3
createdAt: "2026-12-04T11:00:00.000Z"
updatedAt: "2026-12-04T11:00:00.000Z"
---

> [!NOTE]
> **Series: Application-to-Application Communication in Distributed Systems**
> - **Part 1:** [Sync vs Async, REST APIs & gRPC](/posts/application-communication-part-1-rest-grpc-sync-async)
> - **Part 2:** [RabbitMQ, Apache Kafka & Alternative Channels](/posts/application-communication-part-2-rabbitmq-kafka-messaging)
> - **Part 3 (Current):** [Reliability, Idempotency, Outbox, Saga, CQRS & Event Sourcing](/posts/application-communication-part-3-reliability-outbox-saga-cqrs)
> - **Part 4:** [Real-World E-Commerce Architecture, Decision Matrix & 20 Senior Interview Q&As](/posts/application-communication-part-4-ecommerce-architecture-interviews)

**Suggested URL slug:** `/posts/application-communication-part-3-reliability-outbox-saga-cqrs`  
**Meta description:** Learn how to prevent lost events, duplicate charges, and cascading failures in Java microservices. We use idempotency, Resilience4j circuit breakers, the Transactional Outbox pattern, Saga, CQRS, and Event Sourcing.

---

Adding Kafka or RabbitMQ to a microservice architecture does not make it reliable by itself. Networks drop packets right after a database commit. Consumers crash after charging a credit card but before acknowledging the offset. Downstream payment gateways stall under load.

In **Part 3**, we look at the reliability building blocks and architectural patterns that every Senior Java Backend Engineer uses. With them, you can build distributed workflows that are safe.

---

## Chapter 9: Communication Reliability in Distributed Systems

### Delivery Semantics vs Business-Level Processing Guarantees

Distributed messaging systems offer three delivery models. Be careful here. If you mix up **broker delivery** with **business-level execution**, you get subtle money bugs:

1. **At-Most-Once Delivery**: Fire-and-forget (`acks=0`, or auto-ack before processing). If a packet drops or a pod restarts in the middle of the handler, the event is lost forever. This is fine for non-critical clickstream metrics. It is **never** fine for payments or orders.
2. **At-Least-Once Delivery**: This is the standard baseline (`acks=all`, with manual ACK/offset commit *after* processing). Now picture this. A consumer processes an order and updates its database. Then it crashes **10 milliseconds before it sends the ACK**. The broker sends the same message again to another instance. You now have a **duplicate delivery**.
3. **Exactly-Once Delivery vs Effectively-Once Processing**:
   - **Broker-level Exactly-Once Semantics (EOS)** only covers writes inside Kafka itself. An example is Kafka's idempotent producer plus transactional read-process-write `KafkaStreams`. It **cannot** cover an external PostgreSQL write and an HTTP call to Stripe.
   - So in microservices, real end-to-end safety comes from **At-Least-Once Delivery + Idempotent Consumers**. Together they give you **effectively-once business processing**.

### Idempotency & Duplicate Message Handling

An operation is **idempotent** if running it $N$ times gives the exact same business state as running it once ($f(f(x)) = f(x)$).

#### Protecting Synchronous REST APIs (`Idempotency-Key`)

For `POST /api/v1/payments/charge`, the client sends a UUID in an `Idempotency-Key` header. You store `(idempotency_key, request_hash, response_status, response_body)` in PostgreSQL or Redis. Say the client gets a 504 gateway timeout and retries. Your API returns the original result. It does not charge the card a second time.

#### Protecting Asynchronous Consumers (`processed_events` Table)

How do you make a Spring Boot Kafka/RabbitMQ consumer idempotent? The cleanest way is to record the `event_id` in a `processed_events` table. You do this **inside the exact same local ACID database transaction** as the domain change:

```sql
CREATE TABLE processed_events (
    event_id     UUID PRIMARY KEY,
    consumer_grp VARCHAR(100) NOT NULL,
    processed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE wallet_ledger (
    entry_id     UUID PRIMARY KEY,
    account_id   UUID NOT NULL,
    amount_cents BIGINT NOT NULL,
    reference_id UUID NOT NULL UNIQUE
);
```

```java
@Service
public class IdempotentPaymentHandler {

    private final ProcessedEventRepository processedEventRepo;
    private final PaymentGatewayClient paymentGateway;
    private final PaymentRepository paymentRepository;

    public IdempotentPaymentHandler(
            ProcessedEventRepository processedEventRepo,
            PaymentGatewayClient paymentGateway,
            PaymentRepository paymentRepository) {
        this.processedEventRepo = processedEventRepo;
        this.paymentGateway = paymentGateway;
        this.paymentRepository = paymentRepository;
    }

    @Transactional
    public void handleOrderCreated(OrderCreatedEvent event) {
        int inserted = processedEventRepo.insertIgnore(event.eventId(), "payment-service");
        if (inserted == 0) {
            // Duplicate redelivery detected atomically via PRIMARY KEY conflict -> safe no-op
            return;
        }

        // Business mutation + external idempotency key forwarded to PSP
        PaymentRecord payment = paymentRepository.createPending(event.orderId(), event.amountCents());
        paymentGateway.authorize(payment.id(), event.orderId().toString(), event.amountCents());
    }
}
```

What if two duplicate events race at the same time? PostgreSQL's primary key lock blocks the second transaction until the first one finishes. If the first commits, the second gets `inserted == 0` and skips. If the first rolls back, the second can retry safely.

### Retry Strategies, Exponential Backoff & Jitter

You should not retry every failure:
- **Do NOT retry** `400 Bad Request`, JSON deserialization bugs, or `InsufficientFundsException`. Send these straight to a **Dead-Letter Queue (DLQ)**. This stops endless poison-pill loops.
- **DO retry** temporary socket timeouts, `503 Service Unavailable`, or PostgreSQL deadlock/serialization errors. Use **exponential backoff with random jitter**. Otherwise, thousands of retrying pods line up in sync and create a thundering herd:

$$
\text{delay} = \text{Uniform}\!\left(0,\ \min\left(\text{cap},\ \text{base} \cdot 2^{\text{attempt}}\right)\right)
$$

### Timeouts, Circuit Breaker & Bulkhead Patterns

Without strict failure boundaries, one slow dependency can take down your whole fleet:

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open : "Failure rate > 50% (sliding window)"
    Open --> HalfOpen : "Wait duration elapsed (e.g. 30s)"
    HalfOpen --> Closed : "Permitted test calls succeed"
    HalfOpen --> Open : "Test calls still failing"
```

1. **Timeout Management**: Every network client must set a connect timeout, a socket read timeout, and pass along request deadlines (we covered this in [Part 1](/posts/application-communication-part-1-rest-grpc-sync-async)).
2. **Circuit Breaker**: Once downstream errors cross a threshold, it fails fast (`CallNotPermittedException`). This protects the struggling service. It also frees caller threads right away.
3. **Bulkhead Pattern**: It gives each dependency its own thread pool or semaphore permits. So slow calls to Fraud Service cannot starve checkout traffic to Inventory Service (see [Chapter 3 of Java Backend Handbook](/books/java-backend-handbook/03-concurrency-and-virtual-threads)).

#### Spring Boot + Resilience4j Configuration

```yaml
resilience4j:
  circuitbreaker:
    instances:
      paymentGateway:
        slidingWindowType: COUNT_BASED
        slidingWindowSize: 20
        failureRateThreshold: 50
        waitDurationInOpenState: 20s
        permittedNumberOfCallsInHalfOpenState: 5
  bulkhead:
    instances:
      paymentGateway:
        maxConcurrentCalls: 30
        maxWaitDuration: 50ms
  retry:
    instances:
      paymentGateway:
        maxAttempts: 3
        waitDuration: 200ms
        enableExponentialBackoff: true
        exponentialBackoffMultiplier: 2
        retryExceptions:
          - java.io.IOException
          - java.util.concurrent.TimeoutException
```

```java
@Service
public class ResilientPaymentClient {

    @CircuitBreaker(name = "paymentGateway", fallbackMethod = "fallbackPending")
    @Bulkhead(name = "paymentGateway")
    @Retry(name = "paymentGateway")
    public AuthorizationResult authorize(UUID orderId, long amountCents) {
        return restClient.post()
                .uri("/psp/authorize")
                .body(new AuthRequest(orderId, amountCents))
                .retrieve()
                .body(AuthorizationResult.class);
    }

    private AuthorizationResult fallbackPending(UUID orderId, long amountCents, Throwable ex) {
        return AuthorizationResult.queuedForAsyncRetry(orderId, ex.getMessage());
    }
}
```

### Message Ordering & Eventual Consistency Hazards

Here is a tricky case with Kafka retry topics (`orders.events` -> `orders.events.retry-5s`). Say a failed `ORDER_UPDATED` event goes to the retry topic. Meanwhile, a later `ORDER_CANCELLED` event keeps moving on the main partition. The retry then lands last and can **invert the state**. To protect against old, out-of-order events, add a `version` / `sequenceNumber` that only goes up to each entity event. Then reject any update where `incoming.version <= current.version`.

---

## Chapter 10: Important Distributed Systems Patterns

### 1. The Transactional Outbox Pattern (Solving Dual-Write)

Look at the classic **dual-write bug**:

```java
orderRepository.save(order);          // 1. PostgreSQL COMMIT succeeds
kafkaTemplate.send("orders", event);  // 2. Pod OOMs or Kafka times out -> LOST EVENT!
```

What if you publish *inside* `@Transactional`, before the DB commit? It still breaks. Kafka might succeed while PostgreSQL rolls back on a constraint violation. Now you have **phantom events** for orders that do not exist! You cannot put PostgreSQL and Kafka inside one fast ACID transaction. The only way is slow 2PC/XA locking.

The **Transactional Outbox Pattern** solves this cleanly. You save the business entity and an `outbox_events` row **in the exact same local PostgreSQL transaction**. Then, separately and asynchronously, you stream the outbox row to Kafka/RabbitMQ.

```mermaid
flowchart LR
    Svc["Order Service (@Transactional)"] -->|"Single ACID Commit"| DB[("PostgreSQL: orders + outbox_events")]
    DB -->|"Option A: Poll (SKIP LOCKED)"| Relay["Outbox Relay Worker"]
    DB -->|"Option B: Tail WAL (CDC)"| Debezium["Debezium Kafka Connect"]
    Relay -->|Publish| Broker["Kafka / RabbitMQ"]
    Debezium -->|Stream| Broker
```

#### PostgreSQL Outbox Table & Spring Boot Atomic Save

```sql
CREATE TABLE outbox_events (
    id             UUID PRIMARY KEY,
    aggregate_type VARCHAR(64)  NOT NULL,
    aggregate_id   VARCHAR(64)  NOT NULL,
    event_type     VARCHAR(64)  NOT NULL,
    payload        JSONB        NOT NULL,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    published_at   TIMESTAMPTZ
);

CREATE INDEX idx_outbox_unpublished
    ON outbox_events (created_at)
    WHERE published_at IS NULL;
```

```java
@Service
public class OrderCommandService {

    private final OrderRepository orderRepository;
    private final OutboxEventRepository outboxRepository;
    private final ObjectMapper objectMapper;

    public OrderCommandService(
            OrderRepository orderRepository,
            OutboxEventRepository outboxRepository,
            ObjectMapper objectMapper) {
        this.orderRepository = orderRepository;
        this.outboxRepository = outboxRepository;
        this.objectMapper = objectMapper;
    }

    @Transactional
    public Order placeOrder(CreateOrderCommand cmd) throws JsonProcessingException {
        Order order = orderRepository.save(Order.pending(cmd.customerId(), cmd.totalCents()));

        OrderCreatedEvent payload = new OrderCreatedEvent(
                UUID.randomUUID(),
                order.getId(),
                order.getCustomerId(),
                order.getTotalCents(),
                Instant.now());

        outboxRepository.save(new OutboxEvent(
                payload.eventId(),
                "Order",
                order.getId().toString(),
                "ORDER_CREATED",
                objectMapper.writeValueAsString(payload)));

        return order;
    }
}
```

#### Polling Publisher vs Change Data Capture (CDC)

- **Polling Publisher**: A scheduled worker runs `SELECT * FROM outbox_events WHERE published_at IS NULL ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED`. It publishes to Kafka and sets `published_at`. It is simple to deploy and needs no extra infra. The cost is a bit more DB polling load and latency (~100–500ms).
- **CDC (Debezium)**: It reads PostgreSQL's Write-Ahead Log (WAL) directly. It streams new `outbox_events` inserts to Kafka in under a second, with zero polling queries on the DB. The cost is that you must run Kafka Connect + Debezium.
- Both methods guarantee **at-least-once** sending. So downstream consumers **still need idempotency**.

### 2. The Saga Pattern (Distributed Transactions)

In microservices, each service owns its own database. Classic Two-Phase Commit (`2PC` / XA) holds locks across remote services. It kills throughput. And it blocks when a coordinator fails.

A **Saga** models a business process across many services as a series of local ACID transactions. If step $k$ fails, the Saga runs **compensating transactions** ($C_{k-1}, \dots, C_1$). These undo the earlier committed steps in a business sense.

#### Choreography vs Orchestration

- **Choreography**: Services react to domain events directly (`ORDER_CREATED` -> Payment -> `PAYMENT_FAILED` -> Inventory releases -> Order cancels). There is almost no central coordinator. This works great for 2–4 steps. But when 8+ services react to each other, the flow gets hard to trace.
- **Orchestration**: A dedicated coordinator gives each step an explicit command (`ReserveInventory` -> `AuthorizePayment`). This could be an `OrderSagaOrchestrator` state machine, or Temporal/Camunda. On failure, it calls the compensations (`ReleaseInventory`, `CancelOrder`). You get clear visibility and easy timeout handling. The cost is that you must maintain the orchestrator service.

```mermaid
sequenceDiagram
    autonumber
    participant O as "Order Service (Saga)"
    participant I as "Inventory Service"
    participant P as "Payment Service"

    O->>I: "Reserve Stock (SKU-42, qty=2)"
    I-->>O: "StockReserved"
    O->>P: "Charge Card ($120)"
    P-->>O: "PaymentDeclined (Insufficient Funds)"
    Note over O,I: "Compensating Transaction Rollback"
    O->>I: "Release Stock Reservation (SKU-42, qty=2)"
    I-->>O: "StockReleased"
    O->>O: "Transition Order -> CANCELLED"
```

> [!IMPORTANT]
> Compensating actions must also be **idempotent and retryable**. They are a "semantic undo", like `RefundPayment` or `ReleaseReservation`. You cannot really rewind time after you send an email or call an external PSP.

### 3. CQRS (Command Query Responsibility Segregation)

**CQRS** splits your data into two models. The **Write (Command) Model** uses normalized tables that enforce strict rules (invariants). The **Read (Query) Model** uses denormalized projections built for fast UI queries (Elasticsearch, Redis, or read-optimized Postgres views).

- **When it helps**: Order Service stores normalized orders + line items in PostgreSQL. It publishes `ORDER_CREATED` / `PAYMENT_CAPTURED` / `SHIPMENT_DISPATCHED` events to Kafka. A separate Search/Dashboard projection then writes one flat JSON document per order. Customer support can filter orders instantly.
- **Trade-off**: Read models are **eventually consistent**. Don't use CQRS everywhere. For simple CRUD services, a standard SQL read replica is enough.

### 4. Event Sourcing

Normally, you overwrite a row's current state (`UPDATE orders SET status = 'SHIPPED'`). **Event Sourcing** works differently. It saves every state change as an immutable sequence of domain events in an **Event Store** (`OrderPlaced`, `PaymentCaptured`, `OrderShipped`). To get the current state of an entity, you replay (fold) its event stream. You can speed this up with periodic **snapshots**.

- **Advantages**: Full audit history, time-travel debugging, and the ability to build new projections from day one, after the fact.
- **Trade-offs**: It is hard to learn. Schema upcasting gets complex when old events change over the years. Querying is awkward unless you pair it with CQRS read projections. For most enterprise Java microservices, **relational state + Transactional Outbox** gives you 90% of the event-driven benefits with much less complexity.

---

## Frequently Asked Questions (Part 3)

**Why can't we just wrap a Kafka `send()` inside Spring `@Transactional` and skip the Outbox table?**  
Because `KafkaTransactionManager` only rolls back Kafka's internal transaction coordinator. It is **not** a distributed 2PC coordinator across PostgreSQL and Kafka. Say the JVM crashes right after PostgreSQL commits but before `KafkaTransactionManager` commits (or the other way around). The two states drift apart, and nobody notices.

**What is the difference between a retry and a Circuit Breaker?**  
A **retry** tries to get past a short glitch on a single request. A **Circuit Breaker** stops calling a downstream service that is already broken. It does this for *all* incoming requests, for a cooldown window, so latency doesn't pile up.

**Does Event Sourcing require Kafka?**  
No. Kafka is often used for *event streaming between services*. An Event Store handles optimistic locking for each aggregate cleanly. It could be EventStoreDB, Marten, or an indexed `domain_events` table in PostgreSQL with optimistic concurrency `UNIQUE(aggregate_id, version)`.

---

## Part 3 Key Decisions & Next Step

- Keep business processing safe with **At-Least-Once Delivery + Idempotent Consumers** (a `processed_events` table inside the local DB transaction).
- Never dual-write to a database and a message broker. Use the **Transactional Outbox Pattern** instead.
- Coordinate workflows across services with **Sagas + Compensating Transactions**. Protect synchronous boundaries with **Timeouts, Bulkheads, and Circuit Breakers**.
- **Next in Part 4:** We put everything together. You get a complete **Spring Boot E-Commerce Reference Architecture**, a full **Technology Decision Matrix**, and **20 Senior Backend Interview Questions & Answers** in [Part 4](/posts/application-communication-part-4-ecommerce-architecture-interviews).
