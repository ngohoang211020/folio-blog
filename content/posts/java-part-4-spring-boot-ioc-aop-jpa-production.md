---
title: "Java & Spring Boot Mastery (Part 4): IoC, AOP Proxies, JPA N+1 & Production Setup"
excerpt: "Why Spring AOP proxies break on self-invocation, how to remove Hibernate N+1 queries, and how to set up Flyway migrations and Micrometer monitoring."
category: "java"
tags:
  - spring-boot
  - spring-data-jpa
  - hibernate
  - flyway
  - java
status: "published"
series: "Java & Spring Boot Mastery"
part: 4
createdAt: "2026-12-03T08:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Spring wraps your beans in **AOP proxies**. Because of this, `@Transactional` and `@Cacheable` silently do nothing when you call `this.method()` on the same bean (self-invocation). Keep `open-in-view: false`. Fetch associations explicitly to stop N+1 queries. And manage your schema with Flyway.

## Spring IoC & Proxy Traps

Spring builds your beans through the `ApplicationContext` and injects their dependencies. Prefer **constructor injection**, because it keeps fields immutable and makes unit tests easy. Finally, Spring wraps annotated beans in **CGLIB / JDK Dynamic Proxies**.

```mermaid
flowchart LR
    Caller["Controller"] -->|Calls Proxy| Proxy["Spring AOP Proxy (@Transactional)"]
    Proxy -->|Opens TX + Calls Target| Target["OrderService.placeOrder()"]
    Target -.->|"this.helper() bypasses proxy! (@Transactional ignored)"| Helper["Self-Invocation Trap"]
```

- **Self-Invocation Bug**: Say you call `this.saveChild()` inside the same bean. That call skips the AOP proxy. So `@Transactional(propagation = REQUIRES_NEW)` or `@Async` does **not** run. The fix is simple: move the inner method into a separate Spring bean.

## Killing Hibernate / JPA N+1 Queries

You load 50 orders with `1` query. Then you loop over `order.getItems()`, which loads lazily. That fires `50` more SQL queries! To fix it:
1. Set `spring.jpa.open-in-view=false`. Now lazy loading outside a transaction fails fast in your tests. Without it, the app quietly holds DB connections open during JSON serialization.
2. Fetch the associations you need explicitly, with `@EntityGraph` or `JOIN FETCH`:

```java
public interface OrderRepository extends JpaRepository<OrderEntity, UUID> {

    @EntityGraph(attributePaths = {"items"})
    @Query("SELECT o FROM OrderEntity o WHERE o.customerId = :customerId")
    List<OrderEntity> findWithItemsByCustomerId(@Param("customerId") UUID customerId);
}
```

## Production Spring Boot Checklist

- **Migrations**: Turn off `hibernate.ddl-auto=update` in production. Set it to `validate` instead. Then manage every table and index change with **Flyway** (`V1__init.sql`, `V2__add_outbox.sql`).
- **Actuator & Micrometer**: Expose `/actuator/health/readiness`, `/actuator/health/liveness`, and `/actuator/prometheus`. Put them on a separate management port, or on a restricted internal network.

## Recommended Sources

- [Spring Boot Official Reference Documentation](https://docs.spring.io/spring-boot/reference/index.html)
- [Baeldung — Spring Transaction & Hibernate N+1 Guide](https://www.baeldung.com/spring-hibernate-n1-problem)
