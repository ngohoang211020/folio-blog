---
title: Static factory method vs Factory Method vs Abstract Factory vs Builder — explain with Java examples.
topic: design-patterns
kind: concept
difficulty: easy
tags: [factory, builder, creational]
order: 70
spokenAnswer: >-
  A static factory method is just a named static method that returns an instance, like List.of, Optional.of or
  Duration.ofSeconds. Compared to constructors it can have a descriptive name, cache instances, and return a subtype. The
  Factory Method pattern lets subclasses decide which class to create, by overriding a creation method in a base class.
  Abstract Factory creates families of related objects through one interface, for example a cloud provider factory that
  returns matching storage and queue clients for AWS or GCP. Builder handles objects with many optional parameters,
  avoiding telescoping constructors and producing immutable objects, like HttpRequest.newBuilder. In Spring, the container
  itself is the big factory, and FactoryBean or at Bean methods are the factory hooks I use most.
createdAt: 2026-12-13T00:00:00.000Z
---

| Pattern | Intent | JDK / Spring example |
|---|---|---|
| Static factory | named creation, caching, subtype return | `List.of`, `Integer.valueOf` (caches −128..127), `EnumSet.of` |
| Factory Method | subclass decides concrete product | `Collection.iterator()`, `AbstractApplicationContext.createBeanFactory` |
| Abstract Factory | family of related products | `DocumentBuilderFactory`, cloud SDK client factories |
| Builder | many optional params, immutability | `HttpRequest.newBuilder()`, `StringBuilder`, Lombok `@Builder` |

```java
public final class Money {
    private Money(BigDecimal amount, Currency c) { ... }
    public static Money of(String amount, String currency) {          // static factory
        return new Money(new BigDecimal(amount), Currency.getInstance(currency));
    }
    public static Money zero(Currency c) { return new Money(BigDecimal.ZERO, c); }
}

interface CloudFactory { BlobStore blobStore(); MessageQueue queue(); }   // abstract factory
class AwsFactory implements CloudFactory { ... S3BlobStore / SqsQueue ... }
class GcpFactory implements CloudFactory { ... GcsBlobStore / PubSubQueue ... }

var req = HttpRequest.newBuilder(URI.create(url))                      // builder
        .timeout(Duration.ofSeconds(2)).header("Accept", "application/json").GET().build();
```

**When not to:** a factory with a single implementation and no variation is just indirection.
