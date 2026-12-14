---
title: "The Distributed Monolith: 40 microservices with separate repos and pipelines, yet 12 must deploy together for every feature. What went wrong and how do you untangle it?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, distributed-monolith, ddd, coupling, bounded-context, contract-testing, team-topologies]
order: 90
spokenAnswer: >-
  Separate repos and pipelines are just packaging. Independence comes from boundaries, and here the boundaries are
  wrong. Most likely the services were cut by technical layer or by table. Think of a customer service, an address
  service, and a validation service. They should have been cut by business capability. So now every feature cuts across
  many of them. This usually comes with long synchronous call chains. It comes with a shared library that carries domain
  models, breaking API changes without versioning, and sometimes a shared database. You pay all the costs of
  distribution: network latency, partial failure, and harder debugging. And you get none of the independent deploys. To
  untangle it, I start with data, not opinions. I mine Git and the release history for services that always change
  together. I pull the call graph and fan-out from distributed tracing. Then I run event storming with the domain
  experts to find the real bounded contexts. I merge nano-services that always move together. Where services stay
  separate, I replace runtime lookups with domain events and local read models. I make contracts backward compatible,
  with consumer-driven contract tests like Pact in CI. And I take business logic out of shared libraries. Finally, team
  ownership follows the capability. Sometimes the honest outcome is fewer services, or a modular monolith for part of
  the system.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A distributed monolith is a system that is **deployed** as many services but **changes** as one. The clearest sign is exactly this scenario: a dozen services that must release in lock-step. The root causes are almost always about coupling, not tooling. Boundaries are drawn around data or layers instead of capabilities. You see synchronous chains, shared domain libraries, shared schemas, and contracts without versions. The cure has a few steps. Measure the coupling. Redraw boundaries around bounded contexts (often by merging services). Switch to async integration where data can be eventually consistent. Enforce backward compatibility with contract tests. And align team ownership with the new boundaries. Microservices are a tool for scaling an organization. If they don't let teams ship on their own, they are only overhead.

## Symptoms and root causes

| Symptom | Likely root cause | How to confirm |
|---|---|---|
| Lock-step deployments | Breaking API changes, a shared DTO library, no versioning | The release calendar; PRs that touch N repos under the same ticket |
| Long sync chains (A to B to C to D) | Entity/CRUD services instead of capabilities | Trace depth and fan-out per request |
| One feature needs 6 teams | Boundaries by layer or by table | Mapping tickets to repos |
| Shared database | Coupling through the schema | Grep connection strings and DB users across services |
| Cascading outages | Synchronous coupling, no bulkheads | Incident timelines |
| "Common" library bumped every week | Domain logic in shared code | The dependency graph and how often the library changes |
| End-to-end test env always broken | Services can't be tested alone | CI flakiness, fights over staging |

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

Say you want to add "gift addresses". You change `Address` in `shared-domain.jar`. Then you change the address, customer, tax, validation, and order services. All of them must agree on the new shape at the same time. That's one feature, six deploys, and one release train.

The usual origins:

1. **Splitting by noun.** Each table (customer, address, product) became a service. But business behaviors ("place order", "price a basket") span many nouns.
2. **Splitting too early.** Nobody understood the domain yet, so the boundaries froze early guesses.
3. **Reuse over autonomy.** A shared library for the domain model "to avoid duplication" turns every model change into an upgrade for the whole fleet.
4. **Synchronous everything.** REST calls for data that could have been copied over with events.
5. **Conway's law in reverse.** Teams organized by layer (frontend, backend, DB) build services shaped like layers.

## Step 1: measure coupling

Opinions about boundaries are cheap. Data settles arguments.

- **Change coupling from Git.** For each pair of services, how often do they change in the same week, or under the same ticket key? Tools like `code-maat`, or a simple script over `git log --name-only` across repos, give you a co-change matrix.
- **Runtime coupling from tracing.** OpenTelemetry traces give you the call graph, the call depth, the fan-out per endpoint, and which calls sit on the critical path.
- **Data coupling.** Which services read which tables? Which DTOs show up in which APIs?
- **Deployment coupling.** Check the release notes. Which services always ship together?

A rule of thumb falls out of this: **any pair that changes together more than, say, 60% of the time is a candidate to merge or to re-cut.**

## Step 2: redraw boundaries

Run event storming with domain experts. Lay out domain events ("OrderPlaced", "PaymentCaptured", "ParcelShipped") on a timeline. Then look for the places where the language and the ownership change. Those seams are your bounded contexts. A typical outcome:

| Before (12 services) | After (4 contexts) |
|---|---|
| order, validation, cart | **Ordering** |
| pricing, discount, tax | **Pricing** |
| customer, address, preferences | **Customer** |
| inventory, reservation, warehouse-sync | **Fulfillment** |

Merging is not failure. Give each context one well-structured service, with packages enforced by ArchUnit or Spring Modulith. You keep the internal structure, and you remove network hops and lock-step deploys.

```java
// Spring Modulith: verify module boundaries inside a merged service
@Test
void verifiesModularStructure() {
    ApplicationModules.of(OrderingApplication.class).verify(); // fails on illegal cross-module access
}
```

## Step 3: replace runtime lookups with events

Ordering doesn't need to call Customer on every request to get a shipping address. Instead, it subscribes to `CustomerAddressChanged` and keeps a local projection of what it needs.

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

Now Customer can be down or redeployed, and checkout keeps working. The cost is eventual consistency. That is fine for addresses. It is wrong for something like available credit.

## Step 4: make deployments independent

- **Only backward-compatible changes.** Add fields. Never rename or remove in place (expand and contract).
- **Consumer-driven contract tests** (Pact or Spring Cloud Contract). Consumers publish what they expect. The provider's CI checks those expectations before merge. `can-i-deploy` checks gate releases.
- **Tolerant readers.** Ignore unknown JSON fields (`FAIL_ON_UNKNOWN_PROPERTIES` turned off, which is Spring Boot's default).
- **Versioned events**, with a schema registry in `BACKWARD` or `FULL` compatibility mode.
- **Shared libraries only for technical concerns** (logging, tracing, security filters). Version them, and never force everyone to upgrade at the same time.

## Step 5: align teams

Each team owns one context end to end: code, data, on-call, and roadmap. In Team Topologies terms, that is a "stream-aligned" team. If two teams must coordinate for most features, then either the boundary or the team split is wrong.

## Production story

A logistics company had 38 services and a release train every two weeks. The reason: 11 of the services shared a `logistics-model` library. Co-change analysis showed that the shipment, parcel, label, and tracking-number services changed together in 80% of weeks. They were merged into one "Shipping" service with internal modules. The pricing chain (rate-service calling zone-service calling surcharge-service) was folded into a single Pricing context. The other integrations moved to Kafka events with Avro schemas. After two quarters they had 24 services. Each one could deploy on its own, several times a day. Checkout p99 latency dropped by about a third, thanks to fewer hops. And the release train was gone.

## Distributed monolith vs modular monolith vs microservices

| Aspect | Distributed monolith | Modular monolith | Microservices done well |
|---|---|---|---|
| Deploy unit | Many, but coupled | One | Many, independent |
| Network calls | Many, synchronous | In-process | Fewer, often async |
| Failure isolation | Poor (failures cascade) | At the process level | Good, with bulkheads |
| Team autonomy | Low | Medium (shared release) | High |
| Operational cost | High | Low | High |

## Common follow-ups

- **"How do you merge services without a big bang?"** First move the code behind the existing API (one service proxies to the other). Then switch the callers. Then retire the old deployment. Data moves last, often through CDC.
- **"What size should a service be?"** Size it by a bounded context and by one team's cognitive load. Not by lines of code.
- **"Isn't duplicating data bad?"** Duplicated projections with a clear owner are fine. The source of truth stays single. Duplicated *logic* in shared libraries is the real problem.
- **"How do you stop it happening again?"** Write architecture decision records for new services. Hold a light review that asks "which team owns it, and what does it do on its own?". And make contract tests a CI gate.

## Pitfalls

- Treating "more services" as progress. Count independent deploys, not repos.
- Splitting the code but keeping one shared schema.
- Replacing synchronous calls with synchronous calls over a message broker (request/reply everywhere).
- A "platform-commons" jar full of domain entities that everyone must upgrade.
- Redrawing boundaries in a workshop without looking at change data and runtime data.
- Forgetting the organization. Boundaries that don't match team ownership drift back.
