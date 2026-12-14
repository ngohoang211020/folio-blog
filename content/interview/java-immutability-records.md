---
title: How do you design an immutable class, and where do records fit?
topic: core-java
kind: concept
difficulty: medium
tags: [immutability, records, design, thread-safety, value-objects, java-memory-model]
order: 30
spokenAnswer: >-
  An immutable class is one whose visible state can't change after construction. To get there, I make every field
  private and final and set it once in the constructor. I give no setters. I make the class final, or give it a private
  constructor with factory methods, so a subclass can't add mutable state. I make defensive copies of mutable inputs,
  and I never hand out references to my internal mutable objects. I also avoid leaking this from the constructor. The
  payoff is big. Immutable objects are thread-safe without locks, because the Java Memory Model guarantees that final
  fields are visible once the constructor finishes. You can share and cache them freely, and they make reliable hash map
  keys. Records, final since Java 16, are the language feature for this. A record gives me private final fields, a
  canonical constructor, accessors, and equals, hashCode and toString from the components. I can validate and normalize
  inside a compact constructor. The catch is that records are only shallowly immutable. So I copy collections with List
  dot copyOf. I use records for DTOs, value objects, events, query results and composite keys. I combine them with
  sealed interfaces for algebraic data types. I don't use them for JPA entities, which need a no arg constructor,
  proxies and mutable state.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Immutability is a **design decision that removes whole classes of bugs**: race conditions, aliasing, broken hash keys, and defensive locking. In Java, you get it with `final` fields, no mutators, no subclass loopholes, and defensive copies. Records (Java 16+) make it the cheap default for data carriers. But they are **shallow**. You still have to make collection and array components deeply immutable yourself.

## The checklist

| Rule | Why | Common slip |
|---|---|---|
| All fields `private final` | Set once; JMM final-field visibility guarantee | A non-final field "that we never change" |
| No setters or mutating methods | State is fixed after construction | A `reset()` added later for tests |
| Class `final` (or private ctor + factories) | A subclass can't override accessors or add mutable state | An open class in a public library |
| Defensive copy of mutable inputs | The caller can't change your internals after passing them in | Storing the caller's `ArrayList` directly |
| No mutable internals escaping | Callers can't change state through getters | Returning the internal `Date` or array |
| Don't leak `this` in the constructor | Others could see a half-built object | Registering a listener in the constructor |
| Use immutable field types | `Instant`, `LocalDate`, `BigDecimal`, `String` | `java.util.Date`, `Calendar` |

## A hand-written immutable class

```java
public final class Shipment {
    private final String id;
    private final List<Parcel> parcels;     // Parcel is itself immutable
    private final Instant createdAt;

    public Shipment(String id, List<Parcel> parcels, Instant createdAt) {
        this.id = Objects.requireNonNull(id);
        this.parcels = List.copyOf(parcels);    // defensive copy, rejects nulls, unmodifiable
        this.createdAt = Objects.requireNonNull(createdAt);
    }

    public String id() { return id; }
    public List<Parcel> parcels() { return parcels; }   // safe: already unmodifiable
    public Instant createdAt() { return createdAt; }

    // "wither": returns a new instance instead of mutating
    public Shipment withParcel(Parcel p) {
        var copy = new ArrayList<>(parcels);
        copy.add(p);
        return new Shipment(id, copy, createdAt);
    }
}
```

Look at `List.copyOf` vs `Collections.unmodifiableList`. The second one is a **view**. If the caller still holds the original list and changes it, your object changes too. `List.copyOf` makes a real copy. And if the list is already immutable, it returns the same instance. So it is cheap to call again and again.

## Why immutable objects are thread-safe: the JMM part

```mermaid
sequenceDiagram
    participant W as Writer thread
    participant H as Heap
    participant R as Reader thread
    W->>H: new Money(10, EUR) writes final fields
    Note over W,H: freeze action at end of constructor
    W->>H: publish reference (even via a plain non-volatile field)
    R->>H: read reference
    H-->>R: guaranteed to see amount=10, currency=EUR
```

JLS 17.5 gives final fields a special guarantee. Assume `this` does not escape during construction. Then any thread that sees a reference to the object also sees the correct values of its final fields. It **also** sees everything reachable through them, as of the end of the constructor. No `volatile` or locks needed. Non-final fields have no such guarantee under a data race. A reader could see the reference but still read default values (`null`, 0). That is why immutable objects are safe to publish through caches, static fields, or messages.

Immutability does not make *compound* operations atomic. To replace an immutable snapshot, you still need a `volatile` field or an `AtomicReference`:

```java
private final AtomicReference<Config> config = new AtomicReference<>(Config.defaults());

void update(UnaryOperator<Config> change) {
    config.updateAndGet(change);    // CAS loop: copy-on-write of an immutable value
}
```

## Records

```java
public record Money(BigDecimal amount, Currency currency) {
    public Money {                                   // compact canonical constructor
        Objects.requireNonNull(amount, "amount");
        Objects.requireNonNull(currency, "currency");
        if (amount.scale() > currency.getDefaultFractionDigits())
            throw new IllegalArgumentException("Too many decimals for " + currency);
        amount = amount.setScale(currency.getDefaultFractionDigits()); // normalize before assignment
    }
    public static Money of(String amount, String ccy) {
        return new Money(new BigDecimal(amount), Currency.getInstance(ccy));
    }
    public Money plus(Money other) {
        if (!currency.equals(other.currency)) throw new IllegalArgumentException("currency mismatch");
        return new Money(amount.add(other.amount), currency);
    }
}

public record Order(String id, List<OrderLine> lines) {
    public Order { lines = List.copyOf(lines); }      // shallow by default: copy collections
}
```

Here is what a record gives you:

- A `private final` field for each component, and a public accessor like `amount()` (no `get` prefix).
- A canonical constructor. The compact form lets you validate and reassign parameters before the implicit field assignment.
- `equals`/`hashCode`/`toString` built from all components.
- It is implicitly `final`, extends `java.lang.Record`, and can't declare extra instance fields.
- It can implement interfaces and have static fields and methods, nested types, and custom methods.
- Special serialization: deserialization always goes through the canonical constructor. So nobody can bypass validation (unlike classic `Serializable` classes).

### Records + sealed interfaces = algebraic data types

```java
public sealed interface PaymentResult permits Approved, Declined, Pending {}
public record Approved(String authCode) implements PaymentResult {}
public record Declined(String reason) implements PaymentResult {}
public record Pending(Duration retryAfter) implements PaymentResult {}

String describe(PaymentResult r) {
    return switch (r) {                                 // exhaustive: no default needed (Java 21)
        case Approved(var code)   -> "approved " + code;  // record deconstruction pattern
        case Declined(var reason) -> "declined: " + reason;
        case Pending(var after)   -> "retry in " + after.toSeconds() + "s";
    };
}
```

Add a new variant, and every switch that no longer covers all cases fails to compile. That is a strong safety net for domain modeling.

## Where records fit (and where not)

| Good fit | Poor fit | Why |
|---|---|---|
| REST DTOs (Jackson 2.12+ supports records) | JPA entities | Entities need a no-arg ctor, mutable state, and lazy proxies (subclassing) |
| Kafka / domain events | Builders with many optional fields | A canonical ctor with 15 params is hard to read; add a builder or use a class |
| Value objects (`Money`, `EmailAddress`) | Types that need inheritance | Records are final and can't extend classes |
| Composite map keys, `groupingBy` keys | Objects with identity and a lifecycle | Equality is by value, not identity |
| Spring `@ConfigurationProperties` (constructor binding) | Classes with derived cached fields | Extra instance fields are not allowed |
| JPA projections / `@Embeddable` (Hibernate 6.2+) | Large arrays as components | Arrays compare by reference in equals |

## Costs and how to manage them

- **Allocation**: every change creates a new object. But young-generation allocation is just a pointer bump, and short-lived objects die cheaply. Escape analysis can even remove some allocations completely. It only matters in very hot loops, so measure first.
- **Deep copies of big collections**: use persistent data structures (Vavr, PCollections). Or design your code so big collections are built once.
- **Ergonomics**: withers are verbose. Derived record creation (`with` expressions) is a proposed future Java feature. It is not available yet in Java 21.

## Production story

A configuration object for feature flags was a mutable singleton. A refresh thread updated its fields one by one while request threads read them. Sometimes a request saw the new `enabled=true` together with the old `rolloutPercent=0`. That torn state never existed in the config server. It caused a brief 100% rollout of a feature. We turned the config into a record, with `List.copyOf`/`Map.copyOf` for nested collections. Then we swapped it atomically through a `volatile` reference. Now readers always see a consistent snapshot, with no locks on the hot path.

## Common follow-ups

- **"Is `String` immutable?"** Yes. It caches its hash in a non-final field. That is a harmless data race, because any thread that computes it gets the same value. "Effectively immutable" is fine when the change is idempotent and invisible.
- **"Can reflection break immutability?"** Plain reflection with `setAccessible(true)` can change `final` instance fields of normal classes. It can't do that for records or hidden classes. JDK modules also block deep reflection into `java.*` by default.
- **"Records and Lombok `@Value`?"** The result is very similar. Records are part of the language, work with pattern matching, and have safer serialization. Lombok is still useful for builders.
- **"Records and JSON?"** Jackson maps components through the canonical constructor. With Spring Boot 3, it works out of the box.
- **"Unmodifiable vs immutable?"** Unmodifiable means *you* can't change it through this reference. Immutable means *nobody* can change it.

## Pitfalls

- Records that hold a `List`, an array, or a `Date` without copying it.
- Using `Collections.unmodifiableList(callerList)` as if it were a copy.
- Overriding a record accessor to return something different from the field. That breaks what `equals` and deconstruction expect.
- Doing heavy work or I/O in compact constructors.
- Records as JPA entities.
- Forgetting that an immutable object still needs a safely published reference. Use `final`, `volatile`, or a concurrent structure.
