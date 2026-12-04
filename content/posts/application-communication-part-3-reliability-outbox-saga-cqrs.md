---
title: "Application-to-Application Communication (Part 3): Reliability, Outbox, Saga & CQRS"
excerpt: "Engineering reliable distributed communication in Java: delivery guarantees vs idempotent processing, retries with jitter, circuit breakers, Transactional Outbox, Saga orchestration, CQRS, and Event Sourcing."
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
**Meta description:** Learn how to prevent lost events, duplicate charges, and cascading failures in Java microservices using idempotency, Resilience4j circuit breakers, the Transactional Outbox pattern, Saga, CQRS, and Event Sourcing.

---

Adding Kafka or RabbitMQ to a microservice architecture does not automatically make it reliable. Networks drop packets right after a database commit, consumers crash between charging a credit card and acknowledging an offset, and downstream payment gateways stall under load.

In **Part 3**, we examine the reliability primitives and architectural patterns every Senior Java Backend Engineer relies on to build safe distributed workflows.

---

## Chapter 9: Communication Reliability in Distributed Systems

### Delivery Semantics vs Business-Level Processing Guarantees

Distributed messaging systems offer three delivery models, and confusing **broker delivery** with **business-level execution** causes subtle financial bugs:

1. **At-Most-Once Delivery**: Fire-and-forget (`acks=0` or auto-ack before processing). If a packet drops or a pod restarts mid-handler, the event is permanently lost. Acceptable for non-critical clickstream metrics, **never** for payments or orders.
2. **At-Least-Once Delivery**: The standard baseline (`acks=all`, manual ACK/offset commit *after* processing). If a consumer processes an order, updates its database, and crashes **10 milliseconds before sending the ACK**, the broker redelivers the same message to another instance—causing **duplicate delivery**.
3. **Exactly-Once Delivery vs Effectively-Once Processing**:
   - **Broker-level Exactly-Once Semantics (EOS)** (like Kafka's idempotent producer + transactional read-process-write `KafkaStreams`) only governs writes inside Kafka itself—it **cannot** span an external PostgreSQL write and an HTTP call to Stripe.
   - Therefore, true end-to-end safety in microservices comes from **At-Least-Once Delivery + Idempotent Consumers**, yielding **effectively-once business processing**.

### Idempotency & Duplicate Message Handling

An operation is **idempotent** if executing it $N$ times produces the exact same business state as executing it once ($f(f(x)) = f(x)$).

#### Protecting Synchronous REST APIs (`Idempotency-Key`)

For `POST /api/v1/payments/charge`, clients pass a UUID `Idempotency-Key` header. Store `(idempotency_key, request_hash, response_status, response_body)` in PostgreSQL or Redis so client retries after a 504 gateway timeout return the original result instead of charging a card twice.

#### Protecting Asynchronous Consumers (`processed_events` Table)

The cleanest way to make a Spring Boot Kafka/RabbitMQ consumer idempotent is recording `event_id` in a `processed_events` table **inside the exact same local ACID database transaction** as the domain mutation:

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

If two duplicate events race concurrently, PostgreSQL's primary key lock blocks the second transaction until the first commits (`inserted == 0` -> skip) or rolls back (allowing the second to retry safely).

### Retry Strategies, Exponential Backoff & Jitter

Not every failure should be retried:
- **Do NOT retry** `400 Bad Request`, JSON deserialization bugs, or `InsufficientFundsException` -> send directly to a **Dead-Letter Queue (DLQ)** to stop infinite poison-pill loops.
- **DO retry** transient socket timeouts, `503 Service Unavailable`, or PostgreSQL deadlock serialization errors—using **exponential backoff with randomized jitter** so thousands of retrying pods do not synchronize into a thundering herd:

$$
\text{delay} = \text{Uniform}\!\left(0,\ \min\left(\text{cap},\ \text{base} \cdot 2^{\text{attempt}}\right)\right)
$$

### Timeouts, Circuit Breaker & Bulkhead Patterns

Without strict failure boundaries, one degraded dependency takes down the entire fleet:

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open : "Failure rate > 50% (sliding window)"
    Open --> HalfOpen : "Wait duration elapsed (e.g. 30s)"
    HalfOpen --> Closed : "Permitted test calls succeed"
    HalfOpen --> Open : "Test calls still failing"
```

1. **Timeout Management**: Every network client must enforce connect timeout, socket read timeout, and propagated request deadlines (covered in [Part 1](/posts/application-communication-part-1-rest-grpc-sync-async)).
2. **Circuit Breaker**: Fails fast (`CallNotPermittedException`) once downstream errors breach a threshold, protecting the struggling service and freeing caller threads immediately.
3. **Bulkhead Pattern**: Isolates thread pools or semaphore permits per dependency so slow calls to Fraud Service cannot starve checkout traffic to Inventory Service (see [Chapter 3 of Java Backend Handbook](/books/java-backend-handbook/03-concurrency-and-virtual-threads)).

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

When using retry topics in Kafka (`orders.events` -> `orders.events.retry-5s`), retrying a failed `ORDER_UPDATED` event out-of-band while a later `ORDER_CANCELLED` event keeps moving on the main partition can **invert state**. Protect against stale out-of-order events by including a monotonic `version` / `sequenceNumber` on entity events and rejecting updates where `incoming.version <= current.version`.

---

## Chapter 10: Important Distributed Systems Patterns

### 1. The Transactional Outbox Pattern (Solving Dual-Write)

Consider the classic **dual-write bug**:

```java
orderRepository.save(order);          // 1. PostgreSQL COMMIT succeeds
kafkaTemplate.send("orders", event);  // 2. Pod OOMs or Kafka times out -> LOST EVENT!
```

Even if you publish *inside* `@Transactional` before the DB commit, Kafka might succeed while PostgreSQL rolls back on a constraint violation—creating **phantom events** for orders that do not exist! You cannot wrap PostgreSQL and Kafka inside one fast ACID transaction without slow 2PC/XA locking.

The **Transactional Outbox Pattern** solves this cleanly: persist both the business entity and an `outbox_events` row inside the **exact same local PostgreSQL transaction**, then stream the outbox row to Kafka/RabbitMQ asynchronously.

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

- **Polling Publisher**: A scheduled worker queries `SELECT * FROM outbox_events WHERE published_at IS NULL ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED`, publishes to Kafka, and stamps `published_at`. Simple to deploy with zero extra infra; slightly higher DB polling load and latency (~100–500ms).
- **CDC (Debezium)**: Tails PostgreSQL's Write-Ahead Log (WAL) directly and streams new `outbox_events` inserts to Kafka with sub-second latency and zero polling queries on the DB—at the cost of running Kafka Connect + Debezium.
- Because both mechanisms guarantee **at-least-once** emission, downstream consumers **still require idempotency**.

### 2. The Saga Pattern (Distributed Transactions)

In microservices, each service owns its own database. Classic Two-Phase Commit (`2PC` / XA) holds locks across remote services, destroys throughput, and blocks when a coordinator fails.

A **Saga** models a multi-service business process as a sequence of local ACID transactions. If step $k$ fails, the Saga executes **compensating transactions** ($C_{k-1}, \dots, C_1$) to semantically undo prior committed steps.

#### Choreography vs Orchestration

- **Choreography**: Services react to domain events directly (`ORDER_CREATED` -> Payment -> `PAYMENT_FAILED` -> Inventory releases -> Order cancels). Minimal central coordinator, great for 2–4 steps, but flow becomes hard to trace when 8+ services react to each other.
- **Orchestration**: A dedicated coordinator (e.g., an `OrderSagaOrchestrator` state machine or Temporal/Camunda) explicitly commands each step (`ReserveInventory` -> `AuthorizePayment`) and invokes compensations (`ReleaseInventory`, `CancelOrder`) on failure. Explicit visibility and easy timeout handling, at the cost of maintaining the orchestrator service.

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
> Compensating actions must themselves be **idempotent and retryable** (a "semantic undo" like `RefundPayment` or `ReleaseReservation`, since you cannot literally rewind time after an email or external PSP call).

### 3. CQRS (Command Query Responsibility Segregation)

**CQRS** separates the **Write (Command) Model**—normalized tables enforcing strict invariants—from the **Read (Query) Model**—denormalized projections tailored for fast UI queries (Elasticsearch, Redis, or read-optimized Postgres views).

- **When it helps**: Order Service stores normalized orders + line items in PostgreSQL, publishes `ORDER_CREATED` / `PAYMENT_CAPTURED` / `SHIPMENT_DISPATCHED` events to Kafka, and a separate Search/Dashboard projection writes a single flat JSON document per order for instant customer-support filtering.
- **Trade-off**: Read models are **eventually consistent**; do not adopt CQRS everywhere for simple CRUD services where a standard SQL read replica suffices.

### 4. Event Sourcing

Instead of overwriting a row's current state (`UPDATE orders SET status = 'SHIPPED'`), **Event Sourcing** persists every state transition as an immutable sequence of domain events inside an **Event Store** (`OrderPlaced`, `PaymentCaptured`, `OrderShipped`). Current entity state is derived by replaying (folding) its event stream, optionally accelerated with periodic **snapshots**.

- **Advantages**: Complete audit history, time-travel debugging, ability to derive new projections retroactively from day one.
- **Trade-offs**: Steep learning curve, schema upcasting complexity when old events evolve over years, and awkward querying without pairing with CQRS read projections. For most enterprise Java microservices, **relational state + Transactional Outbox** delivers 90% of event-driven benefits with far lower complexity.

---

## Frequently Asked Questions (Part 3)

**Why can't we just wrap a Kafka `send()` inside Spring `@Transactional` and skip the Outbox table?**  
Because `KafkaTransactionManager` only rolls back Kafka's internal transaction coordinator—it is **not** a distributed 2PC coordinator across PostgreSQL and Kafka. If the JVM crashes right after PostgreSQL commits and before `KafkaTransactionManager` commits (or vice versa), state diverges silently.

**What is the difference between a retry and a Circuit Breaker?**  
A **retry** attempts to overcome a momentary glitch on a single request; a **Circuit Breaker** stops calling an already-broken downstream service altogether across *all* incoming requests for a cooldown window so latency doesn't pile up.

**Does Event Sourcing require Kafka?**  
No. Kafka is often used for *inter-service event streaming*, whereas an Event Store (EventStoreDB, Marten, or an indexed `domain_events` table in PostgreSQL with optimistic concurrency `UNIQUE(aggregate_id, version)`) handles per-aggregate optimistic locking cleanly.

---

## Part 3 Key Decisions & Next Step

- Guarantee business safety via **At-Least-Once Delivery + Idempotent Consumers** (`processed_events` table inside the local DB transaction).
- Never dual-write across a database and message broker: use the **Transactional Outbox Pattern**.
- Coordinate cross-service workflows with **Sagas + Compensating Transactions**, and protect synchronous boundaries with **Timeouts, Bulkheads, and Circuit Breakers**.
- **Next in Part 4:** Putting everything together into a complete **Spring Boot E-Commerce Reference Architecture**, full **Technology Decision Matrix**, and **20 Senior Backend Interview Questions & Answers** in [Part 4](/posts/application-communication-part-4-ecommerce-architecture-interviews).
