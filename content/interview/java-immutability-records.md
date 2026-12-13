---
title: How do you design an immutable class, and where do records fit?
topic: core-java
kind: concept
difficulty: medium
tags: [immutability, records, design]
order: 30
spokenAnswer: >-
  An immutable class has final fields set once in the constructor, no setters, is final or has a private
  constructor so subclasses can't add mutability, and makes defensive copies of mutable inputs and outputs like
  lists or dates. Immutability gives me thread safety for free, safe sharing and caching, and good hash keys.
  Records, since Java 16, give me a concise transparent data carrier with final fields, a canonical constructor,
  and generated equals, hashCode and toString. They are shallowly immutable, so I still copy collections in a
  compact constructor with List.copyOf. I use records for DTOs, value objects and events, but not for JPA entities,
  which need a no-arg constructor and mutable state.
createdAt: 2026-12-13T00:00:00.000Z
---

## Checklist

- `final` class (or private constructor + factories).
- All fields `private final`.
- No setters / mutators; "withers" return new instances.
- Defensive copies of mutable inputs **and** getters (`List.copyOf`, `new Date(d.getTime())`).
- Don't leak `this` from the constructor.

## Records

```java
public record Money(BigDecimal amount, Currency currency) {
    public Money {                       // compact canonical constructor
        Objects.requireNonNull(amount);
        if (amount.scale() > currency.getDefaultFractionDigits())
            throw new IllegalArgumentException("bad scale");
    }
    public Money plus(Money o) { return new Money(amount.add(o.amount), currency); }
}

public record Order(String id, List<Line> lines) {
    public Order { lines = List.copyOf(lines); } // shallow → copy collections
}
```

| Good fit | Poor fit |
|---|---|
| DTOs, API responses, Kafka events, value objects, composite map keys | JPA entities (proxies, no-arg ctor, mutable), types needing inheritance |

**Follow-up:** Why are immutable objects thread-safe? (Final field semantics in the JMM guarantee visibility of fields after construction without synchronization.)
