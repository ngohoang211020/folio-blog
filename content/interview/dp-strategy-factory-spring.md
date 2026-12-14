---
title: How do you implement Strategy and Factory patterns idiomatically in Spring?
topic: design-patterns
kind: concept
difficulty: medium
tags: [strategy, factory, spring, dependency-injection, sealed-interfaces, open-closed]
order: 20
spokenAnswer: >-
  Strategy puts interchangeable algorithms behind one interface, and lets the caller pick one at runtime. For example,
  different shipping cost or discount calculations. In Spring, I make each strategy a bean that implements the
  interface and exposes the key it handles, like a carrier enum. Then I inject all of them as a List. In the constructor
  of a small registry, I build an immutable map from key to strategy. That registry is the factory. There is no switch
  statement. Adding a carrier means adding one class. If two beans claim the same key, the map collector throws at
  startup. So the misconfiguration fails fast, not in production. Spring can also inject a Map of bean name to bean
  directly, but I prefer typed keys over bean name strings. For variations that are really configuration, like turning a
  strategy on per tenant, I combine this with properties or feature flags. Spring itself is full of factories. There is
  BeanFactory, FactoryBean, and ObjectProvider, and Bean methods are the factory I write most often. I would not use a
  strategy for two stable branches. A plain if is easier to read. And when the set of cases is closed and owned by me, a
  Java 21 sealed interface with a pattern matching switch gives me compile time exhaustiveness instead.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **Strategy**: one interface, many interchangeable implementations, chosen at runtime.
- **Factory (registry)**: something that maps a runtime key to the right strategy.
- **Spring idiom**: every strategy is a bean that declares its key. Inject `List<Strategy>`. Build an immutable `Map<Key, Strategy>` once at startup. Fail fast on duplicates or gaps. New behavior means a new class, with zero edits anywhere else.
- **Alternatives**: `Map<String, Strategy>` injection by bean name, enum-based strategies, sealed interfaces with pattern matching, or a plain `if` when there are two stable branches.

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

This is fine for small, stable logic. It becomes a problem when each branch has its own dependencies (HTTP clients, config, caches), its own tests, and its own change schedule. Then every new carrier edits one shared method.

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

Why this shape?

- **Typed key** (the `Carrier` enum) instead of bean-name strings. The compiler catches refactoring mistakes and typos.
- **Fail fast**: a duplicate or missing strategy breaks app startup. A `@SpringBootTest` context test catches that in CI.
- **Each strategy owns its dependencies**: the FedEx client is not injected into code that never calls FedEx.
- **Immutable map**: reads are thread-safe with no locking, and you build it once.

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

It is quick, with no boilerplate. But the key is a string tied to bean names. That is fine for internal tooling. For domain logic, prefer typed keys. And never pass raw user input as a bean name without validating it.

### Ordered chain: first strategy that supports the input

Sometimes the choice depends on several attributes (amount, country, method). Then use `supports()` and an order:

```java
public interface FraudRule {
    boolean appliesTo(Payment p);
    RiskScore evaluate(Payment p);
}

@Component @Order(10) class VelocityRule implements FraudRule { ... }
@Component @Order(20) class GeoMismatchRule implements FraudRule { ... }
// Spring sorts List<FraudRule> by @Order / Ordered
```

This starts to look like Chain of Responsibility. It is useful for rules engines, payment routing, or picking the first matching handler.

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

Combine this with the registry: `registry.get(props.strategyByTenant().getOrDefault(tenant, "flat"))`. At startup, check that every configured name exists. To switch at runtime without a redeploy, use a feature-flag service (OpenFeature, LaunchDarkly, Unleash) as the source of the key.

### Composite strategy

Sometimes you want **all** the strategies, not just one. For example, every `DiscountPolicy` makes an offer, and the best one wins.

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

Here the data type drives the choice, not a key. If you add a case and forget to handle it, the compiler gives you an error. This works best when the cases are part of **your** model, and only a few code paths switch over them.

### Enum with behaviour

```java
enum RoundingPolicy {
    BANKERS { BigDecimal apply(BigDecimal v) { return v.setScale(2, RoundingMode.HALF_EVEN); } },
    UP      { BigDecimal apply(BigDecimal v) { return v.setScale(2, RoundingMode.UP); } };
    abstract BigDecimal apply(BigDecimal v);
}
```

This is ideal for tiny, stateless strategies with no dependencies. It breaks down once a strategy needs injected collaborators.

## Comparison

| Approach | Adding a case | Compile-time completeness | Dependencies per strategy | Best for |
|---|---|---|---|---|
| `switch` on enum | edit the method | yes (switch on enum/sealed) | shared | small, stable logic |
| Registry of beans (typed key) | add a class | startup check | yes | integrations, per-variant deps |
| `Map<String, Bean>` | add a class | no | yes | quick internal tooling |
| Ordered `supports()` chain | add a class + order | no | yes | rule engines, routing |
| Sealed + pattern switch | add a record + update switches | yes | shared | closed domain models |
| Enum with behavior | add a constant | yes | none | tiny stateless policies |

## Spring's own factories

- `BeanFactory` / `ApplicationContext`: the container, an abstract factory of every bean.
- `@Bean` methods: hand-written factory methods for third-party objects.
- `FactoryBean<T>`: hides complex creation logic, e.g. the older `LocalSessionFactoryBean`.
- `ObjectProvider<T>`: lazy, optional, or prototype lookup. `stream()` and `orderedStream()` also give you all candidates.
- `ServiceLocatorFactoryBean`: generates an implementation of a factory interface that looks beans up by name. You rarely need it now.

You can see related patterns in Spring too. **Template Method** (`JdbcTemplate`, `TransactionTemplate` callbacks). **Chain of Responsibility** (servlet filters, `HandlerInterceptor`, the Spring Security filter chain). **Observer** (`ApplicationEventPublisher`, `@EventListener`).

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

Each strategy also gets its own focused unit test. Then one `@SpringBootTest` (or a slice with just these beans) checks that the real wiring is complete.

## Production story

A checkout service chose payment routing with a `switch` over country plus method. It sat inside a 300-line method with nested conditions. To add a new local wallet for one market, you had to edit that method and redeploy the whole checkout. Once, a nested condition in the wrong order sent one market's card payments to the wrong acquirer for an hour. The team rewrote routing as a registry keyed by a `RouteKey(country, method)` record. Each acquirer became a strategy bean. A startup check made sure every supported country and method pair had exactly one route. Per-merchant routing overrides came from configuration, validated at boot. The next three wallet integrations shipped as separate pull requests. Each one only touched its own package.

## Common follow-ups

- **"Why not `@Qualifier` everywhere?"** Qualifiers pick a bean at **injection** time, which is static. Strategy selection happens per **request**, at runtime. So you need all the candidates and a lookup.
- **"How do you handle a default strategy?"** Add an explicit fallback in the registry (`getOrDefault`). Make the default a deliberate, named bean, not "whatever comes first".
- **"How do you add a strategy without redeploying?"** Strategies are code, so you deploy. But turning one on can be a flag or a config change. True runtime plugins need a scripting engine or a separate service, and that is rarely worth it.
- **"Strategy vs State pattern?"** The structure is the same. In State, the object switches its own strategy as its internal state changes. In Strategy, the client chooses.

## Pitfalls

- Bean-name string keys passed straight from request parameters.
- A registry that returns `null` for unknown keys, causing NPEs far from the real cause.
- Strategies that keep mutable per-request state in fields (they are singletons).
- Turning two stable branches into five classes.
- Relying on `List` injection order without `@Order`, and then depending on "first match".
- No context test, so a customer is the one who finds the missing strategy.
