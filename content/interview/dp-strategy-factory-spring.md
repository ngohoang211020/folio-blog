---
title: How do you implement Strategy and Factory patterns idiomatically in Spring?
topic: design-patterns
kind: concept
difficulty: medium
tags: [strategy, factory, spring]
order: 20
spokenAnswer: >-
  Strategy encapsulates interchangeable algorithms behind one interface, for example different discount or shipping
  calculations. In Spring I make each strategy a bean implementing the interface, and inject them all as a Map of bean
  name to strategy, or a List, and build a lookup by a key the strategy exposes. That acts as the factory, so there's no
  switch statement and adding a new strategy means adding one class. Spring itself is full of factories, BeanFactory and
  FactoryBean, and static factory methods like List.of or Duration.ofSeconds are the simplest form. I'd avoid a strategy
  when there are only two branches that rarely change; an if is more readable.
createdAt: 2026-12-13T00:00:00.000Z
---

```java
public interface ShippingStrategy {
    Carrier carrier();
    Money cost(Parcel p);
}

@Component class GhnShipping implements ShippingStrategy { ... }
@Component class FedexShipping implements ShippingStrategy { ... }

@Component
class ShippingStrategyFactory {
    private final Map<Carrier, ShippingStrategy> byCarrier;

    ShippingStrategyFactory(List<ShippingStrategy> strategies) {
        this.byCarrier = strategies.stream()
            .collect(Collectors.toUnmodifiableMap(ShippingStrategy::carrier, Function.identity()));
    }

    ShippingStrategy get(Carrier c) {
        var s = byCarrier.get(c);
        if (s == null) throw new IllegalArgumentException("No strategy for " + c);
        return s;
    }
}
```

- Duplicate keys fail at startup (`toUnmodifiableMap` throws) — good fail-fast behavior.
- Alternatives: `Map<String, ShippingStrategy>` (bean name → bean) injected directly; Java `enum` with abstract methods for tiny cases; sealed interfaces + `switch` pattern matching (Java 21) when the set is closed.

**Related patterns:** Template Method (`JdbcTemplate`, `RestTemplate` callbacks), Chain of Responsibility (servlet filters, `HandlerInterceptor`), Observer (`ApplicationEventPublisher`).
