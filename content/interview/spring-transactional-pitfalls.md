---
title: How does @Transactional work, and what are its most common pitfalls?
topic: spring
kind: concept
difficulty: hard
tags: [transactions, aop, proxy]
order: 10
spokenAnswer: >-
  At Transactional is implemented with an AOP proxy: when a call goes through the proxy, Spring opens a transaction
  through the transaction manager, binds the connection to the thread, and commits or rolls back when the method returns.
  The pitfalls follow from that. Self-invocation, calling a transactional method from another method in the same class,
  bypasses the proxy, so no transaction. It only works on public methods by default. It rolls back only on unchecked
  exceptions unless I set rollbackFor. Propagation REQUIRED joins the existing transaction, while REQUIRES_NEW suspends it
  and uses a second connection, which can exhaust the pool. And long transactions that call remote APIs hold DB
  connections and locks, so I keep HTTP calls outside the transaction and use the outbox pattern for events.
createdAt: 2026-12-13T00:00:00.000Z
---

## Mechanism
Proxy (JDK dynamic or CGLIB) → `TransactionInterceptor` → `PlatformTransactionManager.getTransaction()` → connection bound to `ThreadLocal` → method → commit/rollback.

## Pitfalls

| Pitfall | Why | Fix |
|---|---|---|
| `this.save()` inside same bean | bypasses proxy | move to another bean / self-inject |
| `private`/`final` methods | can't be proxied | public method on Spring bean |
| Checked exception → commit | default rollback = `RuntimeException` + `Error` | `@Transactional(rollbackFor = Exception.class)` |
| Catch & swallow inside | tx marked rollback-only → `UnexpectedRollbackException` | rethrow or handle at boundary |
| `REQUIRES_NEW` in a loop | second connection per call → pool exhaustion | batch or redesign |
| Remote calls inside tx | holds connection & row locks | call outside; outbox for events |
| `@Async` / new thread | tx is thread-bound | open tx inside the async method |
| `readOnly = true` misunderstood | hint only (flush mode, replica routing) | |

```java
@Transactional
public void placeOrder(Cmd cmd) {
    orderRepo.save(order);
    outboxRepo.save(OrderPlaced.from(order)); // same tx → reliable publish later
}
```

**Isolation:** default = DB default (Postgres READ COMMITTED, MySQL REPEATABLE READ).
