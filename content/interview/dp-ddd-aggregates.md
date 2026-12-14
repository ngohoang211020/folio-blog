---
title: Explain DDD bounded contexts, aggregates and domain events. How do they help microservice design?
topic: design-patterns
kind: concept
difficulty: hard
tags: [ddd, aggregates, bounded-context, domain-events, outbox, eventual-consistency, microservices, context-mapping]
order: 90
spokenAnswer: >-
  A bounded context is a boundary. Inside it, one model and its ubiquitous language stay consistent. Customer means one
  thing in billing, where it has payment terms and a credit limit. It means something else in shipping, where it is an
  address and delivery preferences. That is fine, as long as each context owns its own model, and one team owns the
  context. Inside a context, an aggregate is a group of objects treated as a single consistency unit. It has a root
  entity, for example Order with its order lines. All changes go through the root, which enforces the invariants. The
  rule of thumb is that one transaction changes one aggregate. Other aggregates are referenced by id, not by object
  references. I try to keep aggregates small, so they don't become contention hotspots. When something meaningful
  happens, the aggregate records a domain event in past tense, like OrderPlaced. Other aggregates or other contexts react
  to it asynchronously. That gives eventual consistency between them. I publish those events reliably with a
  transactional outbox. For microservices, this is the most useful toolkit I know. Bounded contexts are the best
  candidates for service boundaries. The aggregate rule tells me where strong consistency is truly needed. And events
  plus sagas handle everything that crosses a boundary.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **Bounded context**: a boundary for language and model, owned by one team. Inside it, each term has one meaning. It is the best candidate for a microservice (or a module in a modular monolith).
- **Aggregate**: a consistency boundary inside a context. It has one root. Invariants are enforced on every change. You change **one aggregate per transaction**, and you reference other aggregates **by id**.
- **Domain event**: an immutable fact in past tense (`OrderPlaced`), raised by an aggregate. It is how aggregates and contexts stay in sync **eventually**, without distributed transactions.

Together, they answer the two hardest microservice questions. *Where do I cut?* (bounded contexts). And *what must be strongly consistent?* (only what is inside one aggregate).

## Strategic design: bounded contexts

The same word means different things in different parts of a business. Say you force one shared `Customer` class across billing, shipping, and marketing. You get a god object with 80 nullable fields that every team is afraid to change.

| Context | What "Customer" means | Key data |
|---|---|---|
| Sales | a prospect or account | segment, owner, pipeline stage |
| Billing | a payer | tax id, payment terms, credit limit |
| Shipping | a recipient | addresses, delivery windows |
| Support | a requester | tickets, SLA tier |

Each context keeps its own model. It shares only an identifier (`CustomerId`) and published events.

### Context mapping

How contexts relate to each other is a design decision, not an accident:

| Relationship | Meaning | Typical implementation |
|---|---|---|
| Customer / Supplier | downstream needs drive upstream priorities | versioned API, contract tests |
| Conformist | downstream just accepts upstream's model | direct use of upstream DTOs |
| Anti-corruption layer (ACL) | downstream translates, to protect its own model | adapter + mapper around a legacy system |
| Open host service / Published language | upstream offers a stable public protocol | documented REST or event schema (Avro/Protobuf) |
| Shared kernel | small shared code, owned jointly | shared library, use sparingly |

An ACL is the tool I use most when I integrate a legacy ERP or a third-party API. Their concepts never leak past the adapter.

## Tactical design: aggregates

An aggregate protects **invariants**. These are rules that must be true after every committed change. Some examples: an order's total equals the sum of its lines. An order can't have more than 50 lines. A placed order can't be edited.

Vaughn Vernon's rules of aggregate design make a good checklist:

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

The key points: there are no public setters. The line list is never exposed in a way you can change. The `version` field gives optimistic concurrency, so two edits on the same order at the same time can't both win. And events are collected, to be published after the commit.

### How big should an aggregate be?

| Too big | Too small |
|---|---|
| `Customer` containing all orders | `OrderLine` as its own aggregate |
| loads thousands of rows to add one line | can't enforce "max 50 lines" or a consistent total |
| optimistic lock conflicts under concurrency | invariant spread across transactions |
| long transactions, lock contention | needs eventual consistency for rules that must be immediate |

Ask yourself: *which rules must be true at the moment of commit?* Only those rules justify putting things in the same aggregate. "The customer's lifetime value is updated" can be eventual. "The order total matches its lines" cannot.

## Domain events and reliable publication

Here's the trap. Saving the aggregate and publishing to Kafka touch two systems. A crash between them loses the event. Or it publishes an event for a change that was rolled back. The standard fix is the **transactional outbox**.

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

Spring Modulith gives you this out of the box. `@ApplicationModuleListener`, with its event publication registry, stores events and retries the ones that didn't finish. Consumers must be **idempotent**, because delivery is at-least-once. So store processed event ids, or use natural idempotency.

Keep **domain events** and **integration events** apart. Domain events are internal and rich, and they can change freely. Integration events are published to other contexts. They are versioned and part of a contract. Many teams map domain events to integration events in the outbox step.

## Cross-aggregate and cross-context workflows

Some business processes span several aggregates or services: place the order, reserve stock, charge payment, ship. For those, use a **saga**:

- **Choreography**: each context reacts to events and emits its own. This is simple for 2 to 3 steps. Beyond that, it gets hard to follow.
- **Orchestration**: a process manager (or Temporal / Camunda) sends commands and handles compensations. You get better visibility for long flows.

Compensation takes the place of rollback. If payment fails after stock was reserved, you emit `ReleaseStock`.

## How this guides microservice design

| DDD concept | Microservice decision |
|---|---|
| Bounded context | service (or module) boundary, team ownership, own database |
| Aggregate | unit of strong consistency, one local transaction |
| Domain / integration event | async contract between services |
| ACL | adapter that protects your model from another service or vendor |
| Ubiquitous language | API and event names that business people recognize |

A common mistake is to cut services by **entity** (`CustomerService`, `ProductService`, `OrderService`) instead of by **capability**. Entity services turn into chatty CRUD wrappers. They need distributed transactions for every use case. Services cut by context keep most use cases local.

## Production story

An e-commerce team had a `Cart` aggregate. It also held inventory reservations, promotions, and the customer's loyalty balance. During flash sales, thousands of carts tried to update the same product stock rows. That caused optimistic lock failures and timeouts. And any promo change meant deploying the cart service.

They split the model along the real invariants. Cart kept only the lines, and the prices captured when items were added. Inventory became its own context, with a `StockItem` aggregate per SKU and warehouse. Stock was reserved asynchronously on `OrderPlaced`, with a short reservation TTL. Promotions became a separate context, queried through an ACL at pricing time. During the next sale, lock conflicts dropped sharply. A small percentage of orders now ended in `StockRejected`. The business accepted that, with an apology email and a coupon. It was a conscious trade: strict consistency for availability.

## Common follow-ups

- **"Can one transaction ever touch two aggregates?"** It is a guideline. Inside one service and one database, you can. But it couples them and adds contention. Prefer events, unless the business truly needs atomicity. And then ask yourself whether they are really one aggregate.
- **"Entity vs value object?"** Entities have an identity that stays the same through change (`Order`). Value objects are defined by their values. They are immutable and replaceable (`Money`, `Address`). Use records for value objects.
- **"How do you find bounded contexts?"** Run event storming workshops with domain experts. Look for places where the language changes, where owners differ, and where things change at different speeds.
- **"Is DDD worth it for CRUD?"** Strategic DDD (contexts, language) almost always helps. Tactical patterns (aggregates, events) are only worth it where there are real rules.
- **"How do you query across aggregates?"** Use read models or CQRS projections built from events. Don't bloat aggregates just to make reading easier.

## Pitfalls

- One shared canonical model for the whole company.
- Huge aggregates loaded eagerly, with JPA `@OneToMany` collections of thousands of rows.
- Object references between aggregates (`order.getCustomer().getAddress()`). They blur the boundaries and invite multi-aggregate transactions.
- Publishing events straight to Kafka inside the transaction, instead of through an outbox.
- Consumers that are not idempotent, and double-charge or double-reserve on redelivery.
- Anemic aggregates, where services set fields and nobody checks invariants.
- Distributed transactions (2PC/XA) across microservices instead of sagas.
