---
title: What is Hexagonal Architecture (Ports & Adapters) and how would you structure a Spring Boot service with it?
topic: design-patterns
kind: concept
difficulty: medium
tags: [hexagonal, ports-and-adapters, architecture]
order: 50
spokenAnswer: >-
  Hexagonal architecture puts the domain and use cases in the center, with no dependency on frameworks, databases or
  HTTP. The core defines ports, which are interfaces: inbound ports like a PlaceOrder use case, and outbound ports like an
  OrderRepository or PaymentGateway. Adapters on the outside implement them: a REST controller or Kafka listener drives
  the inbound port, and a JPA repository or HTTP client implements the outbound port. Dependencies always point inward.
  The benefits are testability, since I can test use cases with in-memory fakes, and the freedom to swap infrastructure,
  for example moving from REST to Kafka without touching business logic. The cost is more interfaces and mapping between
  domain objects and JPA entities, so I use it for services with real business rules, not thin CRUD.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
flowchart LR
  REST[REST controller] --> IN((Inbound port<br/>PlaceOrderUseCase))
  KAFKA[Kafka listener] --> IN
  IN --> CORE[Domain + application services]
  CORE --> OUT1((OrderRepository port))
  CORE --> OUT2((PaymentGateway port))
  OUT1 --> JPA[JPA adapter]
  OUT2 --> HTTP[Stripe HTTP adapter]
```

## Package layout

```text
order/
  domain/            Order, OrderLine, Money  (no Spring, no JPA annotations)
  application/
    port/in/         PlaceOrderUseCase
    port/out/        OrderRepository, PaymentGateway
    service/         PlaceOrderService implements PlaceOrderUseCase
  adapter/
    in/web/          OrderController
    in/messaging/    OrderCommandListener
    out/persistence/ OrderJpaEntity, OrderPersistenceAdapter
    out/payment/     StripePaymentAdapter
```

```java
public interface PaymentGateway { PaymentResult charge(OrderId id, Money amount); }   // port (core)

@Component
class StripePaymentAdapter implements PaymentGateway { ... }                          // adapter (outside)
```

## Enforce it
ArchUnit test: `noClasses().that().resideInAPackage("..domain..").should().dependOnClassesThat().resideInAnyPackage("org.springframework..", "jakarta.persistence..")`.

| Pros | Cons |
|---|---|
| framework-free domain, fast unit tests | more types & mapping |
| swap adapters (REST↔Kafka, Postgres↔Mongo) | overkill for simple CRUD |
| clear boundaries for teams | needs discipline/enforcement |
