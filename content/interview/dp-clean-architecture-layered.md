---
title: Layered vs Clean Architecture vs Hexagonal — what's the real difference?
topic: design-patterns
kind: concept
difficulty: medium
tags: [clean-architecture, layered, ddd, hexagonal, onion, package-by-feature, archunit, spring-modulith]
order: 60
spokenAnswer: >-
  The real difference is the direction of the dependencies, not the number of boxes. In a classic layered architecture,
  the controller calls the service, and the service calls the repository. So the business layer compiles against the
  persistence layer. In practice, the database schema and the JPA entities end up shaping the domain. Clean
  architecture, hexagonal, and onion are three names for the same move. You flip that arrow. The domain and use cases
  sit at the center. The database, web, and messaging code depend on interfaces that the core owns. Clean architecture
  names the rings: entities, use cases, interface adapters, and frameworks. Hexagonal talks about ports and adapters, and
  the driving side versus the driven side. Onion puts the focus on the domain model in the middle. They all follow one
  dependency rule. Source code points inward. My practical take is this. Layered is perfectly fine, and faster, for CRUD
  services and admin tools. The inverted styles pay off when business rules are complex, change often, and must outlive
  frameworks. Whatever I choose, I package by feature instead of by layer. I keep JPA entities out of the API. And I
  enforce the boundaries with ArchUnit or Spring Modulith tests, because an architecture that is not checked in CI falls
  apart within a few months.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

All three styles split code into layers. The difference that matters is **which way the compile-time dependencies point**.

- **Layered (N-tier)**: UI → service → data access. The business layer depends on persistence. So the database tends to drive the model.
- **Clean / Hexagonal / Onion**: everything depends on the **domain core**. Infrastructure implements interfaces (ports) that the core defines. This is the Dependency Inversion Principle, applied at the scale of the whole architecture.

These are not really competing ideas. They are the same idea, drawn three ways. A strong senior answer is less about naming the rings. It is more about knowing when the inversion is worth its cost, and how to stop it from falling apart over time.

| | Layered (N-tier) | Clean / Hexagonal / Onion |
|---|---|---|
| Dependency direction | UI → service → **DB** | everything → **domain** |
| Domain depends on | JPA entities, repositories, Spring | nothing (plain Java) |
| Where the model comes from | often the table schema | the business language |
| Testing business rules | needs DB, Testcontainers or repo mocks | plain unit tests with in-memory fakes |
| Swapping infrastructure | changes spread through services | change one adapter |
| Best for | CRUD, admin tools, prototypes, reporting | complex rules, long-lived core domains |
| Cost | low, very familiar | more interfaces, mapping code, discipline |

## The dependency rule

Here is how Robert C. Martin puts it. Source code dependencies point only inward. Nothing in an inner circle knows anything about an outer circle. Not a class name, not an annotation, not a data format.

```mermaid
flowchart LR
  subgraph Layered
    C1[Controller] --> S1[Service]
    S1 --> R1["Repository (JPA)"]
    R1 --> DB1[(Database)]
  end
  subgraph Clean["Clean / Hexagonal"]
    C2[Controller adapter] --> UC[Use case]
    UC --> D[Domain model]
    UC --> P["Port (interface)"]
    JA[JPA adapter] -.implements.-> P
    JA --> DB2[(Database)]
  end
```

Look closely at the clean diagram. The **runtime** call still flows from the use case to the database. Only the **source dependency** is flipped. The JPA adapter imports the port, not the other way around. This is the point people miss most often in interviews.

## How the three names map onto each other

| Concept | Clean Architecture | Hexagonal (Cockburn, 2005) | Onion (Palermo, 2008) |
|---|---|---|---|
| Business rules | Entities | Application core / domain | Domain model |
| Application logic | Use cases (interactors) | Inbound port + application service | Application services |
| Interfaces to the outside | Interface adapters (controllers, presenters, gateways) | Adapters, driving and driven | Infrastructure ring |
| Frameworks, DB, UI | Frameworks and drivers | Outside the hexagon | Outer ring |

Hexagonal adds some useful words. **Driving** (primary) adapters call into the core. Examples are REST, a Kafka listener, a scheduled job, a CLI, or a test. **Driven** (secondary) adapters are called by the core. Examples are the database, a payment provider, or email. Clean architecture adds a strict opinion about use-case objects and request/response models. Onion stresses that the domain model is the innermost ring. In a Spring Boot code review, you will rarely be able to tell them apart. And that is fine.

## The same feature in both styles

### Layered

```java
@Entity
@Table(name = "orders")
public class Order {                         // JPA entity doubles as domain model
    @Id @GeneratedValue Long id;
    @Enumerated(EnumType.STRING) OrderStatus status;
    BigDecimal total;
    // getters and setters, no behaviour
}

@Service
@RequiredArgsConstructor
public class OrderService {
    private final OrderJpaRepository repo;   // business layer imports persistence
    private final StripeClient stripe;       // and a vendor SDK

    @Transactional
    public void pay(Long orderId) {
        Order o = repo.findById(orderId).orElseThrow();
        if (o.getStatus() != OrderStatus.PLACED) throw new IllegalStateException();
        stripe.charge(o.getTotal());         // rules and integration mixed together
        o.setStatus(OrderStatus.PAID);
    }
}
```

This is fast to write. For a simple service, it is completely reasonable. The cost shows up later. The rule "only placed orders can be paid" lives in a service method. Any other service can call `setStatus` directly. And to test `pay`, you need a repository and a Stripe mock.

### Clean / hexagonal

```java
// domain: no Spring, no JPA, no Stripe
public final class Order {
    private final OrderId id;
    private OrderStatus status;
    private final Money total;

    public void markPaid(PaymentReference ref) {
        if (status != OrderStatus.PLACED)
            throw new OrderNotPayableException(id, status);
        this.status = OrderStatus.PAID;
    }
    public Money total() { return total; }
}

// application: inbound and outbound ports owned by the core
public interface PayOrderUseCase { void pay(OrderId id); }
public interface LoadOrderPort  { Order load(OrderId id); }
public interface SaveOrderPort  { void save(Order order); }
public interface PaymentPort    { PaymentReference charge(OrderId id, Money amount); }

@Transactional   // the one framework annotation many teams accept in the application layer
class PayOrderService implements PayOrderUseCase {
    private final LoadOrderPort load;
    private final SaveOrderPort save;
    private final PaymentPort payments;

    PayOrderService(LoadOrderPort l, SaveOrderPort s, PaymentPort p) {
        this.load = l; this.save = s; this.payments = p;
    }

    @Override
    public void pay(OrderId id) {
        Order order = load.load(id);
        PaymentReference ref = payments.charge(id, order.total());
        order.markPaid(ref);
        save.save(order);
    }
}
```

The adapters live outside and depend on these types. They are `OrderJpaEntity`, `OrderPersistenceAdapter implements LoadOrderPort, SaveOrderPort`, `StripePaymentAdapter implements PaymentPort`, and `OrderController`. You can unit test the use case with in-memory fakes, and it runs in milliseconds.

## Package by feature, not by layer

Whatever style you pick, the folder structure matters more than the diagram.

```text
# package by layer (hard to see a feature, everything public)
controller/ service/ repository/ entity/ dto/

# package by feature (cohesive, can use package-private)
order/
  domain/        Order, OrderLine, Money
  application/   PayOrderService, ports
  adapter/web/   OrderController, OrderResponse
  adapter/jpa/   OrderJpaEntity, OrderPersistenceAdapter
payment/
  ...
```

With package by feature, you can make most classes **package-private**. So the compiler enforces the boundaries for free. It also maps well to Spring Modulith modules, or to a later split into services.

## Enforcing the rule

Architecture falls apart one convenient import at a time. So automate the check.

```java
@AnalyzeClasses(packages = "com.acme")
class ArchitectureTest {

    @ArchTest
    static final ArchRule domainIsPure = noClasses()
        .that().resideInAPackage("..domain..")
        .should().dependOnClassesThat()
        .resideInAnyPackage("org.springframework..", "jakarta.persistence..", "..adapter..");

    @ArchTest
    static final ArchRule onion = Architectures.onionArchitecture()
        .domainModels("..domain..")
        .applicationServices("..application..")
        .adapter("web", "..adapter.web..")
        .adapter("persistence", "..adapter.jpa..");
}
```

Spring Modulith (`ApplicationModules.of(App.class).verify()`) adds checks at the module level. A module may only use another module's top-level API package. And cycles between modules fail the build.

## Trade-offs a senior should name

| Concern | Layered wins | Inverted wins |
|---|---|---|
| Time to first feature | yes | |
| Onboarding juniors | yes, familiar | needs explanation |
| Rule-heavy domain (pricing, underwriting, ledgers) | | yes |
| Framework or DB migration | | yes, adapters only |
| Unit test speed | | yes |
| Mapping boilerplate | none | domain ↔ entity ↔ DTO |
| Risk of "anemic" model | high | lower, if you really put behavior in the domain |

There is a common middle ground. Keep the layers, but forbid entities in controllers. Push behavior into entities where it belongs. And add ports **only** for infrastructure that is likely to change or hard to test, like payment providers, message brokers, and third-party APIs. Not every repository needs a port on day one.

## Production story

A team owned a loan-origination service built in classic layers. The underwriting rules lived in `LoanService`. It had grown to about 3,000 lines. It imported JPA repositories, a credit-bureau SDK, and a PDF library. Every rule change needed a Testcontainers run of several minutes. Changing the credit-bureau vendor was estimated at a quarter of work, because SDK types leaked into the service signatures.

The team refactored step by step, not with a rewrite. First, they packaged by feature. They added ArchUnit rules that failed only on new violations (ArchUnit's frozen rules). Then they pulled out a `LoanApplication` aggregate with the underwriting invariants, plus a `CreditBureauPort`. The new vendor became a second adapter behind a feature flag, so both ran side by side for a month. The rule tests moved to plain JUnit and ran in under a second. On purpose, they left the back-office CRUD screens layered, because there was no logic there to protect.

## Common follow-ups

- **"Is hexagonal the same as microservices?"** No. It is the internal structure of one deployable. A modular monolith with hexagonal modules is a great step toward services.
- **"Must the domain be free of all annotations?"** Purists say yes. Practical teams often allow `@Transactional` on application services. Some even allow JPA annotations on the domain, when the mapping cost is bigger than the benefit of purity. Make that a conscious, documented decision.
- **"Where does validation go?"** Put syntax checks (format, required fields) at the adapter, with Bean Validation. Put business invariants inside the domain.
- **"Where do transactions go?"** On the use case or application service, because it defines the unit of work.
- **"Does clean architecture mean more classes?"** Yes. You usually get a port, an adapter, and a mapper per integration. That is the price, so pay it where the domain is worth it.

## Pitfalls

- Drawing hexagons but importing `OrderJpaEntity` in the use case. That is just layered with extra steps.
- Creating a port for every class, even ones with one implementation and no infrastructure behind them.
- Anemic domain objects with getters and setters, and all the logic in services. Then the inversion protects nothing.
- Mapping the same data four times (request DTO, command, domain, entity) for no reason.
- No automated checks, so the structure decays quietly.
- Picking a style per developer instead of per bounded context. Consistency inside a module matters more than the label.
