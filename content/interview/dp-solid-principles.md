---
title: Explain SOLID with real examples from a Spring codebase.
topic: design-patterns
kind: concept
difficulty: easy
tags: [solid, oop, clean-code, dependency-inversion, open-closed, liskov, spring]
order: 10
spokenAnswer: >-
  I explain SOLID through things I have actually seen in Spring services. Single responsibility means a class has one
  reason to change, or one actor it serves. So an OrderService does not also build email HTML, call the payment API
  directly, and export CSV reports. Otherwise finance, marketing, and the payments team would all be editing the same
  file. Open closed means I can add behavior without editing existing code. For example, a new payment method is a new
  bean that implements a PaymentProvider interface. It is not another case in a giant switch. Liskov substitution means
  any implementation must honor the contract of its parent. A classic violation in Java is an unmodifiable list that
  throws on add, even though the List interface promises add. Interface segregation means small, focused interfaces,
  like separate reader and writer ports. So a reporting module does not depend on methods that delete orders. Dependency
  inversion means high level policy depends on abstractions it owns, and Spring injects the implementation. That is also
  what makes unit testing with fakes easy, and it is the basis of hexagonal architecture. I treat SOLID as guidelines,
  not laws. An interface with one implementation and no test need is just noise. So I apply them where change is
  actually expected.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

SOLID is five rules of thumb about **managing change and dependencies** in object-oriented code. Spring makes several of them almost free. Constructor injection gives you DIP, and collection injection gives you OCP. That also makes it easy to overuse them. A strong senior answer names each principle and shows a concrete Spring example. It names the smell the principle prevents. And it says when not to bother.

| Principle | One-line meaning | Smell it prevents | Spring example |
|---|---|---|---|
| **S**ingle responsibility | one reason to change (one actor) | god services, merge conflicts | split `OrderService`, `OrderNotifier`, `InvoiceExporter` |
| **O**pen-closed | extend by adding code, not by editing it | a growing `switch` on type | `List<PaymentProvider>` injected, pick one by `supports()` |
| **L**iskov substitution | subtypes honor the parent's contract | `instanceof` checks, surprise exceptions | unmodifiable list throwing on `add`, cache that ignores TTL |
| **I**nterface segregation | clients depend only on what they use | fat interfaces, stubbed methods | `OrderReader` vs `OrderWriter` ports |
| **D**ependency inversion | policy depends on abstractions it owns | domain importing infrastructure | domain defines `PaymentPort`, adapter implements it |

## S: Single Responsibility

Robert Martin's later wording is the useful one: *a module should be responsible to one, and only one, actor*. It is about **who** asks for changes. It is not about counting methods.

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

How do you know you're breaking SRP? Watch for a class name with "And" or "Manager". Watch for many unrelated injected dependencies (seven or more is a smell). Watch for tests that need a huge setup for unrelated features. And watch for constant merge conflicts in one file.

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

Spring itself has more OCP examples: `HandlerInterceptor`, `HttpMessageConverter`, `ConstraintValidator`, and auto-configuration with `@ConditionalOnMissingBean`. You extend Boot by declaring a bean, not by editing Boot.

But here's a counterpoint. When the set of cases is **closed** and you own it, Java 21 sealed interfaces plus a pattern-matching `switch` are often clearer. The compiler tells you every place to update. OCP shines where you expect extension points. Sealed types shine where it matters that you cover every case.

## L: Liskov Substitution

If code works with a `T`, it must keep working with any subtype of `T`. The subtype can't add stricter preconditions. It can't weaken postconditions. And it can't throw new exceptions the caller doesn't expect.

Real violations:

```java
List<String> names = List.of("a", "b");
names.add("c");                         // UnsupportedOperationException at runtime
```

The `List` contract marks `add` as optional. That is the JDK's practical compromise. But it means callers can't safely substitute one list for another. In your own code, avoid this. Model read-only views as a separate type.

```java
// Violation: subclass silently breaks parent's guarantee
class CachingRateProvider extends RateProvider {
    @Override
    public Rate current(Currency c) {
        return cache.get(c);           // parent promises "not older than 60s"; cache keeps 1 hour
    }
}
```

Here's a Spring-style example. A custom `Repository` implementation has a `save()` that doesn't really persist until you call `flush()` by hand. So a service tested against the in-memory fake passes, but fails with the real one. The practical defense is contract tests that run against **every** implementation of a port.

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

Spring Data's own hierarchy follows ISP: `Repository` (a marker), `CrudRepository`, `ListCrudRepository`, `PagingAndSortingRepository`. Extend only what you need. You can even declare a custom `Repository<Order, Long>` with just `findById`, so you don't expose `deleteAll`.

## D: Dependency Inversion

High-level modules should not depend on low-level modules. Both depend on abstractions. And the abstraction is **owned by the high-level side**.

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

Dependency **injection** (Spring wiring) is a mechanism. Dependency **inversion** is a design decision: where the interface lives, and whose language it speaks. If the interface is `StripeClientWrapper` in the infrastructure package, you have injection without inversion.

## How the principles interact

- DIP + ISP give you the **ports** of hexagonal architecture.
- OCP usually relies on DIP (you need an abstraction to extend) and on LSP (extensions must behave).
- SRP keeps the number of reasons to touch a class low. That makes OCP possible.

## When not to apply SOLID

- An interface for a class with one implementation, no infrastructure behind it, and no test need. That is noise. Mockito can mock concrete classes.
- Splitting a cohesive 120-line service into five classes "for SRP". It makes navigation worse.
- Building a plugin system (OCP) for a variation that has happened once.
- YAGNI and the "rule of three" are the counterweights. Refactor toward SOLID when change actually arrives.

## Production story

A logistics company had a `ShipmentService` with a 400-line `calculateCost`. It used a `switch` over 9 carriers. Every new carrier contract meant editing it and re-testing all carriers. Regressions were frequent. One change shifted a rounding rule for every carrier. The team added a `CarrierPricing` interface with `supports(Carrier)`, and one bean per carrier. They wrote a contract test suite that every implementation had to pass: non-negative, currency matches, same output for the same input. And they moved the shared rounding into a `Money` value object. Adding a carrier became one new class plus its tests. The regressions in unrelated carriers stopped.

## Common follow-ups

- **"Which principle matters most?"** In practice, SRP and DIP. They drive testability and ownership at the team level.
- **"Is SOLID still relevant with functional style and records?"** Yes. The ideas carry over. Small focused functions (SRP). Higher-order functions as extension points (OCP). Function types as narrow interfaces (ISP).
- **"How does Spring help or hurt?"** It helps with DI and collection injection. It hurts when field injection and huge `@Service` classes hide dependencies. Use constructor injection.
- **"How do you spot LSP violations in review?"** Look for `instanceof` checks on an abstraction, overrides that throw `UnsupportedOperationException`, or overrides with stricter validation.

## Pitfalls

- Confusing DI (a framework feature) with DIP (a design principle).
- Interfaces named `IOrderService` / `OrderServiceImpl` with a single implementation and no reason to exist.
- Reading SRP as "one method per class".
- OCP done with reflection or string-based class loading that nobody can follow.
- Mocks that hide LSP violations, because no test runs against the real implementation.
