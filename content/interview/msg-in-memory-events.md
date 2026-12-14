---
title: In-memory events (Spring ApplicationEvent) vs a message broker — when is each appropriate?
topic: messaging
kind: concept
difficulty: medium
tags: [spring-events, transactional-event-listener, modular-monolith, spring-modulith, outbox, kafka]
order: 30
spokenAnswer: >-
  Spring application events stay inside the process. When I call publish event, the application event multicaster
  calls the matching listeners in the same JVM. By default, it does this synchronously, on the caller's thread. So the
  listeners share the transaction, and an exception in a listener goes back to the publisher. I can make them
  asynchronous with Async. The most important variant is the transactional event listener with phase after commit. It
  runs only once the database transaction has really committed. So I never send a welcome email for a user that was
  rolled back. These events are great for decoupling modules inside one service or a modular monolith. They take
  microseconds, and they need no infrastructure. The limits are just as clear. Events live only in memory. If the pod
  crashes after the commit and before the listener finishes, the event is gone. Other services cannot see them, and
  there is no replay. When I need durability, delivery across services, or replay, I persist the event in the same
  transaction. I use Spring Modulith's event publication registry or an outbox table. Then I externalize it to Kafka or
  RabbitMQ. So my rule is simple. In memory for internal side effects that can safely be retried or lost. A broker plus
  an outbox for anything another service or the business depends on.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Spring events are a **method call with an extra layer in between**. Same JVM, same thread (by default), no persistence. A broker gives you **durable messaging between processes**, with its own failure modes and operating cost. They solve different problems. Good designs often use both. In-memory events decouple modules, and a durable outbox carries the events that must leave the process.

| | In-memory (Spring events) | Broker (Kafka / RabbitMQ) |
|---|---|---|
| Scope | the same JVM | across services and languages |
| Durability | lost on a crash | persisted, replicated |
| Latency | microseconds | milliseconds |
| Transaction | can join the caller's tx | a separate system, needs an outbox for atomicity |
| Back-pressure | none (sync) or the executor queue (async) | consumer lag, prefetch |
| Replay | no | Kafka: yes, by offset |
| Ops cost | none | a cluster to run, monitor, and upgrade |
| Good for | module decoupling, side effects inside a service | integration between services, fan-out to many teams |

## How Spring events work under the hood

1. You call `ApplicationEventPublisher.publishEvent(obj)`. Since Spring 4.2, any object works. It gets wrapped in a `PayloadApplicationEvent`.
2. The `ApplicationEventMulticaster` (by default `SimpleApplicationEventMulticaster`) finds the listeners whose parameter type matches. It caches this lookup per event type.
3. With no executor configured, it calls each listener **synchronously on the publishing thread**, in `@Order` order.

The synchronous default has some consequences:

- The listener runs **inside the caller's transaction**. Its DB writes commit or roll back together with the caller's.
- An exception in a listener **goes back to the publisher**. It can roll back the whole business operation.
- A slow listener makes the HTTP request slow.

### The transactional variants

`@TransactionalEventListener` does not run right away. It registers a `TransactionSynchronization` instead. Here are the phases:

| Phase | Runs | Typical use |
|---|---|---|
| `BEFORE_COMMIT` | just before the commit, still inside the tx | last-moment validation, flushing related writes |
| `AFTER_COMMIT` (default) | after a successful commit | emails, cache eviction, notifying others |
| `AFTER_ROLLBACK` | after a rollback | compensation logging |
| `AFTER_COMPLETION` | either way | cleanup |

If no transaction is active, the listener is **skipped without any warning**, unless you set `fallbackExecution = true`. This is a classic cause of "my listener never fires" bugs in tests or in paths without a transaction.

Here is another gotcha. In `AFTER_COMMIT`, the original transaction has committed, but its resources may still be bound to the thread. If the listener writes to the DB, use `@Transactional(propagation = REQUIRES_NEW)` or run it `@Async`. Otherwise, the writes may not be committed.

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

The gap is the window between the commit and the moment the listener finishes. There are two solid ways to close it.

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

Use `spring-modulith-starter-jpa` (or JDBC/Mongo). Then every publication to a transactional listener is **written to an `event_publication` table, in the same transaction** as the business data. When the listener finishes, the entry is marked complete. On restart, unfinished publications can be sent again (`spring.modulith.events.republish-outstanding-events-on-restart=true`, or in code through `IncompleteEventPublications`). Modulith can also **externalize** events marked with `@Externalized("users.registered")` to Kafka, RabbitMQ, JMS, or SQS. In effect, that is a built-in outbox.

### 2. Hand-rolled outbox

Write an `outbox` row in the same transaction. Then relay it with a poller or with Debezium CDC. It is more work, but you get full control, and it works with any language.

Either way, delivery becomes **at least once**. So listeners must be idempotent.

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

An e-commerce monolith sent order confirmation emails from an `@TransactionalEventListener(AFTER_COMMIT)` with `@Async`. During a Kubernetes node drain, pods were killed with a short grace period. A few hundred customers never got their confirmation. Nobody noticed for days, because there was no record that the event ever existed. The team moved to Spring Modulith's publication registry. A dashboard of unfinished publications older than five minutes became the alert. And a restart now sends them again. Later, they extracted the notification module into its own service. They just added `@Externalized`, and the same events flowed through Kafka. The publishing code did not change at all.

## Testing event-driven modules

In-process events are easy to test, and people often forget this benefit. With Spring Boot 3.x, you can record published events in a slice test. Spring Modulith adds `Scenario` for checking asynchronous outcomes:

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

Note that `@TransactionalEventListener` listeners will not fire inside a test that rolls back its transaction. That is the default for `@Transactional` tests. It is another common "it works in prod but not in tests" surprise.

## Common follow-ups

- **Are Spring events ordered?** Synchronous listeners run in `@Order` sequence on one thread. Async listeners have no ordering guarantee.
- **What if a sync listener throws?** The exception goes back to `publishEvent`, and the caller's transaction rolls back, unless you catch it. With `AFTER_COMMIT`, exceptions are logged, but they cannot roll back a transaction that already committed.
- **Can I use generics?** Yes. `ResolvableTypeProvider` lets listeners match `EntityCreated<Order>` exactly.
- **Why not call the email service directly?** You can. But then registration depends on email, loyalty, analytics, and so on. Events flip the dependency, so the core module stays stable.
- **How does this relate to Guava EventBus or Axon?** It is the same in-process pub/sub idea. Axon adds an event store and distribution.

## Pitfalls

- Making remote calls in a synchronous listener inside the transaction. You hold a DB connection while you wait on HTTP.
- `@TransactionalEventListener` silently not firing because there is no transaction.
- Writing to the DB in an `AFTER_COMMIT` listener without `REQUIRES_NEW`.
- `@Async` on the auto-configured executor without tuning. Spring Boot's default `ThreadPoolTaskExecutor` has 8 core threads and an unbounded queue. So a burst can pile up work in memory with no limit (set `spring.task.execution.pool.queue-capacity`).
- Treating in-memory events as integration events. Once another service depends on them, you need durability and a versioned contract.
- Mutable event objects shared across async listeners. Use records.
