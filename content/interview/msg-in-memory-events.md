---
title: In-memory events (Spring ApplicationEvent) vs a message broker — when is each appropriate?
topic: messaging
kind: concept
difficulty: medium
tags: [spring-events, transactional-event-listener, modular-monolith, spring-modulith, outbox, kafka]
order: 30
spokenAnswer: >-
  Spring application events are in process. When I call publishEvent, the ApplicationEventMulticaster invokes the
  matching listeners in the same JVM, synchronously on the caller's thread by default, so they share the transaction and
  an exception in a listener propagates back to the publisher. I can make them asynchronous with Async, and the most
  important variant is TransactionalEventListener with phase after commit, which only runs once the database transaction
  actually committed, so I never send a welcome email for a user that was rolled back. They are great for decoupling
  modules inside one service or a modular monolith, with microsecond latency and zero infrastructure. The limits are just
  as clear. Events live only in memory, so if the pod crashes after commit and before the listener finishes, the event is
  gone. Other services cannot see them, and there is no replay. When I need durability, cross service delivery or replay,
  I persist the event in the same transaction, either with Spring Modulith's event publication registry or an outbox
  table, and then externalize it to Kafka or RabbitMQ. So my rule is in memory for internal side effects that can be
  retried or lost safely, and a broker plus outbox for anything another service or the business depends on.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Spring events are a **method call with indirection**: same JVM, same thread (by default), no persistence. A broker is **durable, cross-process messaging** with its own failure modes and operational cost. They solve different problems, and good designs often use both: in-memory events to decouple modules, plus a durable outbox to bridge the events that must leave the process.

| | In-memory (Spring events) | Broker (Kafka / RabbitMQ) |
|---|---|---|
| Scope | same JVM | across services and languages |
| Durability | lost on crash | persisted, replicated |
| Latency | microseconds | milliseconds |
| Transaction | can join the caller's tx | separate system, needs outbox for atomicity |
| Back-pressure | none (sync) or executor queue (async) | consumer lag, prefetch |
| Replay | no | Kafka: yes, by offset |
| Ops cost | none | cluster to run, monitor, upgrade |
| Good for | module decoupling, side effects inside a service | integration between services, fan-out to many teams |

## How Spring events work under the hood

1. `ApplicationEventPublisher.publishEvent(obj)` (any object works since Spring 4.2; it is wrapped in a `PayloadApplicationEvent`).
2. The `ApplicationEventMulticaster` (default `SimpleApplicationEventMulticaster`) finds listeners whose parameter type matches, caching the resolution per event type.
3. With no executor configured, it invokes each listener **synchronously on the publishing thread**, in `@Order` order.

Consequences of the synchronous default:

- The listener runs **inside the caller's transaction**. Its DB writes commit or roll back together.
- An exception in a listener **propagates to the publisher** and can roll back the whole business operation.
- A slow listener makes the HTTP request slow.

### The transactional variants

`@TransactionalEventListener` registers a `TransactionSynchronization` instead of executing immediately. Phases:

| Phase | Runs | Typical use |
|---|---|---|
| `BEFORE_COMMIT` | just before commit, still inside tx | last-moment validation, flushing related writes |
| `AFTER_COMMIT` (default) | after a successful commit | emails, cache eviction, notifying others |
| `AFTER_ROLLBACK` | after rollback | compensation logging |
| `AFTER_COMPLETION` | either way | cleanup |

If no transaction is active, the listener is **silently skipped** unless `fallbackExecution = true`. That is a classic source of "my listener never fires" bugs in tests or non-transactional paths.

Another gotcha: in `AFTER_COMMIT`, the original transaction has committed but its resources may still be bound to the thread. If the listener writes to the DB, use `@Transactional(propagation = REQUIRES_NEW)` or run it `@Async`, otherwise the writes may not be committed.

```mermaid
sequenceDiagram
    participant S as UserService
    participant TX as Transaction
    participant M as Multicaster
    participant L as WelcomeEmail listener
    S->>TX: begin
    S->>S: save user
    S->>M: publishEvent(UserRegistered)
    M-->>TX: register AFTER_COMMIT callback
    S->>TX: commit
    TX-->>M: committed
    M->>L: invoke (async executor)
    Note over L: If the JVM dies here, the event is lost
```

## Code: decoupled modules inside one service

```java
public record UserRegistered(UUID userId, String email) {}

@Service
@RequiredArgsConstructor
class RegistrationService {
    private final UserRepository users;
    private final ApplicationEventPublisher events;

    @Transactional
    public UUID register(SignUp cmd) {
        User user = users.save(User.from(cmd));
        // The user module knows nothing about emails, loyalty points or analytics.
        events.publishEvent(new UserRegistered(user.id(), user.email()));
        return user.id();
    }
}

@Component
class WelcomeEmail {
    private final Mailer mailer;
    WelcomeEmail(Mailer mailer) { this.mailer = mailer; }

    @Async("mailExecutor")                                 // don't block the request thread
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    void on(UserRegistered e) {
        mailer.sendWelcome(e.email());                     // only runs if the user row is committed
    }
}

@Configuration
@EnableAsync
class AsyncConfig {
    @Bean
    Executor mailExecutor() {
        // Java 21: one virtual thread per task. Bound concurrency elsewhere if the mail API is rate limited.
        return Executors.newVirtualThreadPerTaskExecutor();
    }
}
```

## Making in-process events durable

The gap is the window between commit and listener completion. Two solid ways to close it:

### 1. Spring Modulith event publication registry

```java
@Component
class LoyaltyPoints {
    @ApplicationModuleListener   // = @Async + @Transactional(REQUIRES_NEW) + @TransactionalEventListener
    void on(UserRegistered e) {
        points.grantWelcomeBonus(e.userId());
    }
}
```

With `spring-modulith-starter-jpa` (or JDBC/Mongo), every publication to a transactional listener is **written to an `event_publication` table in the same transaction** as the business data. When the listener finishes, the entry is marked complete. On restart, incomplete publications can be resubmitted (`spring.modulith.events.republish-outstanding-events-on-restart=true`, or programmatically via `IncompleteEventPublications`). Modulith can also **externalize** events annotated with `@Externalized("users.registered")` to Kafka, RabbitMQ, JMS or SQS, which is effectively a built-in outbox.

### 2. Hand-rolled outbox

Write an `outbox` row in the same transaction, then relay it with a poller or Debezium CDC. More work, full control, language-agnostic.

Either way, delivery becomes **at least once**, so listeners must be idempotent.

## Decision guide

```mermaid
flowchart TD
  A["Who needs to react?"] -->|"code in the same deployable"| B{"Is losing it on a crash acceptable?"}
  A -->|"another service or team"| E["Broker + outbox"]
  B -->|"yes, e.g. cache evict, metrics"| C["Plain @EventListener or AFTER_COMMIT"]
  B -->|"no, e.g. grant points, send invoice"| D["Modulith registry or outbox"]
  D -->|"later extracted to a service"| E
```

## Production story

An e-commerce monolith sent order confirmation emails from an `@TransactionalEventListener(AFTER_COMMIT)` with `@Async`. During a Kubernetes node drain, pods were killed with a short grace period, and a few hundred customers never got their confirmation. Nobody noticed for days because there was no record that the event ever existed. The team adopted Spring Modulith's publication registry: a dashboard of incomplete publications older than five minutes became the alert, and a restart now resubmits them. Later, when the notification module was extracted into its own service, they just added `@Externalized` and the same events flowed through Kafka with no change to the publishing code.

## Testing event-driven modules

In-process events are easy to test, which is one of their underrated benefits. With Spring Boot 3.x you can record published events in a slice test, and Spring Modulith adds `Scenario` for asserting asynchronous outcomes:

```java
@SpringBootTest
@RecordApplicationEvents
class RegistrationServiceTest {
    @Autowired RegistrationService service;
    @Autowired ApplicationEvents events;

    @Test
    void publishesUserRegistered() {
        UUID id = service.register(new SignUp("ada@example.com", "Ada"));
        assertThat(events.stream(UserRegistered.class))
            .singleElement()
            .extracting(UserRegistered::userId)
            .isEqualTo(id);
    }
}
```

Note that `@TransactionalEventListener` listeners will not fire inside a test that rolls back its transaction (the default for `@Transactional` tests), which is another frequent "it works in prod but not in tests" surprise.

## Common follow-ups

- **Are Spring events ordered?** Synchronous listeners run in `@Order` sequence on one thread. Async listeners have no ordering guarantee.
- **What if a sync listener throws?** The exception propagates to `publishEvent` and the caller's transaction rolls back unless caught. With `AFTER_COMMIT`, exceptions are logged but cannot roll back the already committed transaction.
- **Can I use generics?** Yes, `ResolvableTypeProvider` lets listeners match `EntityCreated<Order>` precisely.
- **Why not call the email service directly?** You can, but then registration depends on email, loyalty, analytics and so on. Events invert the dependency so the core module stays stable.
- **How does this relate to Guava EventBus or Axon?** Same in-process pub/sub idea. Axon adds an event store and distribution.

## Pitfalls

- Doing remote calls in a synchronous listener inside the transaction, holding a DB connection while waiting on HTTP.
- `@TransactionalEventListener` silently not firing because there is no transaction.
- Writing to the DB in an `AFTER_COMMIT` listener without `REQUIRES_NEW`.
- `@Async` on the auto-configured executor without tuning: Spring Boot's default `ThreadPoolTaskExecutor` has 8 core threads and an unbounded queue, so a burst can queue work in memory indefinitely (set `spring.task.execution.pool.queue-capacity`).
- Treating in-memory events as integration events. Once another service depends on them, you need durability and a versioned contract.
- Mutable event objects shared across async listeners. Use records.
