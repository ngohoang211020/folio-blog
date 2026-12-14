---
title: How does @Transactional work, and what are its most common pitfalls?
topic: spring
kind: concept
difficulty: hard
tags: [transactions, aop, proxy, propagation, rollback, outbox]
order: 10
spokenAnswer: >-
  Transactional works through an AOP proxy. Other beans don't hold my service. They hold a proxy. When a call goes
  through it, the TransactionInterceptor asks the transaction manager for a transaction. It gets a connection from the
  pool, turns off auto commit, and binds that connection to the current thread. Repositories and JdbcTemplate find it
  through that thread local. When the method returns, the interceptor commits. If the method threw, it rolls back.
  Almost every pitfall comes from that design. Self invocation means calling a transactional method from another
  method of the same class. That call never goes through the proxy, so the annotation is ignored. Private and final
  methods cannot be proxied. By default, it rolls back only on unchecked exceptions and errors. So a checked exception
  commits, unless I set rollbackFor. Say an inner REQUIRED method throws and I catch it. The transaction is already
  marked rollback only, and I get UnexpectedRollbackException at commit. REQUIRES_NEW suspends the outer transaction
  and takes a second connection. Under load, that can deadlock the pool. Work on another thread, like Async, is not in
  my transaction. And the biggest production issue is long transactions that call remote APIs while they hold
  connections and row locks. So I keep HTTP calls outside, and I use the outbox pattern to publish events reliably.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`@Transactional` is **declarative transaction demarcation through a proxy**. A `TransactionInterceptor` wraps your method. It gets a transaction from a `PlatformTransactionManager` and binds the JDBC connection (and the JPA `EntityManager`) to the **current thread**. Then it runs your code, and commits or rolls back. So it only applies to calls that **go through the proxy**, on **the same thread**. And by default it rolls back only for **unchecked** exceptions. Most bugs come from forgetting one of these three facts, or from making transactions too long.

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

- **`TransactionSynchronizationManager`** holds the thread-bound resources (connection holder, `EntityManager`). It also holds the read-only flag, the isolation level, and registered synchronizations (which `@TransactionalEventListener` uses).
- **Flush happens at commit.** With JPA, inserts and updates are usually sent at flush time. So a unique-constraint violation often shows up **when the proxy commits**, outside your method's `try/catch`.
- **Proxy type.** Spring Boot uses CGLIB class proxies by default. Since Spring Framework 6.0, class-based proxies support `protected` and package-private methods. `private`, `final` and `static` methods are never intercepted.
- **The isolation default** is the database default: PostgreSQL uses READ COMMITTED, MySQL InnoDB uses REPEATABLE READ. Setting `isolation` on a method that joins an existing transaction has no effect.

## Propagation in one table

| Propagation | Existing tx | No tx | Notes |
|---|---|---|---|
| `REQUIRED` (default) | join | create | an inner failure marks the whole tx rollback-only |
| `REQUIRES_NEW` | suspend, create new | create | needs a **second connection**; commits independently |
| `NESTED` | savepoint | create | JDBC savepoints; works with `DataSourceTransactionManager`, not with JPA's in general |
| `SUPPORTS` | join | run without | |
| `MANDATORY` | join | throw | a good guard for "must be called inside a tx" |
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

Fixes: move `importOne` to another bean (the cleanest). Or use `TransactionTemplate` in code. Or inject the bean's own proxy (a `@Lazy` self-reference or `ObjectProvider`). AspectJ load-time weaving also works, but few teams want it.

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

The default rule (inherited from EJB) is this: roll back on `RuntimeException` and `Error`, and **commit** on checked exceptions. Use `rollbackFor = Exception.class`, or make your domain exceptions unchecked. Spring Framework 6.2 added a global switch, `@EnableTransactionManagement(rollbackOn = RollbackOn.ALL_EXCEPTIONS)`.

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

When the exception crossed the inner proxy, that proxy marked the shared transaction rollback-only. If the inner step is truly optional, run it in `REQUIRES_NEW` (in a separate bean). Even better, run it after commit through an event.

### 4. `REQUIRES_NEW` and pool exhaustion

Each `REQUIRES_NEW` holds the outer connection *and* takes another one. Picture a Hikari pool of 10 and 10 concurrent requests, each entering `REQUIRES_NEW`. All 10 connections are held by outer transactions that wait for an 11th. That is a **pool deadlock**. It ends in `Connection is not available, request timed out after 30000ms`. Size your pools for the nesting depth, or avoid nesting.

### 5. Remote calls and long transactions

```java
@Transactional
public void pay(PaymentCmd cmd) {
    var p = repo.save(Payment.pending(cmd));
    gateway.charge(cmd);          // 2 s HTTP call holding a connection and row locks
    p.markPaid();
}
```

There are several problems. Connections are held for seconds (pool starvation). Row locks block other requests. And if the commit fails after the charge succeeded, money moved but you have no record of it. Keep the transaction around database work only. Call the gateway outside it, with an idempotency key. Publish events through the **transactional outbox**: write the event row in the same transaction, then relay it with a poller or Debezium CDC.

```java
@Transactional
public void placeOrder(PlaceOrder cmd) {
    Order order = orderRepo.save(Order.from(cmd));
    outboxRepo.save(OutboxEvent.of("OrderPlaced", order.getId(), toJson(order)));  // same tx
}
```

### 6. Other threads, other transactions

`@Async`, `CompletableFuture.supplyAsync`, parallel streams, Reactor schedulers, and virtual threads you start by hand do not inherit the thread-bound transaction. Each one needs its own boundary. Also, `@TransactionalEventListener(phase = AFTER_COMMIT)` runs after commit. The resources are still bound, but the transaction is finished. So writes there need `REQUIRES_NEW`.

### 7. `readOnly = true` is a hint, not a guard

It does three things. It sets Hibernate's flush mode to manual. That skips dirty checking at commit and saves CPU and memory on large reads. It calls `Connection.setReadOnly(true)`, so PostgreSQL runs the transaction as `READ ONLY`. And it can drive routing to a replica through `AbstractRoutingDataSource` plus `LazyConnectionDataSourceProxy`. But it doesn't stop a direct `UPDATE` on every database.

### 8. Tests that lie

`@Transactional` on a test rolls back at the end. So Hibernate may **never flush**, and constraint violations and lazy-loading bugs never appear. Call `entityManager.flush()` explicitly, or test the real boundary without a test transaction.

## Quick reference

| Symptom | Likely cause |
|---|---|
| Data not saved, no error | self-invocation, a `private`/`final` method, a checked exception |
| `UnexpectedRollbackException` | a caught exception from a joined inner method |
| `LazyInitializationException` | accessing an entity after the tx ended, or on another thread |
| Hikari timeouts under load | long tx, remote calls, `REQUIRES_NEW` nesting |
| Constraint error escapes `try/catch` | the flush happens at commit |
| `isolation` setting ignored | the method joins an existing tx |

## Production story

A checkout service called the payment provider inside `@Transactional`. Then the provider slowed down (p99 went from 300 ms to 8 s). Every request held a DB connection for 8 seconds. The 20-connection pool drained in under a second. Unrelated endpoints, like product search, started failing. We split the flow. Transaction 1 saves the order as `PENDING`, with an outbox row. The payment call happens outside any transaction, with an idempotency key and a 2-second timeout. Transaction 2 marks the order `PAID`. A reconciler retries `PENDING` orders that get stuck. Connection hold time fell from seconds to single-digit milliseconds. And a provider incident no longer took down unrelated features.

## Common follow-ups

- **"Where do you put `@Transactional`?"** On the service (use case) layer, on the public method that defines the unit of work. Not on controllers. Rarely on repositories, because Spring Data already makes its methods transactional.
- **"Class or interface level?"** On the class or method of the implementation. Annotations on interfaces only work with interface-based proxies.
- **"Does it work with WebFlux?"** Yes, with a `ReactiveTransactionManager` (R2DBC). The context travels in the Reactor `Context`, not in a `ThreadLocal`.
- **"How do I see what happens?"** Set `logging.level.org.springframework.transaction.interceptor=TRACE` and `org.springframework.orm.jpa.JpaTransactionManager=DEBUG`.
- **"Distributed transactions?"** Avoid XA/2PC across services. Use sagas plus an outbox and idempotent consumers.

## Pitfalls

- Expecting self-invoked or `private` methods to be transactional.
- Swallowing exceptions inside a joined transaction.
- Remote calls, file I/O or message publishing inside a transaction.
- `REQUIRES_NEW` in loops or deep nesting without sizing the pool.
- Relying on `readOnly` as an authorization guard.
- Test-level `@Transactional` that hides failures at flush time.
