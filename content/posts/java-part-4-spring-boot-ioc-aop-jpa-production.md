---
title: "Java & Spring Boot Mastery (Part 4): IoC, AOP Proxies, JPA N+1 & Production Setup"
excerpt: "How Spring IoC & AOP dynamic proxies break on self-invocation, eliminating Hibernate N+1 queries, Flyway migrations, and Micrometer observability."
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
> **TL;DR:** Spring wraps beans in **AOP proxies** so `@Transactional` and `@Cacheable` silently fail on `this.method()` self-invocation. Keep `open-in-view: false`, fetch associations explicitly to kill N+1 queries, and manage schemas via Flyway.

## Spring IoC & Proxy Traps

Spring constructs beans through the `ApplicationContext`, injects dependencies (prefer **constructor injection** for immutability and easy unit testing), and wraps annotated beans in **CGLIB / JDK Dynamic Proxies**.

```mermaid
flowchart LR
    Caller["Controller"] -->|Calls Proxy| Proxy["Spring AOP Proxy (@Transactional)"]
    Proxy -->|Opens TX + Calls Target| Target["OrderService.placeOrder()"]
    Target -.->|"this.helper() bypasses proxy! (@Transactional ignored)"| Helper["Self-Invocation Trap"]
```

- **Self-Invocation Bug**: Calling `this.saveChild()` inside the same bean bypasses the AOP proxy—`@Transactional(propagation = REQUIRES_NEW)` or `@Async` does **not** run! Extract the inner method into a separate Spring bean.

## Killing Hibernate / JPA N+1 Queries

Loading 50 orders (`1` query) and iterating `order.getItems()` lazily fires `50` additional SQL queries!
1. Set `spring.jpa.open-in-view=false` so lazy loading outside transactions fails fast in tests rather than leaking DB connections during JSON serialization.
2. Fetch required associations explicitly with `@EntityGraph` or `JOIN FETCH`:

```java
public interface OrderRepository extends JpaRepository<OrderEntity, UUID> {

    @EntityGraph(attributePaths = {"items"})
    @Query("SELECT o FROM OrderEntity o WHERE o.customerId = :customerId")
    List<OrderEntity> findWithItemsByCustomerId(@Param("customerId") UUID customerId);
}
```

## Production Spring Boot Checklist

- **Migrations**: Disable `hibernate.ddl-auto=update` in production; set `validate` and manage every table/index change with **Flyway** (`V1__init.sql`, `V2__add_outbox.sql`).
- **Actuator & Micrometer**: Expose `/actuator/health/readiness`, `/actuator/health/liveness`, and `/actuator/prometheus` on a separate management port or restricted internal network.

## Recommended Sources

- [Spring Boot Official Reference Documentation](https://docs.spring.io/spring-boot/reference/index.html)
- [Baeldung — Spring Transaction & Hibernate N+1 Guide](https://www.baeldung.com/spring-hibernate-n1-problem)
