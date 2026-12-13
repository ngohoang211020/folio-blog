---
title: Explain SOLID with real examples from a Spring codebase.
topic: design-patterns
kind: concept
difficulty: easy
tags: [solid, oop, clean-code]
order: 10
spokenAnswer: >-
  Single responsibility: a class has one reason to change, so an OrderService doesn't also format emails and call the
  payment API directly. Open-closed: I add a new payment method by adding a new PaymentProvider implementation, not by
  editing a giant switch. Liskov: a subclass must honor the parent's contract, a classic violation is a read-only list
  that throws on add. Interface segregation: small focused interfaces, like separate reader and writer ports, so clients
  don't depend on methods they don't use. Dependency inversion: high-level code depends on abstractions, and Spring
  injects the implementation, which is what makes unit testing with fakes easy. I treat SOLID as guidelines, not rules:
  over-abstracting a simple CRUD service is its own problem.
createdAt: 2026-12-13T00:00:00.000Z
---

| Principle | Smell it prevents | Spring example |
|---|---|---|
| **S**ingle responsibility | God services | split `OrderService` / `OrderNotifier` / `PaymentGateway` |
| **O**pen–closed | growing `switch` on type | `List<PaymentProvider>` injected, pick by `supports(method)` |
| **L**iskov substitution | subclass breaks caller assumptions | `Square extends Rectangle`, unmodifiable list throwing on `add` |
| **I**nterface segregation | fat interfaces | `OrderReader` vs `OrderWriter` ports |
| **D**ependency inversion | domain depends on infrastructure | domain defines `PaymentPort`; adapter implements it (hexagonal) |

```java
public interface PaymentProvider {
    boolean supports(PaymentMethod m);
    PaymentResult pay(Order o);
}

@Service
class PaymentService {
    private final List<PaymentProvider> providers;          // OCP: new provider = new bean
    PaymentService(List<PaymentProvider> providers) { this.providers = providers; }

    PaymentResult pay(Order o) {
        return providers.stream().filter(p -> p.supports(o.method())).findFirst()
            .orElseThrow(() -> new UnsupportedPaymentMethod(o.method()))
            .pay(o);
    }
}
```

**Senior signal:** know when *not* to abstract (YAGNI) — one implementation rarely needs an interface unless it's a port to infrastructure or needed for testing.
