---
title: How does @Transactional work, and what are its most common pitfalls?
topic: spring
kind: concept
difficulty: hard
tags: [transactions, aop, proxy, propagation, rollback, outbox]
order: 10
spokenAnswer: >-
  Transactional is implemented with an AOP proxy. Other beans don't hold my service, they hold a proxy, and when a call
  goes through it the TransactionInterceptor asks the transaction manager for a transaction, gets a connection from the
  pool, turns off auto commit and binds that connection to the current thread. Repositories and JdbcTemplate find it
  through that thread local, and when the method returns the interceptor commits, or rolls back if it threw. Almost every
  pitfall follows from that design. Self-invocation, calling a transactional method from another method of the same
  class, never goes through the proxy, so the annotation is ignored. Private and final methods cannot be proxied. By
  default it rolls back only on unchecked exceptions and errors, so a checked exception commits unless I set
  rollbackFor. If an inner REQUIRED method throws and I catch it, the transaction is already marked rollback only and I
  get UnexpectedRollbackException at commit. REQUIRES_NEW suspends the outer transaction and takes a second connection,
  which can deadlock the pool under load. Work on another thread, like Async, is not in my transaction. And the biggest
  production issue is long transactions that call remote APIs while holding connections and row locks, so I keep HTTP
  calls outside and use the outbox pattern to publish events reliably.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`@Transactional` is **declarative transaction demarcation via a proxy**. A `TransactionInterceptor` around your method gets a transaction from a `PlatformTransactionManager`, binds the JDBC connection (and the JPA `EntityManager`) to the **current thread**, runs your code, then commits or rolls back. Consequently it only applies to calls that **go through the proxy**, on **the same thread**, and it rolls back only for **unchecked** exceptions by default. Most bugs come from forgetting one of those three facts, or from making transactions too long.

## What happens under the hood

```mermaid
sequenceDiagram
    participant C as Controller
    participant P as OrderService proxy (CGLIB)
    participant TI as TransactionInterceptor
    participant TM as JpaTransactionManager
    participant T as OrderService target
    participant DB as Database
    C->>P: placeOrder(cmd)
    P->>TI: invoke
    TI->>TM: getTransaction(REQUIRED, readOnly=false)
    TM->>DB: borrow connection, setAutoCommit(false)
    TM-->>TI: TransactionStatus (resources bound to ThreadLocal)
    TI->>T: placeOrder(cmd)
    T->>DB: SQL via repositories (same connection)
    T-->>TI: return or throw
    alt success
        TI->>TM: commit (Hibernate flush, then COMMIT)
    else RuntimeException or Error
        TI->>TM: rollback
    end
    TM->>DB: return connection to pool
```

Details worth knowing:

- **`TransactionSynchronizationManager`** holds thread-bound resources (connection holder, `EntityManager`), the read-only flag, the isolation level and registered synchronizations (used by `@TransactionalEventListener`).
- **Flush happens at commit.** With JPA, inserts and updates are usually sent at flush time, so a unique-constraint violation often surfaces **when the proxy commits**, outside your method's `try/catch`.
- **Proxy type.** Spring Boot uses CGLIB class proxies by default. Since Spring Framework 6.0, `protected` and package-private methods are supported on class-based proxies; `private`, `final` and `static` methods are never intercepted.
- **Isolation default** is the database default: PostgreSQL READ COMMITTED, MySQL InnoDB REPEATABLE READ. Setting `isolation` on a method that joins an existing transaction has no effect.

## Propagation in one table

| Propagation | Existing tx | No tx | Notes |
|---|---|---|---|
| `REQUIRED` (default) | join | create | inner failure marks the whole tx rollback-only |
| `REQUIRES_NEW` | suspend, create new | create | needs a **second connection**; independent commit |
| `NESTED` | savepoint | create | JDBC savepoints; works with `DataSourceTransactionManager`, not JPA's in general |
| `SUPPORTS` | join | run without | |
| `MANDATORY` | join | throw | good guard for "must be called inside a tx" |
| `NOT_SUPPORTED` | suspend | run without | |
| `NEVER` | throw | run without | |

## The pitfalls

### 1. Self-invocation bypasses the proxy

```java
@Service
public class InvoiceService {

    public void importAll(List<Invoice> invoices) {
        invoices.forEach(this::importOne);        // "this" is the target, not the proxy
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void importOne(Invoice i) { ... }      // annotation silently ignored here
}
```

Fixes: move `importOne` to another bean (cleanest), use `TransactionTemplate` programmatically, or inject the bean's own proxy (`@Lazy` self-reference or `ObjectProvider`). AspectJ load-time weaving also works, but few teams want it.

```java
@Service
public class InvoiceImporter {
    private final TransactionTemplate requiresNew;
    private final InvoiceRepository repo;

    InvoiceImporter(PlatformTransactionManager tm, InvoiceRepository repo) {
        this.requiresNew = new TransactionTemplate(tm);
        this.requiresNew.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        this.repo = repo;
    }

    public ImportReport importAll(List<Invoice> invoices) {
        var report = new ImportReport();
        for (Invoice i : invoices) {
            try {
                requiresNew.executeWithoutResult(status -> repo.save(i));  // one tx per invoice
                report.ok(i);
            } catch (DataAccessException e) {
                report.failed(i, e);                                       // others still commit
            }
        }
        return report;
    }
}
```

### 2. Checked exceptions commit

Default rule (inherited from EJB): roll back on `RuntimeException` and `Error`, **commit** on checked exceptions. Use `rollbackFor = Exception.class`, or make domain exceptions unchecked. Spring Framework 6.2 added a global switch, `@EnableTransactionManagement(rollbackOn = RollbackOn.ALL_EXCEPTIONS)`.

### 3. Catching an inner failure: `UnexpectedRollbackException`

```java
@Transactional
public void checkout(Cart cart) {
    orderService.create(cart);                 // REQUIRED, joins
    try {
        loyaltyService.addPoints(cart);        // REQUIRED, joins, throws RuntimeException
    } catch (RuntimeException e) {
        log.warn("points failed, continuing");  // ...but tx is already rollback-only
    }
}   // commit attempt -> UnexpectedRollbackException, the order is NOT saved
```

The inner proxy marked the shared transaction rollback-only when the exception crossed it. If the inner step is truly optional, run it in `REQUIRES_NEW` (separate bean), or better, after commit via an event.

### 4. `REQUIRES_NEW` and pool exhaustion

Each `REQUIRES_NEW` holds the outer connection *and* takes another. With a Hikari pool of 10 and 10 concurrent requests that each enter `REQUIRES_NEW`, all 10 connections are held by outer transactions waiting for an 11th: a **pool deadlock** ending in `Connection is not available, request timed out after 30000ms`. Size pools for nesting depth, or avoid nesting.

### 5. Remote calls and long transactions

```java
@Transactional
public void pay(PaymentCmd cmd) {
    var p = repo.save(Payment.pending(cmd));
    gateway.charge(cmd);          // 2 s HTTP call holding a connection and row locks
    p.markPaid();
}
```

Problems: connections held for seconds (pool starvation), row locks block others, and if the commit fails after the charge succeeded, money moved but you have no record. Keep the transaction around database work only; call the gateway outside it with an idempotency key; publish events via the **transactional outbox** (write the event row in the same transaction, relay it with a poller or Debezium CDC).

```java
@Transactional
public void placeOrder(PlaceOrder cmd) {
    Order order = orderRepo.save(Order.from(cmd));
    outboxRepo.save(OutboxEvent.of("OrderPlaced", order.getId(), toJson(order)));  // same tx
}
```

### 6. Other threads, other transactions

`@Async`, `CompletableFuture.supplyAsync`, parallel streams, Reactor schedulers and virtual threads started manually do not inherit the thread-bound transaction. Each needs its own boundary. Also, `@TransactionalEventListener(phase = AFTER_COMMIT)` runs after commit with the resources still bound but the transaction finished, so writes there need `REQUIRES_NEW`.

### 7. `readOnly = true` is a hint, not a guard

It sets Hibernate's flush mode to manual (skipping dirty checking at commit, which saves CPU and memory on large reads), calls `Connection.setReadOnly(true)` (PostgreSQL then runs the transaction as `READ ONLY`), and can drive replica routing via `AbstractRoutingDataSource` plus `LazyConnectionDataSourceProxy`. It doesn't stop a direct `UPDATE` on every database.

### 8. Tests that lie

`@Transactional` on a test rolls back at the end, so Hibernate may **never flush**: constraint violations and lazy-loading bugs never appear. Call `entityManager.flush()` explicitly or test the real boundary without a test transaction.

## Quick reference

| Symptom | Likely cause |
|---|---|
| Data not saved, no error | self-invocation, `private`/`final` method, checked exception |
| `UnexpectedRollbackException` | caught exception from a joined inner method |
| `LazyInitializationException` | accessing entity after tx ended, on another thread |
| Hikari timeouts under load | long tx, remote calls, `REQUIRES_NEW` nesting |
| Constraint error escapes `try/catch` | flush happens at commit |
| `isolation` setting ignored | method joins an existing tx |

## Production story

A checkout service called the payment provider inside `@Transactional`. During a provider slowdown (p99 from 300 ms to 8 s) every request held a DB connection for 8 seconds; the 20-connection pool drained in under a second and unrelated endpoints like product search started failing. We split the flow: transaction 1 saves the order as `PENDING` with an outbox row; the payment call happens outside any transaction with an idempotency key and a 2-second timeout; transaction 2 marks it `PAID`. A reconciler retries stuck `PENDING` orders. Connection hold time fell from seconds to single-digit milliseconds and a provider incident no longer took down unrelated features.

## Common follow-ups

- **"Where do you put `@Transactional`?"** On the service (use case) layer, on the public method that defines the unit of work. Not on controllers, rarely on repositories (Spring Data already makes its methods transactional).
- **"Class or interface level?"** Class or method of the implementation; interface annotations only work with interface-based proxies.
- **"Does it work with WebFlux?"** Yes, with a `ReactiveTransactionManager` (R2DBC); the context travels in the Reactor `Context`, not a `ThreadLocal`.
- **"How do I see what happens?"** `logging.level.org.springframework.transaction.interceptor=TRACE` and `org.springframework.orm.jpa.JpaTransactionManager=DEBUG`.
- **"Distributed transactions?"** Avoid XA/2PC across services; use sagas plus outbox and idempotent consumers.

## Pitfalls

- Expecting self-invoked or `private` methods to be transactional.
- Swallowing exceptions inside a joined transaction.
- Remote calls, file I/O or message publishing inside a transaction.
- `REQUIRES_NEW` in loops or deep nesting without pool sizing.
- Relying on `readOnly` as an authorization guard.
- Test-level `@Transactional` hiding flush-time failures.
