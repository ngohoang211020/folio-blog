---
title: Layered vs Clean Architecture vs Hexagonal — what's the real difference?
topic: design-patterns
kind: concept
difficulty: medium
tags: [clean-architecture, layered, ddd, hexagonal, onion, package-by-feature, archunit, spring-modulith]
order: 60
spokenAnswer: >-
  The real difference is the direction of the dependencies, not the number of boxes. In a classic layered architecture
  the controller calls the service and the service calls the repository, so the business layer compiles against the
  persistence layer and in practice the database schema and JPA entities end up shaping the domain. Clean architecture,
  hexagonal and onion are three names for the same move: invert that arrow so the domain and use cases sit at the center
  and the database, web and messaging code depend on interfaces the core owns. Clean architecture names the rings,
  entities, use cases, interface adapters and frameworks. Hexagonal talks about ports and adapters and the driving versus
  driven side. Onion emphasises the domain model in the middle. They all obey one dependency rule, source code points
  inward. My practical take is that layered is perfectly fine and faster for CRUD services and admin tools, while the
  inverted styles pay off when business rules are complex, change often and must outlive frameworks. Whatever I choose,
  I package by feature instead of by layer, keep JPA entities out of the API, and enforce the boundaries with ArchUnit or
  Spring Modulith tests, because an architecture that is not checked in CI erodes within a few months.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

All three styles split code into layers. The difference that matters is **which way the compile-time dependencies point**.

- **Layered (N-tier)**: UI → service → data access. The business layer depends on persistence, so the database tends to drive the model.
- **Clean / Hexagonal / Onion**: everything depends on the **domain core**. Infrastructure implements interfaces (ports) that the core defines. This is the Dependency Inversion Principle applied at architecture scale.

They are not competing ideas so much as the same idea drawn three ways. A senior answer is less about naming the rings and more about knowing when the inversion is worth its cost, and how to keep it from eroding.

| | Layered (N-tier) | Clean / Hexagonal / Onion |
|---|---|---|
| Dependency direction | UI → service → **DB** | everything → **domain** |
| Domain depends on | JPA entities, repositories, Spring | nothing (plain Java) |
| Where the model comes from | often the table schema | the business language |
| Testing business rules | needs DB, Testcontainers or repo mocks | plain unit tests with in-memory fakes |
| Swapping infrastructure | ripples through services | change one adapter |
| Best for | CRUD, admin tools, prototypes, reporting | complex rules, long-lived core domains |
| Cost | low, very familiar | more interfaces, mapping code, discipline |

## The dependency rule

Robert C. Martin's formulation: source code dependencies point only inward, and nothing in an inner circle knows anything about an outer circle. Not a class name, not an annotation, not a data format.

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

Notice that in the clean diagram the **runtime** call still flows from use case to database. Only the **source dependency** is inverted: the JPA adapter imports the port, not the other way around. This is the point people most often miss in interviews.

## How the three names map onto each other

| Concept | Clean Architecture | Hexagonal (Cockburn, 2005) | Onion (Palermo, 2008) |
|---|---|---|---|
| Business rules | Entities | Application core / domain | Domain model |
| Application logic | Use cases (interactors) | Inbound port + application service | Application services |
| Interfaces to the outside | Interface adapters (controllers, presenters, gateways) | Adapters, driving and driven | Infrastructure ring |
| Frameworks, DB, UI | Frameworks and drivers | Outside the hexagon | Outer ring |

Hexagonal adds a useful vocabulary: **driving** (primary) adapters call into the core (REST, Kafka listener, scheduled job, CLI, test), and **driven** (secondary) adapters are called by the core (database, payment provider, email). Clean architecture adds a strict opinion about use-case objects and request/response models. Onion stresses that the domain model is the innermost ring. In a Spring Boot code review you will rarely be able to tell them apart, and that is fine.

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

This is fast to write and completely reasonable for a simple service. The cost appears later: the rule "only placed orders can be paid" lives in a service method, any other service can call `setStatus` directly, and testing `pay` needs a repository and a Stripe mock.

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

Adapters (`OrderJpaEntity`, `OrderPersistenceAdapter implements LoadOrderPort, SaveOrderPort`, `StripePaymentAdapter implements PaymentPort`, `OrderController`) live outside and depend on these types. The use case is unit-testable with in-memory fakes in milliseconds.

## Package by feature, not by layer

Whichever style you pick, the folder structure matters more than the diagram.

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

Package by feature lets you make most classes **package-private**, so the compiler enforces boundaries for free. It also maps naturally to Spring Modulith modules or a future service split.

## Enforcing the rule

Architecture erodes one convenient import at a time. Automate the check.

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

Spring Modulith (`ApplicationModules.of(App.class).verify()`) adds module-level checks: modules may only use another module's top-level API package, and cycles between modules fail the build.

## Trade-offs a senior should name

| Concern | Layered wins | Inverted wins |
|---|---|---|
| Time to first feature | yes | |
| Onboarding juniors | yes, familiar | needs explanation |
| Rule-heavy domain (pricing, underwriting, ledgers) | | yes |
| Framework or DB migration | | yes, adapters only |
| Unit test speed | | yes |
| Mapping boilerplate | none | domain ↔ entity ↔ DTO |
| Risk of "anemic" model | high | lower, if you actually put behaviour in the domain |

A common middle ground: keep layering but forbid entities in controllers, push behaviour into entities where it belongs, and introduce ports **only** for infrastructure that is likely to change or hard to test (payment providers, message brokers, third-party APIs). Not every repository needs a port on day one.

## Production story

A team owned a loan-origination service built in classic layers. Underwriting rules lived in `LoanService`, which had grown to about 3,000 lines and imported JPA repositories, a credit-bureau SDK and a PDF library. Every rule change needed a Testcontainers run of several minutes, and a credit-bureau vendor change was estimated at a quarter of work because SDK types leaked into service signatures.

The refactor was incremental, not a rewrite. First the team packaged by feature and added ArchUnit rules that failed only on new violations (ArchUnit's frozen rules). Then they extracted a `LoanApplication` aggregate with the underwriting invariants and a `CreditBureauPort`. The new vendor became a second adapter behind a feature flag, so both ran side by side for a month. Rule tests moved to plain JUnit and ran in under a second. They deliberately left the back-office CRUD screens layered because there was no logic to protect.

## Common follow-ups

- **"Is hexagonal the same as microservices?"** No. It is an internal structure for one deployable. A modular monolith with hexagonal modules is a great stepping stone to services.
- **"Must the domain be free of all annotations?"** Purists say yes. Pragmatic teams often allow `@Transactional` on application services or even JPA annotations on the domain when mapping cost outweighs purity. Make that a conscious, documented decision.
- **"Where does validation go?"** Syntactic validation (format, required fields) at the adapter with Bean Validation; business invariants inside the domain.
- **"Where do transactions go?"** On the use case / application service, since it defines the unit of work.
- **"Does clean architecture mean more classes?"** Yes, usually a port plus an adapter plus a mapper per integration. That is the price, so pay it where the domain is worth it.

## Pitfalls

- Drawing hexagons but importing `OrderJpaEntity` in the use case, which is layered with extra steps.
- Creating a port for every class, including those with one implementation and no infrastructure behind them.
- Anemic domain objects with getters and setters, all logic in services, so the inversion protects nothing.
- Mapping the same data four times (request DTO, command, domain, entity) without a reason.
- No automated enforcement, so the structure decays silently.
- Picking a style per developer instead of per bounded context; consistency within a module matters more than the label.
