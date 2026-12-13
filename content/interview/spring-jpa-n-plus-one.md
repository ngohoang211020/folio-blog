---
title: What is the N+1 query problem in JPA/Hibernate and how do you fix it?
topic: spring
kind: concept
difficulty: medium
tags: [jpa, hibernate, performance]
order: 40
spokenAnswer: >-
  N plus one happens when I load a list of N entities with one query, then touching a lazy association on each one
  triggers another query per entity. Like loading a hundred orders and then a hundred queries for their customers. I
  detect it with SQL logging or Hibernate statistics in tests, or with an APM tool counting queries per request. Fixes:
  a fetch join in JPQL, an EntityGraph on the repository method, or batch fetching with default batch fetch size so
  Hibernate loads associations in IN clauses. For read-heavy endpoints I often skip entities and use DTO projections that
  select exactly the columns I need. I keep associations lazy by default, because eager to-one mappings cause hidden
  N plus ones too, and I'm careful with fetch joins on collections plus pagination, since Hibernate paginates in memory.
createdAt: 2026-12-13T00:00:00.000Z
---

```java
// ❌ 1 + N
List<Order> orders = orderRepo.findAll();
orders.forEach(o -> o.getCustomer().getName());  // lazy load per order

// ✅ fetch join
@Query("select o from Order o join fetch o.customer where o.status = :s")
List<Order> findWithCustomer(@Param("s") Status s);

// ✅ entity graph
@EntityGraph(attributePaths = {"customer", "lines"})
List<Order> findByStatus(Status s);

// ✅ DTO projection (best for read APIs)
@Query("select new com.acme.OrderView(o.id, c.name, o.total) from Order o join o.customer c")
List<OrderView> findViews();
```

```yaml
spring.jpa.properties.hibernate.default_batch_fetch_size: 50   # IN (...) batches
```

## Gotchas
- `join fetch` on a **collection** + `Pageable` → `HHH90003004: firstResult/maxResults specified with collection fetch; applying in memory`. Paginate IDs first, then fetch.
- Two bag (`List`) collections fetched together → `MultipleBagFetchException` → use `Set` or separate queries.
- `FetchType.EAGER` on `@ManyToOne` (default!) → set `LAZY` explicitly.
- Detect in tests: assert query count (e.g. datasource-proxy, Hypersistence utils).
