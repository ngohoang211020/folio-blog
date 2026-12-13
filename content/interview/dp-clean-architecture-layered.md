---
title: Layered vs Clean Architecture vs Hexagonal — what's the real difference?
topic: design-patterns
kind: concept
difficulty: medium
tags: [clean-architecture, layered, ddd]
order: 60
spokenAnswer: >-
  Classic layered architecture goes controller, service, repository, and dependencies flow downward, so the business layer
  ends up depending on the persistence layer and the database schema tends to drive the domain. Clean architecture,
  hexagonal and onion are variations of the same idea: invert that dependency so business rules sit at the center and
  infrastructure depends on them through interfaces. Clean architecture names the rings, entities, use cases, interface
  adapters, frameworks, while hexagonal talks about ports and adapters, but the dependency rule is the same. In interviews
  I'd say: layered is fine and fast for CRUD-heavy services; inverted architectures pay off when domain logic is complex
  or long-lived. I'd also mention package-by-feature over package-by-layer, which keeps related code together.
createdAt: 2026-12-13T00:00:00.000Z
---

| | Layered (N-tier) | Clean / Hexagonal / Onion |
|---|---|---|
| Dependency direction | UI → service → **DB** | everything → **domain** |
| Domain depends on | JPA entities, repositories | nothing (pure Java) |
| Testing business rules | needs DB or mocks of repos | plain unit tests with fakes |
| Best for | CRUD, admin tools, prototypes | complex rules, long-lived core domains |
| Cost | low | more interfaces & mapping |

## The dependency rule
> Source code dependencies point only inward. Nothing in an inner circle knows anything about an outer circle.

## Practical middle ground
- Package **by feature** (`order/`, `payment/`), not by layer (`controllers/`, `services/`).
- Keep JPA entities out of the API (DTOs/records at the edge).
- Extract ports only where infrastructure is likely to change or tests need it.
- Spring Modulith / ArchUnit to verify module boundaries.
