---
title: How do you design an immutable class, and where do records fit?
topic: core-java
kind: concept
difficulty: medium
tags: [immutability, records, design, thread-safety, value-objects, java-memory-model]
order: 30
spokenAnswer: >-
  An immutable class is one whose observable state cannot change after construction. To get there I make every field
  private and final and set it once in the constructor, I provide no setters, I make the class final or give it a
  private constructor with factory methods so a subclass cannot add mutable state, and I make defensive copies of
  mutable inputs and never hand out references to my internal mutable objects. I also avoid leaking this from the
  constructor. The payoff is big: immutable objects are thread-safe without locks because the Java Memory Model
  guarantees that final fields are visible once the constructor finishes, they can be shared and cached freely, and
  they make reliable hash map keys. Records, final since Java 16, are the language feature for this. A record gives
  me private final fields, a canonical constructor, accessors, and equals, hashCode and toString from the components,
  and I can validate and normalize inside a compact constructor. The catch is that records are only shallowly
  immutable, so I copy collections with List.copyOf. I use records for DTOs, value objects, events, query results and
  composite keys, and I combine them with sealed interfaces for algebraic data types. I do not use them for JPA
  entities, which need a no-arg constructor, proxies and mutable state.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Immutability is a **design decision that removes whole classes of bugs**: race conditions, aliasing, broken hash keys, defensive locking. In Java you get it by `final` fields + no mutators + no subclass loopholes + defensive copies. Records (Java 16+) make it the cheap default for data carriers, but they are **shallow**: you still own the deep-immutability of collection and array components.

## The checklist

| Rule | Why | Common slip |
|---|---|---|
| All fields `private final` | Assigned once; JMM final-field visibility guarantee | Non-final field "that we never change" |
| No setters or mutating methods | State fixed after construction | A `reset()` added later for tests |
| Class `final` (or private ctor + factories) | Subclass cannot override accessors or add mutable state | Open class in a public library |
| Defensive copy of mutable inputs | Caller cannot mutate your internals after passing them | Storing the caller's `ArrayList` directly |
| No mutable internals escaping | Callers cannot mutate via getters | Returning the internal `Date` or array |
| Don't leak `this` in constructor | Others could see a half-built object | Registering a listener in the constructor |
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

Note `List.copyOf` vs `Collections.unmodifiableList`: the latter is a **view**; if the caller still holds the original list and mutates it, your object changes. `List.copyOf` makes a real copy (and returns the same instance if it is already an immutable list, so it is cheap to call repeatedly).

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

JLS 17.5 gives final fields a special guarantee: if `this` does not escape during construction, any thread that sees a reference to the object sees the correctly initialized values of its final fields **and** everything reachable through them as of the end of the constructor, without `volatile` or locks. Non-final fields have no such guarantee under a data race: a reader could see the reference but default values (`null`, 0). That is why immutable objects are safe to publish through caches, static fields or messages.

Immutability does not make *compound* operations atomic. Replacing an immutable snapshot still needs a `volatile` field or `AtomicReference`:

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

What a record gives you:

- `private final` field per component, public accessor `amount()` (no `get` prefix).
- Canonical constructor; the compact form lets you validate and reassign parameters before the implicit field assignment.
- `equals`/`hashCode`/`toString` derived from all components.
- Implicitly `final`, extends `java.lang.Record`, cannot declare extra instance fields.
- Can implement interfaces, have static fields and methods, nested types, and custom methods.
- Special serialization: deserialization always goes through the canonical constructor, so validation cannot be bypassed (unlike classic `Serializable` classes).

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

Add a new variant and every non-exhaustive switch fails to compile: a strong safety net for domain modelling.

## Where records fit (and where not)

| Good fit | Poor fit | Why |
|---|---|---|
| REST DTOs (Jackson 2.12+ supports records) | JPA entities | Need no-arg ctor, mutable state, lazy proxies (subclassing) |
| Kafka / domain events | Builders with many optional fields | Canonical ctor with 15 params is unreadable; add a builder or use a class |
| Value objects (`Money`, `EmailAddress`) | Types needing inheritance | Records are final and cannot extend classes |
| Composite map keys, `groupingBy` keys | Objects with identity and lifecycle | Equality is by value, not identity |
| Spring `@ConfigurationProperties` (constructor binding) | Classes with derived cached fields | Extra instance fields are not allowed |
| JPA projections / `@Embeddable` (Hibernate 6.2+) | Large arrays as components | Arrays compare by reference in equals |

## Costs and how to manage them

- **Allocation**: every change creates a new object. Young-generation allocation is a pointer bump and short-lived objects die cheaply, and escape analysis can eliminate some allocations entirely. It matters only in very hot loops; measure.
- **Deep copies of big collections**: use persistent data structures (Vavr, PCollections) or design so that big collections are built once.
- **Ergonomics**: withers are verbose; derived record creation (`with` expressions) is a proposed future Java feature, not available yet in Java 21.

## Production story

A configuration object for feature flags was a mutable singleton. A refresh thread updated fields one by one while request threads read them. Occasionally a request saw the new `enabled=true` with the old `rolloutPercent=0`, a torn state that never existed in the config server, causing a brief 100% rollout of a feature. We turned the config into a record with `List.copyOf`/`Map.copyOf` for nested collections and swapped it atomically through a `volatile` reference. Readers now always see a consistent snapshot, without any locks on the hot path.

## Common follow-ups

- **"Is `String` immutable?"** Yes, and it caches its hash in a non-final field. That is a benign data race: any thread computing it gets the same value. Effectively immutable is fine when the mutation is idempotent and invisible.
- **"Can reflection break immutability?"** Plain reflection can modify `final` instance fields of normal classes with `setAccessible(true)`, but not of records or hidden classes; JDK modules also block deep reflection into `java.*` by default.
- **"Records and Lombok `@Value`?"** Very similar outcome; records are language-level, work with pattern matching and have safer serialization. Lombok remains useful for builders.
- **"Records and JSON?"** Jackson maps components through the canonical constructor; with Spring Boot 3 it works out of the box.
- **"Unmodifiable vs immutable?"** Unmodifiable means *you* cannot change it through this reference; immutable means *nobody* can change it.

## Pitfalls

- Records holding `List`/arrays/`Date` without copying.
- Using `Collections.unmodifiableList(callerList)` as if it were a copy.
- Overriding a record accessor to return something different from the field, which breaks the `equals`/deconstruction expectations.
- Doing heavy work or I/O in compact constructors.
- Records as JPA entities.
- Forgetting that immutable does not mean the reference holding it is safely published; use `final`, `volatile` or a concurrent structure.
