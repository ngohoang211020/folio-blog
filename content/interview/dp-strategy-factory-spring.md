---
title: How do you implement Strategy and Factory patterns idiomatically in Spring?
topic: design-patterns
kind: concept
difficulty: medium
tags: [strategy, factory, spring, dependency-injection, sealed-interfaces, open-closed]
order: 20
spokenAnswer: >-
  Strategy encapsulates interchangeable algorithms behind one interface, for example different shipping cost or discount
  calculations, and lets the caller pick one at runtime. In Spring I make each strategy a bean that implements the
  interface and exposes the key it handles, like a carrier enum. Then I inject all of them as a List, and in the
  constructor of a small registry I build an immutable map from key to strategy. That registry is the factory. There is
  no switch statement, adding a carrier means adding one class, and if two beans claim the same key the map collector
  throws at startup, so the misconfiguration fails fast instead of in production. Spring can also inject a Map of bean
  name to bean directly, but I prefer typed keys over bean name strings. For variations that are really configuration,
  like turning a strategy on per tenant, I combine this with properties or feature flags. Spring itself is full of
  factories, BeanFactory, FactoryBean and ObjectProvider, and Bean methods are the factory I write most often. I would
  not use a strategy for two stable branches, a plain if is more readable, and when the set of cases is closed and owned
  by me, a Java 21 sealed interface with a pattern matching switch gives me compile time exhaustiveness instead.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **Strategy**: one interface, many interchangeable implementations, chosen at runtime.
- **Factory (registry)**: something that maps a runtime key to the right strategy.
- **Spring idiom**: every strategy is a bean that declares its key; inject `List<Strategy>`, build an immutable `Map<Key, Strategy>` once at startup, fail fast on duplicates or gaps. New behaviour = new class, zero edits elsewhere.
- **Alternatives**: `Map<String, Strategy>` injection by bean name, enum-based strategies, sealed interfaces with pattern matching, or plain `if` when there are two stable branches.

## The baseline: switch on type

```java
Money cost(Parcel p, Carrier c) {
    return switch (c) {
        case GHN   -> /* 40 lines of GHN rules */ ...;
        case FEDEX -> /* 60 lines, calls FedEx rate API */ ...;
        case DHL   -> ...;
    };
}
```

This is fine for small, stable logic. It becomes a problem when each branch has its own dependencies (HTTP clients, config, caches), its own tests, and changes on its own schedule, because every new carrier edits a shared method.

## Idiomatic Spring implementation

```java
public enum Carrier { GHN, FEDEX, DHL }

public interface ShippingStrategy {
    Carrier carrier();                       // the key this strategy handles
    Money cost(Parcel parcel);
}

@Component
class GhnShipping implements ShippingStrategy {
    public Carrier carrier() { return Carrier.GHN; }
    public Money cost(Parcel p) { return Money.vnd(15_000 + 5_000L * p.weightKgRoundedUp()); }
}

@Component
class FedexShipping implements ShippingStrategy {
    private final FedexRateClient client;    // each strategy has its own dependencies
    FedexShipping(FedexRateClient client) { this.client = client; }
    public Carrier carrier() { return Carrier.FEDEX; }
    public Money cost(Parcel p) { return client.quote(p); }
}

@Component
class ShippingStrategies {                   // the factory / registry
    private final Map<Carrier, ShippingStrategy> byCarrier;

    ShippingStrategies(List<ShippingStrategy> strategies) {
        this.byCarrier = strategies.stream().collect(
            Collectors.toUnmodifiableMap(ShippingStrategy::carrier, Function.identity()));
        // toUnmodifiableMap throws IllegalStateException on duplicate keys: startup fails fast

        var missing = EnumSet.allOf(Carrier.class);
        missing.removeAll(byCarrier.keySet());
        if (!missing.isEmpty())
            throw new IllegalStateException("No shipping strategy for " + missing);
    }

    public ShippingStrategy forCarrier(Carrier c) {
        return byCarrier.get(c);             // safe: completeness checked at startup
    }
}

@Service
class QuoteService {
    private final ShippingStrategies strategies;
    QuoteService(ShippingStrategies strategies) { this.strategies = strategies; }

    public Money quote(Parcel p, Carrier c) {
        return strategies.forCarrier(c).cost(p);
    }
}
```

Why this shape:

- **Typed key** (`Carrier` enum) instead of bean-name strings, so refactoring and typos are caught by the compiler.
- **Fail fast**: duplicate or missing strategies break application startup, which a `@SpringBootTest` context test catches in CI.
- **Each strategy owns its dependencies**: the FedEx client is not injected into code that never calls FedEx.
- **Immutable map**: thread-safe reads with no locking, built once.

```mermaid
flowchart LR
  REQ["QuoteService.quote(parcel, FEDEX)"] --> REG[ShippingStrategies registry]
  REG -->|GHN| G[GhnShipping]
  REG -->|FEDEX| F[FedexShipping]
  REG -->|DHL| D[DhlShipping]
  F --> API[FedEx rate API]
```

## Variations and when to use them

### Map injection by bean name

```java
@Service
class ExportService {
    private final Map<String, Exporter> exporters;   // keys: bean names, e.g. "csv", "xlsx"
    ExportService(Map<String, Exporter> exporters) { this.exporters = exporters; }

    byte[] export(String format, Report r) {
        var e = exporters.get(format);
        if (e == null) throw new UnsupportedFormatException(format);
        return e.export(r);
    }
}

@Component("csv")  class CsvExporter  implements Exporter { ... }
@Component("xlsx") class XlsxExporter implements Exporter { ... }
```

Quick and zero-boilerplate, but the key is a string coupled to bean names. Fine for internal tooling; prefer typed keys for domain logic, and never pass raw user input as a bean name without validation.

### Ordered chain: first strategy that supports the input

When selection depends on several attributes (amount, country, method), use `supports()` and order:

```java
public interface FraudRule {
    boolean appliesTo(Payment p);
    RiskScore evaluate(Payment p);
}

@Component @Order(10) class VelocityRule implements FraudRule { ... }
@Component @Order(20) class GeoMismatchRule implements FraudRule { ... }
// Spring sorts List<FraudRule> by @Order / Ordered
```

This edges into Chain of Responsibility. Useful for rules engines, payment routing, or picking the first matching handler.

### Configuration-driven selection

```yaml
pricing:
  strategy-by-tenant:
    acme: tiered
    globex: flat
```

```java
@ConfigurationProperties("pricing")
record PricingProperties(Map<String, String> strategyByTenant) {}
```

Combine with the registry: `registry.get(props.strategyByTenant().getOrDefault(tenant, "flat"))`. Validate at startup that every configured name exists. For runtime switching without redeploy, use a feature-flag service (OpenFeature, LaunchDarkly, Unleash) as the key source.

### Composite strategy

Sometimes you want **all** strategies, not one: e.g. every `DiscountPolicy` contributes and the best wins.

```java
Money bestDiscount(Cart cart) {
    return policies.stream()
        .map(p -> p.discountFor(cart))
        .max(Comparator.naturalOrder())
        .orElse(Money.ZERO);
}
```

### Sealed interfaces (closed set, Java 21)

```java
sealed interface Shipment permits Domestic, International, Pickup {}
record Domestic(Parcel parcel, String province) implements Shipment {}
record International(Parcel parcel, String countryCode) implements Shipment {}
record Pickup(String storeId) implements Shipment {}

Money cost(Shipment s) {
    return switch (s) {
        case Domestic d      -> domesticRates.forProvince(d.province(), d.parcel());
        case International i -> intlRates.quote(i.countryCode(), i.parcel());
        case Pickup p        -> Money.ZERO;
    };
}
```

The data type, not a key, drives selection, and the compiler errors if you add a case and forget to handle it. Best when the cases are part of **your** model and few code paths switch over them.

### Enum with behaviour

```java
enum RoundingPolicy {
    BANKERS { BigDecimal apply(BigDecimal v) { return v.setScale(2, RoundingMode.HALF_EVEN); } },
    UP      { BigDecimal apply(BigDecimal v) { return v.setScale(2, RoundingMode.UP); } };
    abstract BigDecimal apply(BigDecimal v);
}
```

Ideal for tiny stateless strategies with no dependencies. Breaks down once a strategy needs injected collaborators.

## Comparison

| Approach | Adding a case | Compile-time completeness | Dependencies per strategy | Best for |
|---|---|---|---|---|
| `switch` on enum | edit method | yes (switch on enum/sealed) | shared | small, stable logic |
| Registry of beans (typed key) | add class | startup check | yes | integrations, per-variant deps |
| `Map<String, Bean>` | add class | no | yes | quick internal tooling |
| Ordered `supports()` chain | add class + order | no | yes | rule engines, routing |
| Sealed + pattern switch | add record + update switches | yes | shared | closed domain models |
| Enum with behaviour | add constant | yes | none | tiny stateless policies |

## Spring's own factories

- `BeanFactory` / `ApplicationContext`: the container, an abstract factory of every bean.
- `@Bean` methods: hand-written factory methods for third-party objects.
- `FactoryBean<T>`: encapsulates complex creation logic, e.g. older `LocalSessionFactoryBean`.
- `ObjectProvider<T>`: lazy, optional, or prototype lookup; `stream()` and `orderedStream()` also give you all candidates.
- `ServiceLocatorFactoryBean`: generates a factory interface implementation that looks beans up by name. Rarely needed now.

Related patterns visible in Spring: **Template Method** (`JdbcTemplate`, `TransactionTemplate` callbacks), **Chain of Responsibility** (servlet filters, `HandlerInterceptor`, Spring Security filter chain), **Observer** (`ApplicationEventPublisher`, `@EventListener`).

## Testing

```java
class ShippingStrategiesTest {
    @Test
    void failsFastOnDuplicateCarrier() {
        var a = new GhnShipping();
        var b = new GhnShipping();
        assertThatThrownBy(() -> new ShippingStrategies(List.of(a, b)))
            .isInstanceOf(IllegalStateException.class);
    }
}
```

Each strategy also gets its own focused unit test. A single `@SpringBootTest` (or a slice with just these beans) verifies the real wiring is complete.

## Production story

A checkout service picked payment routing with a `switch` over country plus method, inside a 300-line method with nested conditions. Adding a new local wallet for one market required editing that method and redeploying the whole checkout, and once a misordered nested condition sent one market's card payments to the wrong acquirer for an hour. The team rewrote routing as a registry keyed by a `RouteKey(country, method)` record, with each acquirer as a strategy bean and a startup check that every supported country and method pair had exactly one route. Routing overrides per merchant came from configuration validated at boot. The next three wallet integrations shipped as isolated pull requests, each touching only its own package.

## Common follow-ups

- **"Why not `@Qualifier` everywhere?"** Qualifiers select at **injection** time (static). Strategy selection happens per **request** at runtime, so you need all candidates and a lookup.
- **"How do you handle a default strategy?"** Explicit fallback in the registry (`getOrDefault`), and make the default a deliberate, named bean rather than "whatever is first".
- **"How do you add a strategy without redeploying?"** Strategies are code, so you deploy; but enabling it can be a flag or config change. True runtime plugins need a scripting engine or separate service, which is rarely worth it.
- **"Strategy vs State pattern?"** Same structure; in State the object switches its own strategy as its internal state changes, in Strategy the client chooses.

## Pitfalls

- Bean-name string keys passed straight from request parameters.
- Registry that returns `null` for unknown keys, causing NPEs far from the cause.
- Strategies holding mutable per-request state in fields (they are singletons).
- Abstracting two stable branches into five classes.
- Relying on `List` injection order without `@Order`, then depending on "first match".
- Forgetting a context test, so a missing strategy is discovered by a customer.
