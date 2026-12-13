---
title: What is Hexagonal Architecture (Ports & Adapters) and how would you structure a Spring Boot service with it?
topic: design-patterns
kind: concept
difficulty: medium
tags: [hexagonal, ports-and-adapters, architecture, spring-boot, archunit, testing, dependency-inversion]
order: 50
spokenAnswer: >-
  Hexagonal architecture, also called ports and adapters, puts the domain model and the use cases in the center with no
  dependency on Spring, JPA, HTTP or Kafka. The core defines ports, which are plain Java interfaces. Inbound or driving
  ports describe what the application can do, like a PlaceOrder use case, and outbound or driven ports describe what the
  application needs from the outside world, like an OrderRepository or a PaymentGateway. Adapters live outside the
  hexagon and implement or call those ports. A REST controller, a Kafka listener or a scheduled job drives the inbound
  port, and a JPA persistence adapter or a Stripe HTTP client implements an outbound port. Dependencies always point
  inward, and Spring only appears in the adapters and in the configuration that wires everything together. In a Spring
  Boot project I package by feature, with domain, application with port in and port out, and adapter in and adapter out
  folders, and I enforce the rule with an ArchUnit test. The benefits are very fast unit tests of business rules with in
  memory fakes, and the freedom to add or swap an adapter, say from REST to Kafka or from one payment provider to another,
  without touching the core. The cost is more interfaces and mapping between domain objects, JPA entities and DTOs, so I
  use it for services with real business rules and keep thin CRUD services simple.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Alistair Cockburn's idea (2005): the application is a hexagon with **ports** on its edges. The inside knows nothing about the outside. Anything that talks to the application (UI, tests, message brokers) does so through a **driving adapter** calling an **inbound port**; anything the application needs (database, payment provider, email) is reached through an **outbound port** implemented by a **driven adapter**. The hexagon shape has no meaning; it just leaves room to draw many ports.

The payoff: you can run the entire business logic from a unit test with fakes, and replace any piece of infrastructure by writing a new adapter.

```mermaid
flowchart LR
  REST["REST controller"] --> IN(("Inbound port: PlaceOrderUseCase"))
  KAFKA["Kafka listener"] --> IN
  TEST["Unit test"] --> IN
  IN --> CORE["Application service + domain model"]
  CORE --> OUT1(("Outbound port: OrderRepository"))
  CORE --> OUT2(("Outbound port: PaymentGateway"))
  CORE --> OUT3(("Outbound port: EventPublisher"))
  OUT1 --> JPA["JPA adapter"]
  OUT2 --> STRIPE["Stripe HTTP adapter"]
  OUT3 --> OUTBOX["Outbox adapter"]
```

## Vocabulary

| Term | Also called | Lives in | Example |
|---|---|---|---|
| Domain model | entities, value objects | core | `Order`, `OrderLine`, `Money` |
| Inbound port | driving / primary port, use case | core | `PlaceOrderUseCase` |
| Application service | interactor | core | `PlaceOrderService implements PlaceOrderUseCase` |
| Outbound port | driven / secondary port, SPI | core | `OrderRepository`, `PaymentGateway` |
| Driving adapter | primary adapter | outside | `OrderController`, `OrderCommandListener` |
| Driven adapter | secondary adapter | outside | `OrderPersistenceAdapter`, `StripePaymentAdapter` |
| Configuration | composition root | outside | `@Configuration` wiring beans |

## Package layout for a Spring Boot service

```text
com.acme.order/
  domain/                       Order, OrderLine, OrderId, Money, OrderPlaced  (plain Java)
  application/
    port/in/                    PlaceOrderUseCase, PlaceOrderCommand
    port/out/                   OrderRepository, PaymentGateway, OrderEventPublisher
    service/                    PlaceOrderService (package-private where possible)
  adapter/
    in/web/                     OrderController, PlaceOrderRequest, OrderResponse
    in/messaging/               OrderCommandListener
    out/persistence/            OrderJpaEntity, OrderJpaRepository, OrderPersistenceAdapter, OrderMapper
    out/payment/                StripePaymentAdapter, StripeProperties
    out/events/                 OutboxEventPublisher
  config/                       OrderModuleConfig (wires services, no business logic)
```

Package by feature at the top (`order`, `payment`, `customer`), hexagon inside each feature. That keeps a feature cohesive and makes a later split into a separate service mostly a matter of moving a folder.

## Code, inside out

### Domain

```java
public final class Order {
    private final OrderId id;
    private final CustomerId customerId;
    private final List<OrderLine> lines;
    private OrderStatus status;

    public static Order place(CustomerId customer, List<OrderLine> lines) {
        if (lines.isEmpty()) throw new EmptyOrderException();
        return new Order(OrderId.newId(), customer, List.copyOf(lines), OrderStatus.PLACED);
    }

    public void markPaid() {
        if (status != OrderStatus.PLACED) throw new IllegalOrderStateException(id, status);
        status = OrderStatus.PAID;
    }

    public Money total() { return lines.stream().map(OrderLine::subtotal).reduce(Money.ZERO, Money::plus); }
    // constructor, getters omitted
}
```

### Ports

```java
// inbound
public interface PlaceOrderUseCase {
    OrderId place(PlaceOrderCommand command);
}
public record PlaceOrderCommand(CustomerId customerId, List<LineItem> items) {
    public PlaceOrderCommand {
        if (items == null || items.isEmpty()) throw new IllegalArgumentException("items required");
        items = List.copyOf(items);
    }
}

// outbound
public interface OrderRepository {
    void save(Order order);
    Optional<Order> findById(OrderId id);
}
public interface PaymentGateway {
    PaymentResult charge(OrderId orderId, Money amount);
}
```

Port names use the **domain's** language. `PaymentGateway.charge(OrderId, Money)` is a port; `StripeClient.createPaymentIntent(PaymentIntentCreateParams)` is a vendor API that only the adapter sees.

### Application service

```java
class PlaceOrderService implements PlaceOrderUseCase {
    private final OrderRepository orders;
    private final PaymentGateway payments;
    private final ProductCatalog catalog;

    PlaceOrderService(OrderRepository o, PaymentGateway p, ProductCatalog c) {
        this.orders = o; this.payments = p; this.catalog = c;
    }

    @Override
    public OrderId place(PlaceOrderCommand cmd) {
        var lines = cmd.items().stream()
            .map(i -> new OrderLine(i.productId(), i.qty(), catalog.priceOf(i.productId())))
            .toList();
        Order order = Order.place(cmd.customerId(), lines);
        orders.save(order);
        PaymentResult result = payments.charge(order.id(), order.total());
        if (result.approved()) order.markPaid();
        orders.save(order);
        return order.id();
    }
}
```

### Adapters

```java
@RestController
@RequestMapping("/orders")
class OrderController {
    private final PlaceOrderUseCase placeOrder;          // depends on the port, not the service class
    OrderController(PlaceOrderUseCase placeOrder) { this.placeOrder = placeOrder; }

    @PostMapping
    ResponseEntity<OrderResponse> place(@Valid @RequestBody PlaceOrderRequest req) {
        OrderId id = placeOrder.place(req.toCommand());   // map HTTP DTO to command
        return ResponseEntity.created(URI.create("/orders/" + id.value()))
                             .body(new OrderResponse(id.value()));
    }
}

@Component
class OrderPersistenceAdapter implements OrderRepository {
    private final OrderJpaRepository jpa;
    private final OrderMapper mapper;
    OrderPersistenceAdapter(OrderJpaRepository jpa, OrderMapper mapper) { this.jpa = jpa; this.mapper = mapper; }

    public void save(Order order) { jpa.save(mapper.toEntity(order)); }
    public Optional<Order> findById(OrderId id) { return jpa.findById(id.value()).map(mapper::toDomain); }
}

@Component
class StripePaymentAdapter implements PaymentGateway {
    private final RestClient stripe;
    StripePaymentAdapter(RestClient stripeClient) { this.stripe = stripeClient; }

    public PaymentResult charge(OrderId id, Money amount) {
        // translate domain types to vendor API, map vendor errors to domain results
        // set an Idempotency-Key header derived from the order id so retries are safe
        ...
    }
}
```

### Wiring (keeps Spring out of the core)

```java
@Configuration
class OrderModuleConfig {
    @Bean
    PlaceOrderUseCase placeOrderUseCase(OrderRepository o, PaymentGateway p, ProductCatalog c,
                                        PlatformTransactionManager tm) {
        var service = new PlaceOrderService(o, p, c);
        return cmd -> new TransactionTemplate(tm).execute(status -> service.place(cmd));
    }
}
```

Many teams simply annotate the service with `@Service` and `@Transactional` instead. That is a pragmatic compromise; the important part is that **domain** classes stay framework-free.

## Testing benefits

```java
class PlaceOrderServiceTest {
    InMemoryOrderRepository orders = new InMemoryOrderRepository();
    PaymentGateway approveAll = (id, amount) -> PaymentResult.approved("ref-1");
    ProductCatalog catalog = productId -> Money.eur("10.00");

    PlaceOrderService service = new PlaceOrderService(orders, approveAll, catalog);

    @Test
    void placesAndPaysOrder() {
        OrderId id = service.place(new PlaceOrderCommand(CUSTOMER, List.of(new LineItem(P1, 2))));
        assertThat(orders.get(id).status()).isEqualTo(OrderStatus.PAID);
        assertThat(orders.get(id).total()).isEqualTo(Money.eur("20.00"));
    }
}
```

| Test type | What it covers | Speed |
|---|---|---|
| Domain + use case unit tests | business rules with fakes | milliseconds |
| Adapter tests | `@DataJpaTest` with Testcontainers, `@WebMvcTest`, WireMock for Stripe | seconds |
| A few end-to-end tests | wiring, config, happy paths | slow, keep few |

This shapes a healthy test pyramid naturally.

## Enforce the boundaries

```java
@AnalyzeClasses(packages = "com.acme")
class HexagonalRulesTest {
    @ArchTest
    static final ArchRule domainIsFrameworkFree = noClasses()
        .that().resideInAnyPackage("..domain..", "..application..")
        .should().dependOnClassesThat()
        .resideInAnyPackage("org.springframework.web..", "jakarta.persistence..", "..adapter..");

    @ArchTest
    static final ArchRule adaptersDoNotTalkToEachOther = slices()
        .matching("..adapter.(*).(*)..").should().notDependOnEachOther();
}
```

## Pros and cons

| Pros | Cons |
|---|---|
| framework-free domain, fast unit tests | more types: port + adapter + mapper per integration |
| swap adapters (REST to Kafka, Postgres to Mongo, Stripe to Adyen) | mapping boilerplate between domain, entity, DTO |
| clear seams for team ownership | overkill for thin CRUD |
| vendor quirks isolated in one place | needs discipline and automated checks |
| can drive the app from tests, CLI, batch identically | lose some JPA conveniences (lazy loading, dirty checking) if domain is not the entity |

## Production story

A subscription-billing service integrated directly with one payment provider; vendor SDK classes appeared in 40-plus files including domain logic. When finance negotiated a second provider for some regions, the initial estimate was months. The team introduced a `PaymentGateway` port shaped around their own concepts (charge, refund, tokenized method), wrapped the existing SDK in an adapter, and fixed compile errors until the SDK was only referenced from one package. The second provider became another adapter selected per region by a small routing adapter. Contract tests ran the same suite against both adapters with WireMock stubs. The domain did not change at all.

## Common follow-ups

- **"Should JPA entities be the domain model?"** It is a trade-off. Separate entities give purity and freedom; reusing them avoids mapping but couples the domain to JPA rules (no-arg constructors, proxies, lazy loading). For complex domains I separate them; for simpler ones I accept JPA annotations on the domain.
- **"Does every use case need its own interface?"** Not necessarily. Some teams have one interface per use case (very explicit), others group related operations. Choose one convention per codebase.
- **"Where do transactions and security go?"** At the application service boundary (or a decorator around it), not in controllers or the domain.
- **"How is this different from clean architecture?"** Same dependency rule; hexagonal emphasises driving vs driven sides and symmetry, clean architecture prescribes named rings.

## Pitfalls

- Ports that mirror the vendor or JPA API instead of the domain language.
- Controllers injecting the concrete service or, worse, the JPA repository directly.
- Leaking JPA entities or vendor DTOs through ports.
- Adapters calling each other directly (web adapter calling persistence adapter).
- Creating ports for everything including pure in-memory utilities.
- No ArchUnit tests, so the hexagon quietly turns back into layers.
