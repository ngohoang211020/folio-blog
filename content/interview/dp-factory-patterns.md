---
title: Static factory method vs Factory Method vs Abstract Factory vs Builder — explain with Java examples.
topic: design-patterns
kind: concept
difficulty: easy
tags: [factory, builder, creational, static-factory, abstract-factory, factory-method, spring]
order: 70
spokenAnswer: >-
  They are all creational patterns but they solve different problems. A static factory method is simply a named static
  method that returns an instance, like List.of, Optional.of or Duration.ofSeconds. Compared to a constructor it can have
  a descriptive name, it can cache and reuse instances as Integer.valueOf does for small values, and it can return a
  subtype or a different implementation without the caller knowing, which is how EnumSet picks a regular or jumbo
  implementation. The Factory Method pattern from the Gang of Four is different, a base class declares an abstract
  creation method and subclasses decide which concrete class to create, Collection.iterator is the classic JDK example.
  Abstract Factory creates whole families of related objects through one interface, for example a cloud factory that
  returns a matching blob store and queue client for AWS or for GCP, so you never mix an S3 client with a Pub Sub one.
  Builder handles objects with many optional parameters, avoids telescoping constructors and lets you build an immutable
  object step by step, like HttpRequest.newBuilder. In Spring the container itself is the biggest factory, and the hooks
  I use most are Bean methods, FactoryBean and ObjectProvider. I avoid factories that have a single product and no
  variation, because then they are just indirection.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| Pattern | Problem it solves | Who decides the concrete type | JDK / Spring example |
|---|---|---|---|
| Static factory method | constructors are unnamed and always allocate | the static method | `List.of`, `Integer.valueOf`, `EnumSet.of`, `Path.of` |
| Factory Method (GoF) | a superclass algorithm needs an object whose type varies | the subclass, by overriding | `Collection.iterator()`, `AbstractApplicationContext.refreshBeanFactory` |
| Abstract Factory (GoF) | a family of related objects must be consistent | the chosen factory implementation | `DocumentBuilderFactory`, cloud SDK client factories |
| Builder (GoF) | many optional parameters, need immutability and readability | the caller, step by step | `HttpRequest.newBuilder()`, `Stream.builder()`, Lombok `@Builder` |

The first is an idiom (Effective Java item 1). The other three are Gang of Four patterns. In interviews, confusing "static factory method" with "Factory Method pattern" is the most common slip, so call out the difference explicitly.

## 1. Static factory method

```java
public final class Money {
    private static final Map<Currency, Money> ZEROS = new ConcurrentHashMap<>();

    private final BigDecimal amount;
    private final Currency currency;

    private Money(BigDecimal amount, Currency currency) {     // constructor hidden
        this.amount = amount;
        this.currency = currency;
    }

    public static Money of(String amount, String currencyCode) {   // descriptive name
        var currency = Currency.getInstance(currencyCode);
        return new Money(new BigDecimal(amount)
                .setScale(currency.getDefaultFractionDigits()), currency);
    }

    public static Money zero(Currency c) {                     // cached instance
        return ZEROS.computeIfAbsent(c, cur -> new Money(BigDecimal.ZERO, cur));
    }
}
```

Advantages over constructors:

- **Names**: `Money.zero(c)` versus `new Money(BigDecimal.ZERO, c)`. `BigInteger.probablePrime` beats an overloaded constructor.
- **Control over instances**: caching (`Integer.valueOf` caches at least −128 to 127, `Boolean.valueOf` returns constants), singletons, interning.
- **Return a subtype**: `EnumSet.noneOf` returns `RegularEnumSet` for up to 64 constants and `JumboEnumSet` beyond; `List.of` returns specialized immutable classes. Callers depend only on the interface.
- **Return type may not exist yet**: service-loader style factories (`ServiceLoader`, JDBC `DriverManager.getConnection`).

Downsides: classes with only private constructors cannot be subclassed (often a feature), and static factories are less discoverable in Javadoc. Naming conventions help: `of`, `from`, `valueOf`, `getInstance`, `newInstance`, `create`.

## 2. Factory Method (GoF)

A template algorithm in the base class needs a collaborator whose concrete type is decided by subclasses.

```java
public abstract class ReportExporter {
    // template method uses the factory method
    public final byte[] export(Report report) {
        try (ReportWriter writer = createWriter()) {      // factory method
            writer.header(report.title());
            report.rows().forEach(writer::row);
            return writer.toBytes();
        }
    }
    protected abstract ReportWriter createWriter();
}

public class CsvExporter extends ReportExporter {
    @Override protected ReportWriter createWriter() { return new CsvWriter(','); }
}

public class XlsxExporter extends ReportExporter {
    @Override protected ReportWriter createWriter() { return new XlsxWriter(); }
}
```

In the JDK, every `Collection` implements the factory method `iterator()`, and `AbstractList` builds its algorithms on top of it. In modern Java we often replace inheritance with composition: pass a `Supplier<ReportWriter>` into a single exporter class. That is the same idea with less coupling.

## 3. Abstract Factory

A family of products must vary together. Mixing them would be a bug.

```java
public interface CloudFactory {
    BlobStore blobStore();
    MessageQueue messageQueue();
    SecretStore secretStore();
}

final class AwsFactory implements CloudFactory {
    private final S3Client s3; private final SqsClient sqs; private final SecretsManagerClient sm;
    AwsFactory(S3Client s3, SqsClient sqs, SecretsManagerClient sm) { this.s3 = s3; this.sqs = sqs; this.sm = sm; }
    public BlobStore blobStore()       { return new S3BlobStore(s3); }
    public MessageQueue messageQueue() { return new SqsQueue(sqs); }
    public SecretStore secretStore()   { return new AwsSecretStore(sm); }
}

final class GcpFactory implements CloudFactory { /* GcsBlobStore, PubSubQueue, GcpSecretStore */ }
```

Client code depends only on `CloudFactory` and the product interfaces, so it cannot accidentally pair an S3 store with a Pub/Sub queue. `DocumentBuilderFactory.newInstance()` and JDBC's `Connection` (which creates matching `Statement`, `PreparedStatement`, `Blob` objects for one driver) follow the same shape.

In Spring, the abstract factory is often expressed with profiles or conditional configuration rather than a hand-written factory:

```java
@Configuration
@ConditionalOnProperty(name = "app.cloud", havingValue = "aws")
class AwsConfig {
    @Bean BlobStore blobStore(S3Client s3)       { return new S3BlobStore(s3); }
    @Bean MessageQueue messageQueue(SqsClient q) { return new SqsQueue(q); }
}
```

## 4. Builder

```java
public record Notification(String to, String subject, String body,
                           Priority priority, List<String> cc, Duration ttl) {

    public Notification {                       // validate once, in the canonical constructor
        Objects.requireNonNull(to);
        Objects.requireNonNull(body);
        cc = List.copyOf(cc);                   // defensive copy, stays immutable
    }

    public static Builder to(String to) { return new Builder(to); }   // required field up front

    public static final class Builder {
        private final String to;
        private String subject = "";
        private String body;
        private Priority priority = Priority.NORMAL;
        private final List<String> cc = new ArrayList<>();
        private Duration ttl = Duration.ofHours(24);

        private Builder(String to) { this.to = to; }
        public Builder subject(String s)    { this.subject = s; return this; }
        public Builder body(String b)       { this.body = b; return this; }
        public Builder urgent()             { this.priority = Priority.HIGH; return this; }
        public Builder cc(String address)   { this.cc.add(address); return this; }
        public Builder ttl(Duration d)      { this.ttl = d; return this; }
        public Notification build()         { return new Notification(to, subject, body, priority, cc, ttl); }
    }
}

var n = Notification.to("ops@acme.io").subject("Disk 90%").body("node-7").urgent().build();
```

Why: a constructor with six parameters, four optional, leads to telescoping overloads or `null` arguments whose meaning is unreadable at the call site. The builder gives named steps, defaults, and one validation point, and the result is immutable and thread-safe. Lombok `@Builder` generates this; `toBuilder = true` gives cheap "with" copies.

## Choosing between them

```mermaid
flowchart TD
  A[Need to create objects] --> B{Many optional params?}
  B -- yes --> BU[Builder]
  B -- no --> C{Family of related objects that must match?}
  C -- yes --> AF[Abstract Factory]
  C -- no --> D{Base-class algorithm needs a varying collaborator?}
  D -- yes --> FM["Factory Method or Supplier injection"]
  D -- no --> E{Need a name, caching or a subtype?}
  E -- yes --> SF[Static factory method]
  E -- no --> CT[Plain constructor]
```

## Factories in Spring

| Hook | Use it for |
|---|---|
| `@Bean` method | the everyday factory: build a third-party object with configuration |
| `FactoryBean<T>` | encapsulate complex creation, framework-level (e.g. MyBatis `SqlSessionFactoryBean`); `&name` fetches the factory itself |
| `ObjectProvider<T>` | lazy or optional lookup, prototype instances, avoiding circular dependencies |
| `ServiceLocatorFactoryBean` / `Map<String, T>` injection | runtime selection by key (see the strategy pattern) |
| `BeanFactory` / `ApplicationContext` | the container itself: an abstract factory of everything |

```java
@Configuration
class HttpConfig {
    @Bean
    RestClient paymentsClient(RestClient.Builder builder,          // Boot provides a prototype builder
                              @Value("${payments.url}") URI url) {
        return builder.baseUrl(url.toString())
                      .defaultHeader("Accept", "application/json")
                      .build();
    }
}
```

Note the layering: Spring's `@Bean` method (a factory) receives a `RestClient.Builder` (builder pattern) that Boot pre-configures with message converters and observation.

## Production story

A team generated invoices with a `new InvoicePdf(customer, lines, null, null, true, false, "EUR", null)` constructor. A swapped pair of booleans meant some invoices were rendered without VAT breakdown for weeks, which only surfaced in an audit. Replacing the constructor with a builder (`InvoicePdf.forCustomer(c).lines(l).withVatBreakdown().currency(EUR).build()`) plus validation in `build()` made the bug class impossible. Later, when they added an e-invoicing format required in some countries, an abstract factory (`InvoiceFormatFactory` with PDF and XML families, each providing a renderer, a validator and a signer) kept the matching pieces together.

## Common follow-ups

- **"Why is `Integer.valueOf(127) == Integer.valueOf(127)` true but 128 false?"** The cache covers −128 to 127 by default (the upper bound is configurable with `-XX:AutoBoxCacheMax`). Never compare boxed values with `==`.
- **"Builder vs records?"** Records are great for small immutable carriers. Add a builder when there are many optional fields; a record with 12 components is unreadable at the call site.
- **"How do you make a builder enforce required fields?"** Put them in the builder's entry method, or use a staged (step) builder where each step returns an interface exposing only the next valid step.
- **"Is a Spring `@Bean` method a Factory Method?"** Loosely a factory, not the GoF Factory Method (which relies on subclass overriding).

## Pitfalls

- A factory with one product, one implementation and no variation: pure indirection.
- Builders that allow building invalid objects because validation is missing in `build()`.
- Mutable builders shared across threads.
- Static factories that hide expensive work (network calls) behind an innocent `of(...)` name.
- Abstract factories that grow a method per new product until every implementation is half-stubbed.
- Using reflection-based factories (`Class.forName(name).newInstance()`) with user input, which is a security risk.
