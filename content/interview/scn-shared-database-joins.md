---
title: "Shared Database vs Joins: after splitting the monolith, developers can't JOIN across domains for reports and complex API responses. How do you aggregate cross-service data?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, cqrs, api-composition, shared-database, read-model, cdc, bff, data-warehouse]
order: 100
spokenAnswer: >-
  The tempting answer is to let services read each other's tables again. But that brings back the coupling we split the
  monolith to escape. Every schema change could break another team. So I pick a pattern for each use case. For detail
  views that need a few records, like an order page with the customer name and payment status, I use API composition. A
  BFF or an aggregator calls the owning services in parallel and joins the data in memory. It's simple and always fresh.
  But latency is set by the slowest call. So I need timeouts and a plan for partial failure, for example showing the
  order without the payment badge. Now take anything that filters, sorts, or pages across domains, like searching orders
  by customer region and payment status. Composition breaks down there. So I build a CQRS read model. Each service
  publishes domain events, or I capture changes with CDC. A query service projects them into a denormalized table, or an
  Elasticsearch index, designed for exactly those queries. It's eventually consistent. So I agree on the acceptable lag
  with the business, and I expose it as a metric. For analytics and reporting, the cleanest option is CDC into a
  warehouse like BigQuery, Snowflake, or ClickHouse. That way heavy queries never touch the operational databases.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Losing `JOIN` is the price of database-per-service. You pay it on purpose. In return, each service can change its schema, scale its store, and deploy alone. So how do you answer cross-domain reads? You move **data** to where the query runs. You don't move **queries** into other teams' databases. Use **API composition** for small, fresh lookups by key. Use **CQRS read models** (fed by events or CDC) for cross-domain queries that filter, sort, and page. Use **local projections** when one service keeps needing a slice of another's data. And use a **data warehouse** for reporting. Each one trades freshness, complexity, and cost in a different way. A mature system uses all of them.

## Why not just share the database?

| Problem | Effect |
|---|---|
| Schema coupling | Renaming a column in Customer breaks Order's queries; deploys must be coordinated |
| Hidden contracts | Nobody knows who reads which table; changes become risky |
| Performance coupling | A reporting query on Order's tables slows down checkout |
| Ownership confusion | Two services writing the same table create conflicting rules |
| Scaling limits | You can't move Customer to a different engine or shard it on its own |

A softer compromise is a read-only replica, or a set of published **views** owned by the providing team (the view is the contract). But it still couples deployments and engines. Treat it as a step on the way, not the end state.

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

If structured concurrency isn't available, use `CompletableFuture.allOf` on a virtual-thread executor with `orTimeout`. It does the same job.

**Good for:** detail pages, small result sets, and data that must be current.
**Breaks down when:** the query filters on another service's data, like "orders where customer tier is GOLD". You'd have to fetch everything and filter in memory. It also breaks when lists cause N+1 calls. Batch endpoints (`GET /customers?ids=1,2,3`) help with lists, but not with filters.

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

- **Idempotent upserts with a version guard.** Events arrive at least once, and maybe out of order across topics.
- **Rebuildable.** Keep enough event history (compacted topics, or a replay from the source with a CDC snapshot) to rebuild the view from scratch when its shape changes.
- **Lag as a metric.** Track consumer lag and "now minus last event time" for each source. Where it matters, show "updated a few seconds ago" in the UI.
- **Read-your-writes.** After a user action, the UI can read the command side for that one record. Or it can wait until the projection reaches a given version.

## Option 3: local projections

Say Order needs the customer's shipping address on every order. Then it keeps its own small copy, updated from `CustomerAddressChanged` events. This is the same pattern as a read model. But it lives inside the consuming service and holds only the fields it needs.

## Option 4: warehouse for reporting

CDC (Debezium) or event streams land in BigQuery, Snowflake, ClickHouse, or a lakehouse. dbt models build the cross-domain joins. Latency of minutes to hours is fine for BI. And heavy queries never touch the OLTP systems. Data contracts (schemas and ownership for the published tables) stop the warehouse from turning into a new shared-database coupling.

## Choosing

| Need | Freshness | Pattern |
|---|---|---|
| Detail page, a few entities | Real time | API composition |
| List with cross-domain filters, sorting, paging | Seconds are OK | CQRS read model |
| Full-text search across domains | Seconds are OK | Read model in Elasticsearch/OpenSearch |
| A service needs another domain's data all the time | Seconds are OK | Local projection |
| Monthly revenue by region and channel | Minutes to hours | Warehouse |
| Strong consistency across domains | Immediate | Rethink the boundaries; maybe it belongs in the same service |

## Production story

A marketplace split its monolith. Its back-office "orders" screen lets staff filter by seller country, payment status, and date, and sort by amount. The team rebuilt it with API composition. It fetched 500 orders, then called the seller and payment services for each page. It took 6 to 9 seconds. And it timed out every time the payment service deployed. So the team built an `order_view` in Postgres, fed by Kafka events from three services, with a composite index that matched the main filters. The screen dropped to about 100 ms. Payment deploys no longer affected it. Projection lag (p99 under 2 seconds) was shown in the UI header. Finance reports moved to the warehouse, so the read model stayed small.

## Common follow-ups

- **"How do you handle the first load of a read model?"** Take a snapshot with CDC (Debezium initial snapshot) or a backfill endpoint. Then switch to streaming from the snapshot's offset.
- **"What if events arrive out of order?"** Keep a version per aggregate and ignore older versions. Key Kafka messages by aggregate id, so order holds per entity.
- **"Who owns the read model?"** The team that owns the use case (often the BFF or a query service). Not the source services.
- **"Isn't GraphQL federation the answer?"** Federation is API composition with nicer tooling. It has the same limits on cross-domain filtering.

## Pitfalls

- Bringing back a shared database "just for reports", and then slowly letting writes in too.
- Composition without timeouts or partial-result handling. One service goes down and the page breaks.
- N+1 calls when composing lists.
- Projections without idempotency or versioning. They drift quietly.
- No way to rebuild a read model after a bug.
- Hiding eventual consistency from the business instead of agreeing on it together.
