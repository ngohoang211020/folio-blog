---
title: What is the N+1 query problem in JPA/Hibernate and how do you fix it?
topic: spring
kind: concept
difficulty: medium
tags: [jpa, hibernate, performance, fetching, entity-graph, open-in-view]
order: 40
spokenAnswer: >-
  N plus one happens when I load a list of N entities with one query. Then, touching a lazy association on each of
  them fires one more query per entity. A typical case: I load a hundred orders for a page. Then I get a hundred extra
  selects for their customers. This is often hidden in a mapper or a Jackson serializer, so the code looks innocent.
  Each query is fast. But a hundred round trips add up, and they also hold a connection longer. I detect it with SQL
  logging or Hibernate statistics in tests. In production, I use APM traces that show many identical selects per
  request. I also like a test that asserts the number of statements. The fix depends on the use case. For a known
  screen, I use a fetch join in JPQL or an EntityGraph on the repository method, so it becomes one query. As a safety
  net, I set the default batch fetch size. Then Hibernate loads lazy associations in IN clauses of, say, fifty ids.
  For read only APIs, I prefer DTO projections that select exactly the columns I need. I keep every to one association
  lazy, because eager is the default there and causes hidden N plus ones. And I am careful with a fetch join on a
  collection together with pagination. Hibernate then paginates in memory. So I page over ids first.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

N+1 is **1 query for the parent rows + N queries for an association**. The extra queries fire lazily as you iterate. It is the most common JPA performance bug. You can't see it in the code, and it is fast on a laptop with 10 rows. Fix it per use case. Use a **fetch join / `@EntityGraph`** when you need the entities. Use **DTO projections** for read APIs. And use **`default_batch_fetch_size`** as a global safety net that turns N queries into about N/50. Detect it automatically with query-count assertions. Don't just hope code review catches it.

## How it happens under the hood

Hibernate represents a lazy `@ManyToOne` as a **proxy**. That is a bytecode-generated subclass that holds only the id. A lazy collection becomes a `PersistentBag`/`PersistentSet` wrapper. The first time you call a non-id getter on the proxy, or iterate the collection, Hibernate checks that the session is open. Then it issues a `SELECT` for that one entity or collection.

```java
@Entity
class Order {
    @Id Long id;
    @ManyToOne(fetch = FetchType.LAZY)        // default is EAGER for to-one!
    Customer customer;
    @OneToMany(mappedBy = "order")            // default LAZY for collections
    List<OrderLine> lines = new ArrayList<>();
}

// Controller -> service -> mapper
List<Order> orders = orderRepo.findByStatus(Status.PAID);   // 1 query
return orders.stream()
        .map(o -> new OrderDto(o.getId(),
                               o.getCustomer().getName(),   // +1 per distinct customer
                               o.getLines().size()))        // +1 per order
        .toList();
```

```mermaid
sequenceDiagram
    participant S as Service
    participant H as Hibernate Session
    participant DB as Database
    S->>H: findByStatus(PAID)
    H->>DB: select * from orders where status='PAID'
    DB-->>H: 100 rows
    loop for each order
        S->>H: order.getCustomer().getName()
        H->>DB: select * from customer where id=?
        S->>H: order.getLines().size()
        H->>DB: select * from order_line where order_id=?
    end
    Note over S,DB: 1 + 100 + 100 = 201 round trips
```

At 0.5 ms per round trip inside a data center, that is already ~100 ms. Across availability zones, or with a busy database, it easily becomes seconds. And the request holds a pooled connection the whole time.

Note that **`FetchType.EAGER` does not fix it**. With `findAll()` or any JPQL query, Hibernate still runs the main query first. Then it loads eager associations with **separate** selects. EAGER just makes the N+1 happen every time.

### Where it hides

- **Open Session in View** (`spring.jpa.open-in-view`, default `true`; Boot logs a warning about it). The session stays open until the response is written. So when Jackson serializes an entity graph, it silently triggers lazy loads. Set it to `false`. Then you get a `LazyInitializationException` early, in tests, instead of N+1 in production.
- `toString()`, `equals()`/`hashCode()`, or Lombok `@Data` touching associations.
- MapStruct/ModelMapper mapping nested objects.
- `@ManyToOne` without `LAZY`, because the JPA default for to-one is EAGER.

## Detection

```yaml
# application-test.yml
spring:
  jpa:
    open-in-view: false
    properties:
      hibernate:
        generate_statistics: true
logging.level:
  org.hibernate.SQL: debug
  org.hibernate.stat: debug          # prints "N JDBC statements executed" per session
```

Make it a test, not a log you might read:

```java
@DataJpaTest
class OrderQueryCountTest {

    @Autowired OrderRepository repo;
    @Autowired EntityManagerFactory emf;

    @Test
    void listingPaidOrdersUsesOneQuery() {
        Statistics stats = emf.unwrap(SessionFactory.class).getStatistics();
        stats.clear();

        var dtos = repo.findPaidWithCustomer(Status.PAID).stream()
                .map(o -> o.getCustomer().getName())
                .toList();

        assertThat(dtos).hasSize(100);
        assertThat(stats.getPrepareStatementCount()).isEqualTo(1);
    }
}
```

Libraries such as datasource-proxy or Hypersistence Utils (`SQLStatementCountValidator`) give you the same assertion with nicer messages. In production, an APM (OpenTelemetry JDBC instrumentation, Datadog, New Relic) shows a trace with dozens of identical spans. And `pg_stat_statements` shows a tiny query with a huge `calls` count.

## Fixes and when to use each

### 1. Fetch join (JPQL)

```java
@Query("""
       select o from Order o
       join fetch o.customer
       where o.status = :status
       """)
List<Order> findPaidWithCustomer(@Param("status") Status status);
```

You get one SQL join, and the entities are fully initialized. Since Hibernate 6, duplicate root entities from collection joins are removed automatically. So you no longer need `distinct` for that.

### 2. `@EntityGraph` (declarative, reusable on derived queries)

```java
interface OrderRepository extends JpaRepository<Order, Long> {
    @EntityGraph(attributePaths = {"customer", "lines"})
    List<Order> findByStatus(Status status);
}
```

This has the same effect as a fetch join, without writing JPQL. It is good when different screens need different graphs for the same query.

### 3. Batch fetching (global safety net)

```yaml
spring.jpa.properties.hibernate.default_batch_fetch_size: 50
```

When you touch the first lazy proxy, Hibernate loads up to 50 pending proxies or collections of that type with `where id in (?, ?, ...)`. So 100 orders become 1 + 2 + 2 queries. You can tune it per association with `@BatchSize(size = 50)`. `@Fetch(FetchMode.SUBSELECT)` on a collection reloads all collections for the previous query in one subselect.

### 4. DTO projections (best for read APIs)

```java
public record OrderView(Long id, String customerName, BigDecimal total) {}

@Query("""
       select new com.acme.order.OrderView(o.id, c.name, o.total)
       from Order o join o.customer c
       where o.status = :status
       """)
List<OrderView> findViews(@Param("status") Status status);
```

No proxies, no dirty checking, no persistence-context memory, and only the columns you need. Spring Data interface projections work too. But closed DTO/record projections are the most predictable.

| Technique | Queries | Pagination-safe | Returns managed entities | Best for |
|---|---|---|---|---|
| Fetch join to-one | 1 | yes | yes | detail + list views with parent data |
| Fetch join collection | 1 | **no** (in-memory paging) | yes | loading a single aggregate |
| `@EntityGraph` | 1 | same rules as fetch join | yes | reusable variations |
| Batch fetch size | 1 + N/size | yes | yes | global default, unknown access paths |
| DTO projection | 1 | yes | no | read endpoints, reports |

## The collection + pagination trap

```java
@Query("select o from Order o join fetch o.lines")
Page<Order> findAllWithLines(Pageable p);   // looks fine...
```

SQL cannot `LIMIT` the parents when child rows multiply them. So Hibernate fetches **everything** and paginates in memory. It logs `HHH90003004: firstResult/maxResults specified with collection fetch; applying in memory`. On a big table, that is an OOM waiting to happen. Set `hibernate.query.fail_on_pagination_over_collection_fetch=true` to turn it into an exception. Then use the two-step pattern:

```java
@Query("select o.id from Order o where o.status = :s")
Page<Long> findIds(@Param("s") Status s, Pageable p);

@EntityGraph(attributePaths = "lines")
List<Order> findByIdIn(Collection<Long> ids);
```

One more thing. Fetching two `List` (bag) collections in one query throws `MultipleBagFetchException`. Even with `Set`, it produces a Cartesian product (lines × payments rows). Fetch one collection per query, and rely on batch fetching for the other.

## Production story

An order-history endpoint was fine at launch. Then p99 crept above 3 seconds as customers built up orders. The trace showed one `select ... from orders` and ~400 `select ... from product where id=?` spans. The DTO mapper touched `line.getProduct().getName()`. And `@ManyToOne Product` was left at its EAGER default. So the per-row loads ran on every query that touched order lines, not just this one. Also, no batch fetch size was set. Here is what we did. We made all to-one associations `LAZY`. We replaced the entity listing with a record projection that joins order, line and product (one query, ~40 ms). We turned `open-in-view` off. And we added a query-count assertion to the endpoint's integration test. Database CPU dropped by about a third, because the hot query count fell by two orders of magnitude.

## Common follow-ups

- **"Is EAGER a fix?"** No. It removes `LazyInitializationException`, but it still issues extra selects, for every query, forever.
- **"Why not just keep OSIV on?"** It hides N+1. It holds a connection for the whole request, including view rendering. And it blurs the transaction boundary.
- **"`JOIN FETCH` vs `JOIN`?"** A plain `join` filters, but it does not initialize the association. `join fetch` fills it in.
- **"How does Spring Data `findAll(Specification)` interact?"** Use an `@EntityGraph` on the repository method, or a fetch inside the specification. Guard against count queries (`query.getResultType()`).
- **"Second-level cache?"** It can hide N+1 for reference data (countries, products). But N cache lookups are still N lookups, and it adds invalidation complexity. Fix the access pattern first.

## Pitfalls

- Leaving `@ManyToOne`/`@OneToOne` at their EAGER default.
- Serializing entities directly in controllers instead of using DTOs.
- Fetch-joining collections with `Pageable`.
- Fetching multiple bags or several collections in one query (Cartesian explosion).
- Assuming batch fetching fixes everything. It reduces N+1 to N/50+1, but a projection may still be ten times faster.
- Measuring with tiny dev datasets. Always test with realistic cardinalities.
