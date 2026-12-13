---
title: Explain SOLID with real examples from a Spring codebase.
topic: design-patterns
kind: concept
difficulty: easy
tags: [solid, oop, clean-code, dependency-inversion, open-closed, liskov, spring]
order: 10
spokenAnswer: >-
  I explain SOLID through things I have actually seen in Spring services. Single responsibility means a class has one
  reason to change, or one actor it serves, so an OrderService does not also build email HTML, call the payment API
  directly and export CSV reports, because finance, marketing and the payments team would all be editing the same file.
  Open closed means I can add behaviour without editing existing code, for example a new payment method is a new bean
  implementing a PaymentProvider interface, not another case in a giant switch. Liskov substitution means any
  implementation must honour the contract of its parent, a classic violation in Java is an unmodifiable list that throws
  on add even though the List interface promises add. Interface segregation means small focused interfaces, like separate
  reader and writer ports, so a reporting module does not depend on methods that delete orders. Dependency inversion means
  high level policy depends on abstractions it owns, and Spring injects the implementation, which is also what makes unit
  testing with fakes easy and is the basis of hexagonal architecture. I treat SOLID as heuristics rather than laws, an
  interface with one implementation and no test need is just noise, so I apply them where change is actually expected.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

SOLID is five heuristics about **managing change and dependencies** in object-oriented code. Spring makes several of them almost free (constructor injection gives you DIP, collection injection gives you OCP), which also makes it easy to over-apply them. A senior answer names each principle, shows a concrete Spring example, names the smell it prevents, and says when not to bother.

| Principle | One-line meaning | Smell it prevents | Spring example |
|---|---|---|---|
| **S**ingle responsibility | one reason to change (one actor) | god services, merge conflicts | split `OrderService`, `OrderNotifier`, `InvoiceExporter` |
| **O**pen-closed | extend by adding code, not editing | growing `switch` on type | `List<PaymentProvider>` injected, select by `supports()` |
| **L**iskov substitution | subtypes honour the parent's contract | `instanceof` checks, surprise exceptions | unmodifiable list throwing on `add`, cache that ignores TTL |
| **I**nterface segregation | clients depend only on what they use | fat interfaces, stubbed methods | `OrderReader` vs `OrderWriter` ports |
| **D**ependency inversion | policy depends on abstractions it owns | domain importing infrastructure | domain defines `PaymentPort`, adapter implements it |

## S: Single Responsibility

Robert Martin's later clarification is the useful one: *a module should be responsible to one, and only one, actor*. It is about **who** requests changes, not about counting methods.

```java
// Before: three actors (ops, marketing, finance) edit this class
@Service
class OrderService {
    public void place(Order o) {
        validate(o);
        repo.save(o);
        String html = "<h1>Thanks " + o.customerName() + "</h1>...";     // marketing
        mailSender.send(o.email(), html);
        stripe.charges().create(Map.of("amount", o.totalCents()));       // payments
        csvExporter.appendToDailyFile(o);                                // finance
    }
}

// After: orchestration stays, responsibilities move out
@Service
class PlaceOrderService {
    private final OrderRepository orders;
    private final PaymentGateway payments;
    private final ApplicationEventPublisher events;

    @Transactional
    public OrderId place(PlaceOrderCommand cmd) {
        Order order = Order.from(cmd);
        orders.save(order);
        payments.charge(order.id(), order.total());
        events.publishEvent(new OrderPlaced(order.id()));   // notifier and exporter listen
        return order.id();
    }
}

@Component
class OrderConfirmationMailer {
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    void on(OrderPlaced e) { /* template rendering lives here */ }
}
```

Signals you violate SRP: a class name with "And" or "Manager", many unrelated injected dependencies (seven or more is a smell), tests needing a huge setup for unrelated features, and constant merge conflicts in one file.

## O: Open-Closed

Open for extension, closed for modification. In Spring, the most natural form is collection injection.

```java
public interface PaymentProvider {
    boolean supports(PaymentMethod method);
    PaymentResult pay(Order order);
}

@Component class CardProvider   implements PaymentProvider { /* ... */ }
@Component class WalletProvider implements PaymentProvider { /* ... */ }
// Adding BNPL = adding one new @Component. PaymentService is untouched.

@Service
class PaymentService {
    private final List<PaymentProvider> providers;
    PaymentService(List<PaymentProvider> providers) { this.providers = providers; }

    PaymentResult pay(Order o) {
        return providers.stream()
            .filter(p -> p.supports(o.method()))
            .findFirst()
            .orElseThrow(() -> new UnsupportedPaymentMethodException(o.method()))
            .pay(o);
    }
}
```

Other OCP examples in Spring itself: `HandlerInterceptor`, `HttpMessageConverter`, `ConstraintValidator`, auto-configuration with `@ConditionalOnMissingBean` (you extend Boot by declaring a bean, not by editing Boot).

Counterpoint: when the set of cases is **closed** and owned by you, Java 21 sealed interfaces plus pattern-matching `switch` are often clearer, and the compiler tells you every place to update. OCP shines where extension points are expected; sealed types shine where exhaustiveness matters.

## L: Liskov Substitution

If code works with a `T`, it must keep working with any subtype of `T`, with no strengthened preconditions, no weakened postconditions, and no new exceptions the caller cannot expect.

Real violations:

```java
List<String> names = List.of("a", "b");
names.add("c");                         // UnsupportedOperationException at runtime
```

The `List` contract marks `add` as optional, which is the JDK's pragmatic compromise, but it means callers cannot safely substitute. In your own code avoid it: model read-only views as a separate type.

```java
// Violation: subclass silently breaks parent's guarantee
class CachingRateProvider extends RateProvider {
    @Override
    public Rate current(Currency c) {
        return cache.get(c);           // parent promises "not older than 60s"; cache keeps 1 hour
    }
}
```

Spring-flavoured example: a custom `Repository` implementation whose `save()` does not actually persist until a manual `flush()` call, so a service tested against the in-memory fake passes but fails with the real one. Contract tests run against **every** implementation of a port are the practical defence.

## I: Interface Segregation

```java
// Fat interface: the reporting module can delete orders
interface OrderStore {
    Order find(OrderId id);
    List<Order> search(OrderQuery q);
    void save(Order o);
    void delete(OrderId id);
    void reindexAll();
}

// Segregated by client need
interface OrderReader { Optional<Order> find(OrderId id); List<Order> search(OrderQuery q); }
interface OrderWriter { void save(Order o); }
interface OrderAdmin  { void delete(OrderId id); void reindexAll(); }

@Component
class JpaOrderStore implements OrderReader, OrderWriter, OrderAdmin { /* one adapter, three views */ }

@Service
class SalesReport {
    private final OrderReader orders;    // compile-time guarantee it cannot write
    SalesReport(OrderReader orders) { this.orders = orders; }
}
```

Spring Data's own hierarchy follows ISP: `Repository` (marker), `CrudRepository`, `ListCrudRepository`, `PagingAndSortingRepository`. Extend only what you need; you can even declare a custom `Repository<Order, Long>` with just `findById` to avoid exposing `deleteAll`.

## D: Dependency Inversion

High-level modules should not depend on low-level modules; both depend on abstractions, and the abstraction is **owned by the high-level side**.

```mermaid
flowchart LR
  subgraph Domain["domain / application (owns the abstraction)"]
    UC[PlaceOrderService] --> PORT["PaymentPort (interface)"]
  end
  subgraph Infra[infrastructure]
    ADP[StripePaymentAdapter] -. implements .-> PORT
    ADP --> SDK[Stripe SDK]
  end
```

Dependency **injection** (Spring wiring) is a mechanism; dependency **inversion** is the design decision of where the interface lives and whose language it speaks. If the interface is `StripeClientWrapper` in the infrastructure package, you have injection without inversion.

## How the principles interact

- DIP + ISP give you **ports** in hexagonal architecture.
- OCP usually relies on DIP (an abstraction to extend) and LSP (extensions must behave).
- SRP keeps the number of reasons to touch a class low, which makes OCP achievable.

## When not to apply SOLID

- An interface for a class with one implementation, no infrastructure behind it, and no test need: noise. Mockito can mock concrete classes.
- Splitting a 120-line cohesive service into five classes "for SRP" makes navigation worse.
- Building a plugin system (OCP) for a variation that has occurred once.
- YAGNI and "rule of three" are the counterweights. Refactor toward SOLID when change actually arrives.

## Production story

A logistics company's `ShipmentService` had a 400-line `calculateCost` with a `switch` over 9 carriers. Each new carrier contract meant editing it, re-testing all carriers, and frequent regressions (one change shifted a rounding rule for every carrier). The team introduced a `CarrierPricing` interface with `supports(Carrier)` and per-carrier beans, a contract test suite every implementation had to pass (non-negative, currency matches, deterministic for the same input), and moved shared rounding into a `Money` value object. Adding a carrier became a single new class plus its tests, and regressions in unrelated carriers stopped.

## Common follow-ups

- **"Which principle matters most?"** In practice SRP and DIP; they drive testability and team-level ownership.
- **"Is SOLID still relevant with functional style and records?"** Yes, the ideas generalize: small focused functions (SRP), higher-order functions as extension points (OCP), function types as narrow interfaces (ISP).
- **"How does Spring help or hurt?"** Helps with DI and collection injection; hurts when field injection and huge `@Service` classes make dependencies invisible. Use constructor injection.
- **"How do you spot LSP violations in review?"** `instanceof` checks on an abstraction, overrides that throw `UnsupportedOperationException`, or overrides with stricter validation.

## Pitfalls

- Confusing DI (framework feature) with DIP (design principle).
- Interfaces named `IOrderService` / `OrderServiceImpl` with a single implementation and no reason to exist.
- SRP interpreted as "one method per class".
- OCP achieved with reflection or string-based class loading that nobody can follow.
- Mocks hiding LSP violations because no test runs against the real implementation.
