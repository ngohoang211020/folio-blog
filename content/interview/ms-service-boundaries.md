---
title: How do you decide service boundaries? When is a monolith the better choice?
topic: microservices
kind: concept
difficulty: medium
tags: [ddd, architecture, modular-monolith, bounded-context, spring-modulith, archunit, strangler-fig, conways-law]
order: 60
spokenAnswer: >-
  I draw boundaries around business capabilities and bounded contexts from domain driven design, places where the
  language and rules are consistent and where one team can own the data and change it independently. For example, a
  product in the catalog context is a description with images, while in inventory it is a quantity in a warehouse, and
  that difference in meaning is a hint for a boundary. Good boundaries show high cohesion inside, few synchronous calls
  across, each service owning its own database, and features that usually change only one service. Bad splits show up
  as chatty calls, shared database tables, shared libraries full of business logic, and deployments that must happen
  in lockstep, which is a distributed monolith with all the costs and none of the benefits. For a new product or a
  small team I start with a modular monolith, one deployable with clearly separated modules, enforced with Spring
  Modulith or ArchUnit, and modules talking through APIs or in process events. That keeps simple transactions and cheap
  refactoring while the domain is still being discovered. I extract a service only when there is a concrete reason,
  like very different scaling needs, a different release cadence, team autonomy, fault isolation, or compliance. And I
  remind people that microservices trade code complexity for operational complexity, so the organization needs the
  platform, CI and CD, observability and on call maturity before splitting.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A service boundary is a **data-ownership and team-ownership boundary**, not a code-organization choice. Draw it where the domain naturally separates (bounded contexts), where data can have a single writer, and where a team can ship without coordinating. If you cannot yet see those lines clearly, or you have fewer than a few teams, a **modular monolith** gives you most of the design benefit at a fraction of the operational cost, and leaves the door open to extract services later.

## How to find boundaries

### 1. Bounded contexts and ubiquitous language

The same word meaning different things is the strongest signal:

| Term | Catalog context | Inventory context | Billing context |
|---|---|---|---|
| Product | Title, description, images, SEO | SKU, quantity per warehouse, reorder level | Price, tax category |
| Customer | (not relevant) | (not relevant) | Billing address, payment methods, credit terms |
| Order | (not relevant) | Allocation request | Invoice lines |

Trying to force one shared `Product` entity across all three is how you get a 90-column table that every team is afraid to change. Event Storming workshops are a practical way to discover these contexts: put domain events on a timeline, cluster them, and look for where the language shifts.

### 2. Business capabilities

Capabilities are what the business does (pricing, fulfilment, payments, identity), and they are more stable than org charts or UI screens. Services aligned to capabilities change for one business reason.

### 3. Data ownership

Each piece of data has **one writer**. Others get it through:

- Synchronous queries to the owner (when they need fresh data and can tolerate the dependency)
- Events and a local read model (when they need autonomy and can tolerate lag)

If two candidate services both need to write the same table inside one transaction to keep an invariant, they are probably one service.

### 4. Conway's law and team topology

Systems mirror the communication structure of the organisations that build them. Align services with **stream-aligned teams**; a service owned by three teams is owned by none. The "inverse Conway manoeuvre" means shaping teams to get the architecture you want.

### 5. Coupling and change patterns

Look at history: which modules change together in the same commits or tickets? High change coupling across a proposed boundary means the boundary is wrong.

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
| Own database schema, no foreign readers | Shared schema, other teams query your tables directly |
| Mostly async interaction across contexts | Long synchronous call chains (A → B → C → D) per request |
| Small, stable published contract | Shared "common-domain" jar with entities and business rules |
| Independent deploy, independent rollback | Lockstep deploys, version matrices |
| Failure in one degrades one feature | One service down takes the product down |

A quick quantitative check: availability of a synchronous chain is the product of its parts. Four services at 99.9% each in a chain give about 99.6%, roughly three hours of extra downtime a month.

## The modular monolith

One deployable, one database (with schema or table ownership per module), but **strict module boundaries**:

- Modules expose an API package; internals are package-private or in `internal` subpackages.
- No cross-module access to another module's tables.
- Communication via module APIs or in-process domain events.

Spring Modulith makes this verifiable:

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

ArchUnit is the alternative for plain Spring projects:

```java
@ArchTest
static final ArchRule billingDoesNotTouchOrderingInternals =
    noClasses().that().resideInAPackage("..billing..")
               .should().dependOnClassesThat().resideInAPackage("..ordering.internal..");
```

When a module later needs to become a service, its events become Kafka messages (Spring Modulith can externalize them), its API becomes HTTP/gRPC, and its tables move to their own database. That is a much smaller step than untangling a big ball of mud.

## Monolith vs microservices

| | Modular monolith | Microservices |
|---|---|---|
| Deployment | One artifact | Many, independent |
| Transactions | Local ACID across modules | Sagas, outbox, eventual consistency |
| Refactoring boundaries | Cheap, IDE-level | Expensive, API and data migration |
| Scaling | Whole app scales together | Per service |
| Fault isolation | Process-level only | Per service (if designed well) |
| Team autonomy | Shared release, needs discipline | High, if boundaries are right |
| Platform needs | CI, basic monitoring | CI/CD per service, tracing, service discovery, on-call per team |
| Good when | Early product, under ~3 to 4 teams, domain still moving | Several teams, divergent scaling or compliance needs, stable domain |

## Valid reasons to extract a service

- **Different scaling profile**: an image-processing or search-indexing workload that needs 20x the CPU of the rest.
- **Different release cadence or risk**: pricing rules changing daily vs a stable ledger.
- **Team autonomy**: a team blocked by the shared release train.
- **Fault isolation**: a flaky integration that should not crash checkout.
- **Compliance / security**: PCI-scoped card handling isolated to shrink audit scope.
- **Technology**: a component that genuinely needs another runtime.

"It's cleaner" or "everyone does microservices" are not reasons.

## Migrating: the strangler fig

1. Put a routing layer (API gateway or proxy) in front of the monolith.
2. Pick one capability with clear data ownership and value (often a read-heavy or fast-changing one).
3. Build the new service; sync its data from the monolith with CDC while both exist.
4. Shift traffic gradually (by endpoint, then percentage), compare results.
5. Make the new service the writer, stop syncing, delete the monolith code.

## Production story

A startup split its monolith into 14 services in its first year with 9 engineers. Services shared one PostgreSQL database "temporarily", user registration needed 5 synchronous calls, and a release required deploying 6 services in order. Lead time grew from days to weeks and incidents doubled. They merged back into a modular monolith with 6 Spring Modulith modules, kept a separate service only for the PDF rendering workload (very different CPU and memory profile) and the payment integration (PCI scope). Deploys went back to several per day. Two years later, with 6 teams, they extracted the search and pricing modules, a mostly mechanical change because the module APIs and events already existed.

## Common follow-ups

- **"How big should a service be?"** Big enough to own a coherent capability and its data, small enough for one team to understand. Lines of code is the wrong metric.
- **"Can services share a database?"** Same server, separate schemas and credentials, yes; shared tables, no.
- **"How do you handle data needed by many services, like customer name?"** Owner publishes events; consumers keep the small slice they need in a local read model.
- **"Shared libraries?"** Technical ones (logging, tracing, security filters) are fine; shared domain models create coupling.
- **"How do you know a split went wrong?"** Change coupling, lockstep deploys, chatty traffic in traces, and teams waiting on each other.

## Pitfalls

- Splitting by technical layer (a "database service", a "validation service") instead of by capability.
- Entity services (`CustomerService`, `OrderService` as CRUD wrappers) with all logic in an orchestrating layer.
- Shared database tables across services.
- Microservices before CI/CD, observability and on-call ownership exist.
- A modular monolith without enforcement, which quietly decays into a big ball of mud.
- Extracting the most entangled module first instead of a well-bounded one.
