---
title: "Shared Database vs Joins: after splitting the monolith, developers can't JOIN across domains for reports and complex API responses. How do you aggregate cross-service data?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, cqrs, api-composition, shared-database, read-model, cdc, bff, data-warehouse]
order: 100
spokenAnswer: >-
  The tempting answer is to let services read each other's tables again, but that brings back the coupling we split the
  monolith to escape, because every schema change can break another team. So I pick a pattern per use case. For
  detail views that need a few records, like an order page with the customer name and payment status, I use API
  composition: a BFF or aggregator calls the owning services in parallel and joins in memory. It's simple and always
  fresh, but latency is bounded by the slowest call, and I need timeouts and a plan for partial failure, for example
  showing the order without the payment badge. For anything that filters, sorts or pages across domains, like search
  orders by customer region and payment status, composition breaks down, so I build a CQRS read model. Each service
  publishes domain events, or I capture changes with CDC, and a query service projects them into a denormalised table or
  an Elasticsearch index designed for exactly those queries. It's eventually consistent, so I agree the acceptable lag
  with the business and expose it as a metric. For analytics and reporting, the cleanest option is CDC into a warehouse
  like BigQuery, Snowflake or ClickHouse, so heavy queries never touch operational databases.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Losing `JOIN` is the price of database-per-service, and it's paid on purpose: each service can evolve its schema, scale its store and deploy alone. Cross-domain reads are then answered by moving **data** to where the query runs, not by moving **queries** into other teams' databases. Use **API composition** for small, fresh, key-based lookups; **CQRS read models** (fed by events or CDC) for filtered, sorted, paginated cross-domain queries; **local projections** when one service repeatedly needs a slice of another's data; and a **data warehouse** for reporting. Each trades freshness, complexity and cost differently, and a mature system uses all of them.

## Why not just share the database?

| Problem | Effect |
|---|---|
| Schema coupling | Renaming a column in Customer breaks Order's queries; deploys become coordinated |
| Hidden contracts | Nobody knows who reads which table; changes become risky |
| Performance coupling | A reporting query on Order's tables slows checkout |
| Ownership confusion | Two services writing the same table produce conflicting invariants |
| Scaling limits | Can't move Customer to a different engine or shard it independently |

A read-only replica or a set of published **views** owned by the providing team is a softer compromise (the view is the contract), but it still couples deployments and engines. Treat it as a transitional step.

## Option 1: API composition

```mermaid
sequenceDiagram
  participant UI as Web UI
  participant BFF as Order BFF
  participant O as Order svc
  participant C as Customer svc
  participant P as Payment svc
  UI->>BFF: GET /orders/42/details
  BFF->>O: GET /orders/42
  O-->>BFF: order (customerId, paymentId)
  par in parallel
    BFF->>C: GET /customers/7
    BFF->>P: GET /payments/91
  end
  C-->>BFF: customer
  P-->>BFF: timeout
  BFF-->>UI: order + customer, payment "unavailable"
```

```java
@Service
@RequiredArgsConstructor
public class OrderDetailsComposer {
    private final OrderClient orders;
    private final CustomerClient customers;
    private final PaymentClient payments;

    public OrderDetails get(long orderId) throws InterruptedException {
        Order order = orders.get(orderId);
        // Java 21 structured concurrency (preview in 21; API shape changed in later releases)
        try (var scope = new StructuredTaskScope<Object>()) {
            var customer = scope.fork(() -> customers.get(order.customerId()));
            var payment  = scope.fork(() -> payments.get(order.paymentId()));
            scope.joinUntil(Instant.now().plusMillis(300));          // overall budget
            return new OrderDetails(order,
                    resultOrNull(customer),                           // partial results allowed
                    resultOrNull(payment));
        } catch (TimeoutException e) {
            return new OrderDetails(order, null, null);
        }
    }

    private static <T> T resultOrNull(StructuredTaskScope.Subtask<T> t) {
        return t.state() == StructuredTaskScope.Subtask.State.SUCCESS ? t.get() : null;
    }
}
```

If structured concurrency isn't available, `CompletableFuture.allOf` on a virtual-thread executor with `orTimeout` does the same.

**Good for:** detail pages, small result sets, data that must be current.
**Breaks down when:** the query filters on another service's data ("orders where customer tier is GOLD"), because you'd fetch everything and filter in memory, or you hit N+1 calls for lists. Use batch endpoints (`GET /customers?ids=1,2,3`) to soften lists, but not filters.

## Option 2: CQRS read model

```mermaid
flowchart LR
  O["Order svc"] -->|"OrderPlaced"| K[["Kafka"]]
  C["Customer svc"] -->|"CustomerUpdated"| K
  P["Payment svc"] -->|"PaymentCaptured"| K
  K --> Q["order-view projector"]
  Q --> V[("order_view, denormalised")]
  Q --> ES[("Elasticsearch index")]
  API["Search / reporting API"] --> V
  API --> ES
```

The projector owns a table shaped for the queries:

```sql
CREATE TABLE order_view (
    order_id        BIGINT PRIMARY KEY,
    placed_at       TIMESTAMPTZ NOT NULL,
    status          TEXT NOT NULL,
    total_cents     BIGINT NOT NULL,
    customer_id     BIGINT NOT NULL,
    customer_name   TEXT,
    customer_region TEXT,
    payment_status  TEXT,
    order_version   BIGINT NOT NULL DEFAULT 0,
    customer_version BIGINT NOT NULL DEFAULT 0
);
CREATE INDEX ON order_view (customer_region, payment_status, placed_at DESC);
```

```java
@Component
@RequiredArgsConstructor
class OrderViewProjector {
    private final JdbcClient jdbc;

    @KafkaListener(topics = "customer.events", groupId = "order-view")
    void on(CustomerUpdated e) {
        // fan-out update: one customer change touches all their orders, ignore stale versions
        jdbc.sql("""
                UPDATE order_view
                   SET customer_name = :name, customer_region = :region, customer_version = :v
                 WHERE customer_id = :id AND customer_version < :v
                """)
            .param("name", e.name()).param("region", e.region())
            .param("v", e.version()).param("id", e.customerId())
            .update();
    }
    // OrderPlaced -> INSERT ... ON CONFLICT (order_id) DO UPDATE ... WHERE order_version < :v
}
```

Design points:

- **Idempotent, version-guarded upserts**, because events arrive at least once and possibly out of order across topics.
- **Rebuildable**: keep enough event history (compacted topics or replay from the source via CDC snapshot) to rebuild the view from scratch when its shape changes.
- **Lag as a metric**: consumer lag and "now minus last event time" per source; show "updated a few seconds ago" in the UI where it matters.
- **Read-your-writes**: after a user action, the UI can read the command side for that one record or wait for the projection to reach a version.

## Option 3: local projections

When Order needs the customer's shipping address on every order, it keeps its own small copy updated from `CustomerAddressChanged` events. This is the same pattern as a read model, but inside the consuming service and limited to the fields it needs.

## Option 4: warehouse for reporting

CDC (Debezium) or event streams land in BigQuery, Snowflake, ClickHouse or a lakehouse; dbt models build the cross-domain joins. Latency from minutes to hours is fine for BI, and heavy queries never touch OLTP systems. Data contracts (schemas and ownership for the published tables) prevent the warehouse from becoming a new shared-database coupling.

## Choosing

| Need | Freshness | Pattern |
|---|---|---|
| Detail page, few entities | Real-time | API composition |
| List with cross-domain filters, sort, pagination | Seconds OK | CQRS read model |
| Full-text search across domains | Seconds OK | Read model in Elasticsearch/OpenSearch |
| Service needs other domain's data constantly | Seconds OK | Local projection |
| Monthly revenue by region and channel | Minutes to hours | Warehouse |
| Strong consistency across domains | Immediate | Rethink boundaries; maybe same service |

## Production story

After splitting a monolith, a marketplace's back-office "orders" screen (filter by seller country, payment status, date; sort by amount) was rebuilt with API composition: fetch 500 orders, then call seller and payment services per page. It took 6 to 9 seconds and timed out whenever the payment service deployed. The team built an `order_view` in Postgres fed by Kafka events from three services, with a composite index matching the main filters. The screen dropped to around 100 ms, payment deploys no longer affected it, and projection lag (p99 under 2 seconds) was shown in the UI header. Finance reports moved to the warehouse, so the read model stayed small.

## Common follow-ups

- **"How do you handle the initial load of a read model?"** Snapshot via CDC (Debezium initial snapshot) or a backfill endpoint, then switch to streaming from the snapshot's offset.
- **"What if events arrive out of order?"** Version per aggregate and ignore older versions; key Kafka messages by aggregate id so order holds per entity.
- **"Who owns the read model?"** The team owning the use case (often the BFF or a query service), not the source services.
- **"Isn't GraphQL federation the answer?"** Federation is API composition with nicer tooling; it shares the same limits on cross-domain filtering.

## Pitfalls

- Reintroducing a shared database "just for reports" and slowly letting writes in too.
- Composition without timeouts or partial-result handling, so one service down breaks the page.
- N+1 calls in list composition.
- Projections without idempotency or versioning, drifting silently.
- No way to rebuild a read model after a bug.
- Hiding eventual consistency from the business instead of agreeing on it.
