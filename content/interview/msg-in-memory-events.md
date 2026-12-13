---
title: In-memory events (Spring ApplicationEvent) vs a message broker — when is each appropriate?
topic: messaging
kind: concept
difficulty: medium
tags: [spring-events, transactional-event-listener, modular-monolith]
order: 30
spokenAnswer: >-
  Spring application events are in-process: publishing calls the listeners in the same JVM, synchronously by default, or
  asynchronously with Async. They're great for decoupling modules inside one service or a modular monolith, like sending a
  welcome email after registration without the user module knowing about the email module. The key detail is
  TransactionalEventListener with phase after commit, so listeners only run if the transaction actually committed. But
  in-memory events are lost if the process crashes after commit and before the listener runs, and other services can't
  see them. When I need durability, cross-service delivery or replay, I persist the event, either with Spring Modulith's
  event publication registry or an outbox table, and then forward it to Kafka or RabbitMQ.
createdAt: 2026-12-13T00:00:00.000Z
---

| | In-memory (Spring events) | Broker (Kafka/RabbitMQ) |
|---|---|---|
| Scope | same JVM | across services |
| Durability | lost on crash | persisted |
| Latency | µs | ms |
| Ops cost | none | cluster to run |
| Replay | no | Kafka: yes |
| Good for | module decoupling, side effects inside a service | integration between services |

```java
@Transactional
public void register(SignUp cmd) {
    var user = users.save(User.from(cmd));
    events.publishEvent(new UserRegistered(user.id(), user.email()));
}

@Component
class WelcomeEmail {
    @Async
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)   // only if the tx committed
    void on(UserRegistered e) { mailer.sendWelcome(e.email()); }
}
```

**Make it durable:** Spring Modulith `@ApplicationModuleListener` + event publication registry (stores incomplete publications, resubmits on restart) or an outbox → externalize to Kafka.
