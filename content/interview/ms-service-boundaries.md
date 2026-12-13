---
title: How do you decide service boundaries? When is a monolith the better choice?
topic: microservices
kind: concept
difficulty: medium
tags: [ddd, architecture, modular-monolith]
order: 60
spokenAnswer: >-
  I draw boundaries around business capabilities and bounded contexts from domain-driven design, where a team can own
  the data and change it independently. Signals of a good boundary: high cohesion inside, few synchronous calls across,
  and its own database. Signs of a bad split are chatty calls, shared databases, and features that always need
  coordinated deploys across services, which is a distributed monolith. For a new product or a small team I'd start with a
  modular monolith: clear modules with enforced boundaries, for example with Spring Modulith or ArchUnit, one deployable,
  simple transactions. Then extract a service when there's a real reason: independent scaling, a different release
  cadence, team autonomy, or fault isolation. Microservices trade code complexity for operational complexity, so the
  organization needs the platform maturity to support them.
createdAt: 2026-12-13T00:00:00.000Z
---

## Heuristics for boundaries
- Bounded contexts (ubiquitous language changes → boundary), business capabilities.
- **Data ownership**: one service owns writes; others get events / read models.
- Conway's law: align with team structure (team topologies).
- Minimize synchronous chains; prefer async events across contexts.

## Distributed monolith smells
Shared DB schema · lock-step deployments · long synchronous call chains · shared domain libraries with business logic.

## Modular monolith first

| Modular monolith | Microservices |
|---|---|
| one deploy, local transactions | independent deploy/scale |
| cheap refactoring across modules | strong isolation, polyglot |
| needs discipline (ArchUnit, Spring Modulith) | needs platform: CI/CD, observability, service mesh, on-call |

**Strangler fig** to migrate: route traffic via gateway, extract one capability at a time, sync data with CDC until cut-over.
