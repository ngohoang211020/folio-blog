---
title: Explain DDD bounded contexts, aggregates and domain events. How do they help microservice design?
topic: design-patterns
kind: concept
difficulty: hard
tags: [ddd, aggregates, bounded-context, domain-events, outbox, eventual-consistency, microservices, context-mapping]
order: 90
spokenAnswer: >-
  A bounded context is a boundary inside which one model and its ubiquitous language are consistent. Customer means
  something different in billing, where it has payment terms and a credit limit, than in shipping, where it is an address
  and delivery preferences, and that is fine as long as each context owns its own model and one team owns the context.
  Inside a context an aggregate is a cluster of objects that is treated as a single consistency unit, with a root entity,
  for example Order with its order lines. All changes go through the root, which enforces the invariants, and the rule of
  thumb is one transaction modifies one aggregate. Other aggregates are referenced by id, not by object references, and
  I try to keep aggregates small so they do not become contention hotspots. When something meaningful happens the
  aggregate records a domain event in past tense, like OrderPlaced, and other aggregates or other contexts react to it
  asynchronously, which gives eventual consistency between them. I publish those events reliably with a transactional
  outbox. For microservices this is the most useful toolkit I know. Bounded contexts are the best candidates for service
  boundaries, the aggregate rule tells me where strong consistency is truly needed, and events plus sagas handle
  everything that crosses a boundary.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **Bounded context**: a linguistic and model boundary, owned by one team, inside which terms have one meaning. Best candidate for a microservice (or a module in a modular monolith).
- **Aggregate**: a consistency boundary inside a context. One root, invariants enforced on every change, **one aggregate per transaction**, reference other aggregates **by id**.
- **Domain event**: an immutable, past-tense fact (`OrderPlaced`) raised by an aggregate. It is how aggregates and contexts stay in sync **eventually** without distributed transactions.

Together they answer the two hardest microservice questions: *where do I cut?* (bounded contexts) and *what must be strongly consistent?* (only what is inside one aggregate).

## Strategic design: bounded contexts

The same word means different things in different parts of a business. Forcing one shared `Customer` class across billing, shipping and marketing produces a god object with 80 nullable fields that every team is afraid to change.

| Context | What "Customer" means | Key data |
|---|---|---|
| Sales | a prospect or account | segment, owner, pipeline stage |
| Billing | a payer | tax id, payment terms, credit limit |
| Shipping | a recipient | addresses, delivery windows |
| Support | a requester | tickets, SLA tier |

Each context keeps its own model and shares only an identifier (`CustomerId`) and published events.

### Context mapping

How contexts relate is a design decision, not an accident:

| Relationship | Meaning | Typical implementation |
|---|---|---|
| Customer / Supplier | downstream needs drive upstream priorities | versioned API, contract tests |
| Conformist | downstream just accepts upstream's model | direct use of upstream DTOs |
| Anti-corruption layer (ACL) | downstream translates to protect its model | adapter + mapper around a legacy system |
| Open host service / Published language | upstream offers a stable public protocol | documented REST or event schema (Avro/Protobuf) |
| Shared kernel | small shared code owned jointly | shared library, use sparingly |

An ACL is the tool I reach for most when integrating a legacy ERP or a third-party API: their concepts never leak past the adapter.

## Tactical design: aggregates

An aggregate protects **invariants**: rules that must be true after every committed change. Examples: an order's total equals the sum of its lines; an order cannot exceed 50 lines; a placed order cannot be edited.

Vaughn Vernon's rules of aggregate design are a good checklist:

1. Model true invariants in consistency boundaries.
2. Design small aggregates.
3. Reference other aggregates by identity.
4. Use eventual consistency outside the boundary.

```java
public class Order {                                     // aggregate root
    private static final int MAX_LINES = 50;

    private final OrderId id;
    private final CustomerId customerId;                 // reference by id, not Customer object
    private final List<OrderLine> lines = new ArrayList<>();
    private OrderStatus status = OrderStatus.DRAFT;
    private long version;                                // optimistic locking
    private final List<DomainEvent> events = new ArrayList<>();

    public void addLine(ProductId product, int qty, Money unitPrice) {
        requireStatus(OrderStatus.DRAFT);
        if (qty <= 0) throw new IllegalArgumentException("qty must be positive");
        if (lines.size() >= MAX_LINES) throw new TooManyLinesException(id);   // invariant
        lines.add(new OrderLine(product, qty, unitPrice));
    }

    public void place(Clock clock) {
        requireStatus(OrderStatus.DRAFT);
        if (lines.isEmpty()) throw new EmptyOrderException(id);
        status = OrderStatus.PLACED;
        events.add(new OrderPlaced(id, customerId, total(), clock.instant()));
    }

    public Money total() {
        return lines.stream().map(OrderLine::subtotal).reduce(Money.ZERO, Money::plus);
    }

    public List<OrderLine> lines() { return List.copyOf(lines); }   // no external mutation

    public List<DomainEvent> pullEvents() {
        var copy = List.copyOf(events);
        events.clear();
        return copy;
    }

    private void requireStatus(OrderStatus expected) {
        if (status != expected) throw new IllegalOrderStateException(id, status, expected);
    }
}

public record OrderPlaced(OrderId orderId, CustomerId customerId, Money total, Instant occurredAt)
        implements DomainEvent {}
```

Key points: no public setters, the line list is never exposed mutably, the `version` field gives optimistic concurrency so two concurrent edits on the same order cannot both win, and events are collected for publication after commit.

### How big should an aggregate be?

| Too big | Too small |
|---|---|
| `Customer` containing all orders | `OrderLine` as its own aggregate |
| loads thousands of rows to add one line | cannot enforce "max 50 lines" or total consistency |
| optimistic lock conflicts under concurrency | invariant spread across transactions |
| long transactions, lock contention | needs eventual consistency for rules that must be immediate |

Ask: *which rules must be true at the instant of commit?* Only those justify putting things in the same aggregate. "The customer's lifetime value is updated" can be eventual; "the order total matches its lines" cannot.

## Domain events and reliable publication

The trap: saving the aggregate and publishing to Kafka are two systems, so a crash between them loses the event (or publishes an event for a rolled-back change). The standard fix is the **transactional outbox**.

```mermaid
sequenceDiagram
    participant API as PlaceOrder use case
    participant DB as Orders DB
    participant Relay as Outbox relay or Debezium
    participant K as Kafka
    participant Inv as Inventory context
    API->>DB: BEGIN, update order, insert outbox row, COMMIT
    Relay->>DB: read new outbox rows
    Relay->>K: publish OrderPlaced
    K->>Inv: deliver OrderPlaced
    Inv->>Inv: reserve stock idempotently
    Inv-->>K: StockReserved or StockRejected
```

```java
@Service
class PlaceOrderService {
    private final OrderRepository orders;
    private final OutboxRepository outbox;
    private final Clock clock;

    @Transactional
    public void place(OrderId id) {
        Order order = orders.load(id);
        order.place(clock);
        orders.save(order);
        order.pullEvents().forEach(e -> outbox.append(OutboxMessage.from(e)));  // same transaction
    }
}
```

Spring Modulith offers this out of the box: `@ApplicationModuleListener` with its event publication registry persists events and retries incomplete ones. Consumers must be **idempotent** (store processed event ids, or use natural idempotency) because delivery is at-least-once.

Distinguish **domain events** (internal, rich, may change freely) from **integration events** (published to other contexts, versioned, part of a contract). Many teams map the former to the latter in the outbox step.

## Cross-aggregate and cross-context workflows

When a business process spans aggregates or services (place order, reserve stock, charge payment, ship), use a **saga**:

- **Choreography**: each context reacts to events and emits its own. Simple for 2 to 3 steps, hard to follow beyond that.
- **Orchestration**: a process manager (or Temporal / Camunda) issues commands and handles compensations. Better visibility for long flows.

Compensation replaces rollback: if payment fails after stock was reserved, emit `ReleaseStock`.

## How this guides microservice design

| DDD concept | Microservice decision |
|---|---|
| Bounded context | service (or module) boundary, team ownership, own database |
| Aggregate | unit of strong consistency, one local transaction |
| Domain / integration event | async contract between services |
| ACL | adapter protecting your model from another service or vendor |
| Ubiquitous language | API and event names that business people recognize |

A frequent mistake is cutting services by **entity** (`CustomerService`, `ProductService`, `OrderService`) rather than by **capability**. Entity services become chatty CRUD wrappers that need distributed transactions for every use case. Context-based services keep most use cases local.

## Production story

An e-commerce team had a `Cart` aggregate that also held inventory reservations, promotions and the customer's loyalty balance. During flash sales thousands of carts tried to update the same product stock rows, causing optimistic lock failures and timeouts, and a promo change required deploying the cart service.

They split along real invariants. Cart kept only lines and prices captured at add time. Inventory became its own context with a `StockItem` aggregate per SKU and warehouse, reserved asynchronously on `OrderPlaced` with a short reservation TTL. Promotions became a separate context queried through an ACL at pricing time. Lock conflicts during the next sale dropped sharply, and a small percentage of orders now ended in `StockRejected`, which the business accepted with an apology email and coupon: a conscious trade of strict consistency for availability.

## Common follow-ups

- **"Can one transaction ever touch two aggregates?"** It is a guideline. Within one service and one database you can, but it couples them and increases contention. Prefer events unless the business truly requires atomicity, and then ask whether they are really one aggregate.
- **"Entity vs value object?"** Entities have identity that persists through change (`Order`); value objects are defined by their values, immutable, and replaceable (`Money`, `Address`). Use records for value objects.
- **"How do you find bounded contexts?"** Event storming workshops with domain experts, looking for language changes, different owners, and different rates of change.
- **"Is DDD worth it for CRUD?"** Strategic DDD (contexts, language) almost always helps; tactical patterns (aggregates, events) are worth it only where there are real rules.
- **"How do you query across aggregates?"** Use read models or CQRS projections built from events; do not bloat aggregates for read convenience.

## Pitfalls

- One shared canonical model across the whole company.
- Huge aggregates loaded eagerly with JPA `@OneToMany` collections of thousands of rows.
- Object references between aggregates (`order.getCustomer().getAddress()`), which blur boundaries and encourage multi-aggregate transactions.
- Publishing events directly to Kafka inside the transaction instead of via an outbox.
- Non-idempotent consumers that double-charge or double-reserve on redelivery.
- Anemic aggregates where services set fields and invariants are checked nowhere.
- Distributed transactions (2PC/XA) across microservices instead of sagas.
