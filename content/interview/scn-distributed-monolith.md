---
title: "The Distributed Monolith: 40 microservices with separate repos and pipelines, yet 12 must deploy together for every feature. What went wrong and how do you untangle it?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, distributed-monolith, ddd, coupling, bounded-context, contract-testing, team-topologies]
order: 90
spokenAnswer: >-
  Separate repos and pipelines are just packaging. Independence comes from boundaries, and here the boundaries are wrong.
  Most likely the services were cut by technical layer or by table, a customer service, an address service, a validation
  service, instead of by business capability, so every feature cuts across many of them. Usually that comes with long
  synchronous call chains, a shared library that carries domain models, breaking API changes without versioning, and
  sometimes a shared database. You pay all the costs of distribution, network latency, partial failure, harder
  debugging, and get none of the independent deployability. To untangle it I start with data, not opinions. I mine Git
  and the release history for services that always change together, and I pull the call graph and fan-out from
  distributed tracing. Then I run event storming with the domain experts to find real bounded contexts, and I merge
  nano-services that always move together. Where services stay separate, I replace runtime lookups with domain events
  and local read models, make contracts backward compatible with consumer-driven contract tests like Pact in CI, and
  remove business logic from shared libraries. Finally, team ownership follows the capability. Sometimes the honest
  outcome is fewer services, or a modular monolith for part of the system.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A distributed monolith is a system that is **deployed** as many services but **changes** as one. The tell-tale sign is exactly the scenario: lock-step releases across a dozen services. Root causes are almost always about coupling, not tooling: boundaries drawn around data or layers instead of capabilities, synchronous chains, shared domain libraries, shared schemas and non-versioned contracts. The cure is to measure coupling, redraw boundaries around bounded contexts (often merging services), switch to asynchronous integration where data can be eventually consistent, enforce backward compatibility with contract tests, and align team ownership with the new boundaries. Microservices are an organisational scaling tool; if they don't let teams ship independently, they are only overhead.

## Symptoms and root causes

| Symptom | Likely root cause | How to confirm |
|---|---|---|
| Lock-step deployments | Breaking API changes, shared DTO library, no versioning | Release calendar, PRs that touch N repos with the same ticket |
| Long sync chains (A to B to C to D) | Entity/CRUD services instead of capabilities | Trace depth and fan-out per request |
| One feature needs 6 teams | Boundaries by layer or table | Ticket-to-repo mapping |
| Shared database | Coupling through the schema | Grep connection strings, DB users across services |
| Cascading outages | Synchronous coupling, no bulkheads | Incident timelines |
| "Common" library bumped weekly | Domain logic in shared code | Dependency graph, library change frequency |
| End-to-end test env always broken | Services can't be tested alone | CI flakiness, staging contention |

## How it typically happens

```mermaid
flowchart LR
  UI["Checkout UI"] --> OS["order-service"]
  OS --> CS["customer-service"]
  CS --> AS["address-service"]
  OS --> PS["pricing-service"]
  PS --> DS["discount-service"]
  PS --> TS["tax-service"]
  TS --> AS
  OS --> VS["validation-service"]
  VS --> CS
  OS --> IS["inventory-service"]
  LIB[["shared-domain.jar"]] -.-> OS
  LIB -.-> CS
  LIB -.-> PS
  LIB -.-> VS
```

Adding "gift addresses" means changing `Address` in `shared-domain.jar`, then address, customer, tax, validation and order services, all of which must agree on the new shape at the same time. That's one feature, six deploys, one release train.

The usual origins:

1. **Decomposition by noun.** Each table (customer, address, product) became a service. But business behaviours ("place order", "price a basket") span many nouns.
2. **Premature splitting.** The domain wasn't understood yet, so boundaries froze early guesses.
3. **Reuse over autonomy.** A shared library for the domain model "to avoid duplication" makes every model change a fleet-wide upgrade.
4. **Synchronous everything.** REST calls for data that could have been replicated with events.
5. **Conway's law in reverse.** Teams organised by layer (frontend, backend, DB) produce services shaped like layers.

## Step 1: measure coupling

Opinions about boundaries are cheap; data settles arguments.

- **Change coupling from Git.** For each pair of services, how often do they change in the same week or under the same ticket key? Tools like `code-maat` or a simple script over `git log --name-only` across repos produce a co-change matrix.
- **Runtime coupling from tracing.** OpenTelemetry traces give the call graph, call depth, fan-out per endpoint, and which calls are on the critical path.
- **Data coupling.** Which services read which tables; which DTOs appear in which APIs.
- **Deployment coupling.** Release notes: which services are always released together.

The rule of thumb that falls out: **any pair that changes together more than, say, 60% of the time is a candidate to merge or to re-cut.**

## Step 2: redraw boundaries

Run event storming with domain experts: lay out domain events ("OrderPlaced", "PaymentCaptured", "ParcelShipped") on a timeline, then find where language and ownership change. Those seams are bounded contexts. Typical outcome:

| Before (12 services) | After (4 contexts) |
|---|---|
| order, validation, cart | **Ordering** |
| pricing, discount, tax | **Pricing** |
| customer, address, preferences | **Customer** |
| inventory, reservation, warehouse-sync | **Fulfilment** |

Merging is not failure. A well-modularised service per context (packages enforced with ArchUnit or Spring Modulith) keeps internal structure while removing network hops and lock-step deploys.

```java
// Spring Modulith: verify module boundaries inside a merged service
@Test
void verifiesModularStructure() {
    ApplicationModules.of(OrderingApplication.class).verify(); // fails on illegal cross-module access
}
```

## Step 3: replace runtime lookups with events

Ordering doesn't need to call Customer on every request to get a shipping address. It subscribes to `CustomerAddressChanged` and keeps a local projection of what it needs.

```java
@Component
@RequiredArgsConstructor
class CustomerProjection {
    private final ShippingAddressRepository addresses;   // Ordering's own table

    @KafkaListener(topics = "customer.events", groupId = "ordering")
    void on(CustomerAddressChanged e) {
        // idempotent upsert keyed by customerId, guarded by event version
        addresses.upsertIfNewer(e.customerId(), e.version(), e.toShippingAddress());
    }
}
```

Now Customer can be down or redeployed without breaking checkout. The cost is eventual consistency, which is fine for addresses and wrong for, say, available credit.

## Step 4: make deployments independent

- **Backward-compatible changes only**: add fields, never rename or remove in place (expand and contract).
- **Consumer-driven contract tests** (Pact or Spring Cloud Contract): consumers publish expectations; the provider's CI verifies them before merge. `can-i-deploy` checks gate releases.
- **Tolerant readers**: ignore unknown JSON fields (`FAIL_ON_UNKNOWN_PROPERTIES` disabled, which is Spring Boot's default).
- **Versioned events** with a schema registry in `BACKWARD` or `FULL` compatibility mode.
- **Shared libraries only for technical concerns** (logging, tracing, security filters), versioned and never forcing a simultaneous upgrade.

## Step 5: align teams

Each team owns a context end to end: code, data, on-call, roadmap. A "stream-aligned" team in Team Topologies terms. If two teams must coordinate for most features, either the boundary or the team split is wrong.

## Production story

A logistics company had 38 services and a fortnightly release train because 11 of them shared a `logistics-model` library. Co-change analysis showed that shipment, parcel, label and tracking-number services changed together in 80% of weeks. They were merged into one "Shipping" service with internal modules. The pricing chain (rate-service calling zone-service calling surcharge-service) was collapsed into a single Pricing context. Remaining integrations moved to Kafka events with Avro schemas. After two quarters: 24 services, each deployable on its own several times a day, p99 checkout latency down by roughly a third because of fewer hops, and the release train was abolished.

## Distributed monolith vs modular monolith vs microservices

| Aspect | Distributed monolith | Modular monolith | Microservices done well |
|---|---|---|---|
| Deploy unit | Many, but coupled | One | Many, independent |
| Network calls | Many, synchronous | In-process | Fewer, often async |
| Failure isolation | Poor (cascades) | Process-level | Good with bulkheads |
| Team autonomy | Low | Medium (shared release) | High |
| Operational cost | High | Low | High |

## Common follow-ups

- **"How do you merge services without a big bang?"** Move code behind the existing API first (one service proxies the other), switch callers, then retire the old deployment. Data moves last, often via CDC.
- **"What size should a service be?"** Sized by a bounded context and one team's cognitive load, not lines of code.
- **"Isn't duplicating data bad?"** Duplicated, owned projections are fine; the source of truth stays single. Duplicated *logic* in shared libraries is the real problem.
- **"How do you stop it happening again?"** Architecture decision records for new services, a lightweight review that asks "which team owns it and what does it do on its own?", and contract tests as a CI gate.

## Pitfalls

- Treating "more services" as progress. Count independent deploys, not repos.
- Splitting the code but keeping one shared schema.
- Replacing synchronous calls with synchronous calls over a message broker (request/reply everywhere).
- A "platform-commons" jar with domain entities that everyone must upgrade.
- Re-drawing boundaries in a workshop without looking at change and runtime data.
- Forgetting the organisation: boundaries that don't match team ownership drift back.
