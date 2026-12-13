---
title: "The Distributed Monolith: 40 microservices with separate repos and pipelines, yet 12 must deploy together for every feature. What went wrong and how do you untangle it?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, distributed-monolith, ddd, coupling]
order: 90
spokenAnswer: >-
  The services were probably sliced by technical layer or by database table, like a customer service, an address service
  and a validation service, rather than by business capability. So every feature cuts across many of them, they call each
  other synchronously in long chains, share data models or libraries with business logic, and maybe even share a
  database. That's all the costs of distribution with none of the independence. To untangle it, I'd first measure the
  coupling: which services change together in commits and releases, and the synchronous call graph from tracing. Then
  redraw boundaries around bounded contexts and merge overly granular services that always change together. Replace
  chatty synchronous calls with asynchronous events and local read models, make contracts backward compatible with
  consumer-driven contract tests so services can deploy independently, and give each team ownership of a whole capability.
createdAt: 2026-12-13T00:00:00.000Z
---

## Symptoms → root causes

| Symptom | Likely cause |
|---|---|
| lock-step deployments | breaking API changes, shared DTO libraries, no versioning |
| long sync call chains (A→B→C→D) | entity/CRUD services instead of capabilities |
| one feature = 6 teams | boundaries by layer/table, not by domain |
| shared database | hidden coupling via schema |
| cascading outages | sync coupling, no bulkheads |

## Untangling plan
1. **Measure**: change coupling from Git (files/services that change together), call graph & fan-out from traces.
2. **Redraw boundaries** with event storming → bounded contexts; **merge** nano-services that always change together.
3. **Async integration**: domain events + local read models instead of runtime lookups.
4. **Independent deployability**: backward-compatible contracts, Pact contract tests in CI, versioning policy.
5. **Remove shared business libraries** (keep only technical ones: logging, tracing).
6. **Team topology**: one team owns one capability end-to-end.

**Mature answer:** fewer, well-bounded services (or a modular monolith) often beat 40 tiny ones.
