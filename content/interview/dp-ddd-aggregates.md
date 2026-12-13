---
title: Explain DDD bounded contexts, aggregates and domain events. How do they help microservice design?
topic: design-patterns
kind: concept
difficulty: hard
tags: [ddd, aggregates, bounded-context]
order: 90
spokenAnswer: >-
  A bounded context is a boundary in which a model and its language are consistent. Customer means something different
  in billing than in shipping, and that's fine as long as each context owns its model. Inside a context, an aggregate is a
  cluster of objects treated as one consistency unit with a root entity, like Order with its order lines. All changes go
  through the root, which enforces invariants, and one transaction modifies one aggregate. Other aggregates are referenced
  by id, not object references. When something important happens, the aggregate emits a domain event like OrderPlaced,
  and other aggregates or contexts react asynchronously, which gives eventual consistency between them. For microservices,
  bounded contexts are the best candidates for service boundaries, and the one-aggregate-per-transaction rule tells you
  where strong consistency is really needed.
createdAt: 2026-12-13T00:00:00.000Z
---

## Building blocks
- **Bounded context**: model + ubiquitous language + team ownership. Integrate via context mapping (anti-corruption layer, published language, events).
- **Aggregate**: consistency boundary; root enforces invariants; reference others **by id**; keep it small.
- **Domain event**: past-tense fact (`OrderPlaced`), published after commit (outbox).
- **Value object**: immutable, equality by value (`Money`, `Address`).

```java
public class Order {                                   // aggregate root
    private final OrderId id;
    private final List<OrderLine> lines = new ArrayList<>();
    private OrderStatus status = OrderStatus.DRAFT;
    private final List<DomainEvent> events = new ArrayList<>();

    public void addLine(ProductId p, int qty, Money price) {
        if (status != OrderStatus.DRAFT) throw new IllegalStateException("order locked");
        if (lines.size() >= 50) throw new TooManyLinesException();   // invariant
        lines.add(new OrderLine(p, qty, price));
    }

    public void place() {
        if (lines.isEmpty()) throw new EmptyOrderException();
        status = OrderStatus.PLACED;
        events.add(new OrderPlaced(id, total()));
    }
}
```

**Rule of thumb:** one transaction = one aggregate; cross-aggregate rules → domain events + eventual consistency (or a saga across contexts).
