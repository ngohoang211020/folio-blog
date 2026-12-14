---
title: How do you decide service boundaries? When is a monolith the better choice?
topic: microservices
kind: concept
difficulty: medium
tags: [ddd, architecture, modular-monolith, bounded-context, spring-modulith, archunit, strangler-fig, conways-law]
order: 60
spokenAnswer: >-
  I draw boundaries around business capabilities and bounded contexts from domain driven design. These are places
  where the language and rules are consistent, and where one team can own the data and change it on its own. For
  example, a product in the catalog context is a description with images. In inventory, it is a quantity in a
  warehouse. That difference in meaning hints at a boundary. Good boundaries show high cohesion inside and few
  synchronous calls across. Each service owns its own database, and a feature usually changes only one service. Bad
  splits show up as chatty calls, shared database tables, shared libraries full of business logic, and deployments
  that must happen in lockstep. That is a distributed monolith, with all the costs and none of the benefits. For a new
  product or a small team, I start with a modular monolith. It is one deployable with clearly separated modules,
  enforced with Spring Modulith or ArchUnit. Modules talk through APIs or in process events. That keeps simple
  transactions and cheap refactoring while we are still learning the domain. I extract a service only for a concrete
  reason. For example, very different scaling needs, a different release pace, team autonomy, fault isolation, or
  compliance. And I remind people that microservices trade code complexity for operational complexity. So before
  splitting, the organization needs the platform, CI and CD, observability and on call maturity.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A service boundary is a **boundary of data ownership and team ownership**. It is not a way to organize code. Draw it where the domain naturally splits (bounded contexts), where data can have a single writer, and where a team can ship without coordinating with others. Maybe you cannot see those lines clearly yet. Or maybe you have fewer than a few teams. Then a **modular monolith** gives you most of the design benefit at a fraction of the operational cost. And it keeps the door open to extract services later.

## How to find boundaries

### 1. Bounded contexts and ubiquitous language

The strongest signal is the same word meaning different things:

| Term | Catalog context | Inventory context | Billing context |
|---|---|---|---|
| Product | Title, description, images, SEO | SKU, quantity per warehouse, reorder level | Price, tax category |
| Customer | (not relevant) | (not relevant) | Billing address, payment methods, credit terms |
| Order | (not relevant) | Allocation request | Invoice lines |

What if you force one shared `Product` entity across all three? You end up with a 90-column table that every team is afraid to change. Event Storming workshops are a practical way to find these contexts. You put domain events on a timeline, group them, and look for the places where the language shifts.

### 2. Business capabilities

Capabilities are what the business does: pricing, fulfillment, payments, identity. They are more stable than org charts or UI screens. A service that is aligned to a capability changes for one business reason.

### 3. Data ownership

Each piece of data has **one writer**. Others get it in one of two ways:

- Synchronous queries to the owner, when they need fresh data and can live with the dependency.
- Events and a local read model, when they need autonomy and can live with some lag.

Say two candidate services both need to write the same table inside one transaction to keep a rule true. Then they are probably one service.

### 4. Conway's law and team topology

Systems copy the communication structure of the organizations that build them. Align services with **stream-aligned teams**. A service owned by three teams is owned by none. The "inverse Conway maneuver" means you shape the teams to get the architecture you want.

### 5. Coupling and change patterns

Look at the history. Which modules change together, in the same commits or tickets? If there is high change coupling across a proposed boundary, the boundary is wrong.

```mermaid
flowchart LR
    subgraph Ordering
      O["Order<br/>owns orders"]
    end
    subgraph Inventory
      I["Stock<br/>owns stock levels"]
    end
    subgraph Billing
      B["Invoice<br/>owns invoices"]
    end
    O -- "OrderPlaced event" --> I
    O -- "OrderPlaced event" --> B
    I -- "StockReserved event" --> O
    O -. "sync: check price" .-> P["Pricing<br/>owns prices"]
```

## Signals of a good vs bad boundary

| Good boundary | Distributed monolith smell |
|---|---|
| Most features touch one service | Every feature needs 3 coordinated PRs and a release train |
| Its own database schema, with no outside readers | A shared schema, where other teams query your tables directly |
| Mostly async interaction across contexts | Long synchronous call chains (A → B → C → D) per request |
| A small, stable published contract | A shared "common-domain" jar with entities and business rules |
| Independent deploy, independent rollback | Lockstep deploys, version matrices |
| A failure in one degrades one feature | One service down takes the whole product down |

Here is a quick check with numbers. The availability of a synchronous chain is the product of its parts. Four services at 99.9% each, in a chain, give about 99.6%. That is roughly three hours of extra downtime a month.

## The modular monolith

You have one deployable and one database (each module owns its schema or tables). But you keep **strict module boundaries**:

- Modules expose an API package. Internals are package-private or sit in `internal` subpackages.
- No module touches another module's tables.
- Modules talk through module APIs or in-process domain events.

Spring Modulith lets you verify this:

```java
// Each top-level package under the application package is a module:
// com.shop.ordering, com.shop.inventory, com.shop.billing
class ModularityTests {
    ApplicationModules modules = ApplicationModules.of(ShopApplication.class);

    @Test
    void verifiesModularStructure() {
        modules.verify();   // fails on cycles and on access to another module's internal types
    }
}

// Cross-module communication through events, published transactionally
@Service
@RequiredArgsConstructor
class OrderService {
    private final ApplicationEventPublisher events;

    @Transactional
    public void place(Order order) {
        // ... persist order
        events.publishEvent(new OrderPlaced(order.id(), order.lines()));
    }
}

@Component
class InventoryListener {
    @ApplicationModuleListener   // async, transactional, after commit; persisted in the event publication registry
    void on(OrderPlaced event) { /* reserve stock */ }
}
```

For plain Spring projects, ArchUnit is the alternative:

```java
@ArchTest
static final ArchRule billingDoesNotTouchOrderingInternals =
    noClasses().that().resideInAPackage("..billing..")
               .should().dependOnClassesThat().resideInAPackage("..ordering.internal..");
```

Later, a module may need to become a service. Then its events become Kafka messages (Spring Modulith can externalize them). Its API becomes HTTP/gRPC. Its tables move to their own database. That is a much smaller step than untangling a big ball of mud.

## Monolith vs microservices

| | Modular monolith | Microservices |
|---|---|---|
| Deployment | One artifact | Many, independent |
| Transactions | Local ACID across modules | Sagas, outbox, eventual consistency |
| Refactoring boundaries | Cheap, done in the IDE | Expensive, needs API and data migration |
| Scaling | The whole app scales together | Per service |
| Fault isolation | Process level only | Per service (if designed well) |
| Team autonomy | Shared release, needs discipline | High, if the boundaries are right |
| Platform needs | CI, basic monitoring | CI/CD per service, tracing, service discovery, on-call per team |
| Good when | Early product, under about 3 to 4 teams, the domain still moving | Several teams, different scaling or compliance needs, a stable domain |

## Valid reasons to extract a service

- **A different scaling profile**: an image-processing or search-indexing workload that needs 20x the CPU of the rest.
- **A different release pace or risk**: pricing rules that change daily vs a stable ledger.
- **Team autonomy**: a team that is blocked by the shared release train.
- **Fault isolation**: a flaky integration that should not crash checkout.
- **Compliance / security**: card handling in PCI scope, isolated to shrink the audit scope.
- **Technology**: a component that truly needs another runtime.

"It's cleaner" or "everyone does microservices" are not reasons.

## Migrating: the strangler fig

1. Put a routing layer (an API gateway or proxy) in front of the monolith.
2. Pick one capability with clear data ownership and clear value (often one that is read-heavy or changes fast).
3. Build the new service. While both exist, sync its data from the monolith with CDC.
4. Shift traffic step by step (by endpoint, then by percentage), and compare results.
5. Make the new service the writer, stop syncing, and delete the monolith code.

## Production story

A startup split its monolith into 14 services in its first year, with 9 engineers. The services shared one PostgreSQL database "for now". User registration needed 5 synchronous calls. A release meant deploying 6 services in a fixed order. Lead time grew from days to weeks, and incidents doubled. So they merged back into a modular monolith with 6 Spring Modulith modules. They kept separate services only for PDF rendering (a very different CPU and memory profile) and the payment integration (PCI scope). Deploys went back to several per day. Two years later, with 6 teams, they extracted the search and pricing modules. It was a mostly mechanical change, because the module APIs and events already existed.

## Common follow-ups

- **"How big should a service be?"** Big enough to own a coherent capability and its data. Small enough for one team to understand. Lines of code is the wrong metric.
- **"Can services share a database?"** The same server with separate schemas and credentials, yes. Shared tables, no.
- **"How do you handle data many services need, like the customer name?"** The owner publishes events. Consumers keep the small slice they need in a local read model.
- **"Shared libraries?"** Technical ones (logging, tracing, security filters) are fine. Shared domain models create coupling.
- **"How do you know a split went wrong?"** Change coupling, lockstep deploys, chatty traffic in traces, and teams waiting on each other.

## Pitfalls

- Splitting by technical layer (a "database service", a "validation service") instead of by capability.
- Entity services (`CustomerService`, `OrderService` as CRUD wrappers) with all the logic in an orchestrating layer.
- Database tables shared across services.
- Microservices before CI/CD, observability, and on-call ownership exist.
- A modular monolith with no enforcement. It quietly decays into a big ball of mud.
- Extracting the most tangled module first, instead of one with clear boundaries.
