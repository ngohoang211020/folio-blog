---
title: How do you implement a thread-safe Singleton in Java, and why are Spring singletons different?
topic: design-patterns
kind: concept
difficulty: easy
tags: [singleton, thread-safety, double-checked-locking, class-initialization, spring-scopes, java-memory-model]
order: 40
spokenAnswer: >-
  In plain Java the two implementations I would actually use are an enum with a single value, which the JVM makes
  thread safe and which also survives serialization and reflection attacks, or the holder class idiom, where a private
  static nested class holds the instance. The JVM initializes a class lazily on first use and the class initialization
  is guarded by a lock, so I get lazy and thread safe creation without writing any synchronization myself. Double checked
  locking also works, but only if the field is volatile, because without volatile another thread can see a non null
  reference to an object whose constructor has not finished, due to reordering. Beyond the mechanics, I would point out
  that classic singletons are global mutable state, they hide dependencies, are hard to replace in tests and are really
  one per class loader, not one per JVM. Spring singletons are different, singleton there means one instance per
  application context, created and injected by the container, so I get the shared instance without static access and can
  swap it with a mock. The catch is the same though, a Spring singleton is shared by every request thread, so it must be
  stateless or explicitly thread safe, and I never keep request or user data in its fields.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **Best options in plain Java**: `enum` singleton (Effective Java's recommendation) or the **initialization-on-demand holder** idiom. Both rely on the JVM's class-initialization guarantees, so they are lazy (or near-lazy) and thread-safe with no explicit locking.
- **Double-checked locking** is correct only with a `volatile` field (since Java 5's memory model).
- **Classic singletons are a design smell** more often than not: hidden global state, hard to test.
- **Spring singleton scope** means *one instance per `ApplicationContext`, injected*. It solves the testability problem but not the concurrency one: the bean is shared by all threads, so it must be stateless or thread-safe.

## Implementations, from worst to best

### 1. Naive lazy (broken under concurrency)

```java
public final class Registry {
    private static Registry instance;
    private Registry() {}
    public static Registry get() {
        if (instance == null) instance = new Registry();   // race: two threads can both create
        return instance;
    }
}
```

Two threads can see `null` simultaneously, creating two instances. Worse, without a happens-before edge, a thread might see a reference to a partially constructed object.

### 2. Synchronized accessor (correct, slower)

```java
public static synchronized Registry get() {
    if (instance == null) instance = new Registry();
    return instance;
}
```

Correct, but every call takes a monitor. Uncontended locking is cheap on modern JVMs, so this is often fine, but it is never better than options 4 or 5.

### 3. Eager static final

```java
public final class Registry {
    private static final Registry INSTANCE = new Registry();
    private Registry() {}
    public static Registry get() { return INSTANCE; }
}
```

Thread-safe through class initialization. It is "eager" only relative to class init, which happens on first active use of the class, so in practice it is usually lazy enough. Its weakness: if the class has other static members, touching them creates the instance too.

### 4. Double-checked locking (needs `volatile`)

```java
public final class Registry {
    private static volatile Registry instance;          // volatile is essential
    private Registry() {}

    public static Registry get() {
        Registry local = instance;                       // one volatile read on the fast path
        if (local == null) {
            synchronized (Registry.class) {
                local = instance;
                if (local == null) {
                    instance = local = new Registry();
                }
            }
        }
        return local;
    }
}
```

Why `volatile`? `instance = new Registry()` is roughly three steps: allocate memory, run the constructor, publish the reference. Without `volatile`, the JIT or CPU may reorder publishing before construction completes, so another thread on the unsynchronized fast path sees a non-null but half-initialized object. The volatile write creates a happens-before edge with the volatile read. The `local` variable is a micro-optimisation to avoid reading the volatile field twice.

### 5. Holder idiom (lazy, lock-free on the fast path)

```java
public final class Config {
    private Config() { /* load expensive config */ }

    private static final class Holder {
        static final Config INSTANCE = new Config();
    }

    public static Config get() { return Holder.INSTANCE; }
}
```

`Holder` is not initialized until `get()` first touches it. JLS section 12.4.2 specifies that class initialization is performed under an initialization lock, and after it completes all threads see the fully initialized static fields. After that, access is a plain static read.

### 6. Enum singleton

```java
public enum IdGenerator {
    INSTANCE;
    private final AtomicLong seq = new AtomicLong();
    public long next() { return seq.incrementAndGet(); }
}
```

Advantages: thread-safe initialization, serialization returns the same constant (no `readResolve` needed), and reflection cannot call the constructor (`Constructor.newInstance` throws for enums). Downsides: cannot extend a class, always eager on class init, and it feels unusual to some teams.

| Approach | Lazy | Thread-safe | Serialization-safe | Reflection-safe | Complexity |
|---|---|---|---|---|---|
| Naive lazy | yes | no | no | no | low |
| Synchronized method | yes | yes | no | no | low |
| Eager static final | on class init | yes | no | no | low |
| DCL + volatile | yes | yes | no | no | medium |
| Holder idiom | yes | yes | no | no | low |
| Enum | on class init | yes | yes | yes | low |

For "serialization-safe" on non-enum versions, add `readResolve()` returning the instance. For reflection, throw from the constructor if the instance already exists.

## Why singletons are a design smell

- **Hidden dependencies**: `Config.get()` buried in a method makes its dependency invisible in the constructor signature.
- **Global mutable state**: tests influence each other; ordering bugs appear in parallel test runs.
- **Hard to substitute**: you cannot pass a fake without static mocking tools.
- **Lifecycle**: no clean shutdown or reload hook.
- **Not truly one per JVM**: one per **class loader**. In application servers, OSGi, or test frameworks with isolated class loaders, you can have several.

Legitimate uses remain: stateless utilities, caches of immutable data, JDK-level things like `Runtime.getRuntime()`.

## Spring singletons are different

```mermaid
flowchart LR
  subgraph CtxA["ApplicationContext A"]
    S1["PricingService bean"]
  end
  subgraph CtxB["ApplicationContext B (e.g. test context)"]
    S2["PricingService bean"]
  end
  T1[Request thread 1] --> S1
  T2[Request thread 2] --> S1
  T3[Request thread 3] --> S1
```

| Classic GoF singleton | Spring singleton bean |
|---|---|
| one per class loader | one per `ApplicationContext` (per bean definition) |
| class enforces it (private constructor) | container enforces it; the class is a normal class |
| static access, hidden dependency | constructor injection, visible dependency |
| hard to test | swap with `@MockitoBean` or a test config |
| no lifecycle | `@PostConstruct`, `@PreDestroy`, `SmartLifecycle` |

Spring creates singletons eagerly at startup by default (use `@Lazy` to defer), stores them in `DefaultSingletonBeanRegistry`, and uses a three-level cache to resolve some circular dependencies during creation. You can even have two beans of the same class with different names; each is a "singleton".

Other scopes: `prototype` (new instance each lookup), `request`, `session`, `application`, `websocket`. Injecting a shorter-lived scope into a singleton requires a scoped proxy (`@RequestScope` creates one by default) or `ObjectProvider`.

## The concurrency trap in Spring

```java
@Service
public class CheckoutService {
    private User currentUser;                 // BUG: shared across all request threads
    private final List<String> errors = new ArrayList<>();   // BUG: not thread-safe, grows forever

    public Receipt checkout(User user, Cart cart) {
        this.currentUser = user;              // thread B overwrites thread A's user
        validate(cart);
        return charge(currentUser, cart);     // may charge the wrong user
    }
}
```

Correct version: keep per-request data in local variables or method parameters; keep fields `final` and immutable or thread-safe.

```java
@Service
public class CheckoutService {
    private final PaymentGateway payments;    // stateless collaborator
    private final Clock clock;

    public CheckoutService(PaymentGateway payments, Clock clock) {
        this.payments = payments; this.clock = clock;
    }

    public Receipt checkout(User user, Cart cart) {
        List<String> errors = validate(cart); // local, per call
        if (!errors.isEmpty()) throw new InvalidCartException(errors);
        return payments.charge(user.id(), cart.total(), clock.instant());
    }
}
```

If you genuinely need shared mutable state (counters, caches), use `AtomicLong`, `ConcurrentHashMap`, Caffeine, or move it out of the JVM (Redis) when you run several instances.

## Production story

An internal API intermittently returned another customer's address in a response. The root cause was a `@Component` mapper that stored the "current locale and customer" in instance fields to avoid passing them through several private methods. Under load, two requests interleaved between setting the field and reading it. It never reproduced locally with a single user. The fix was trivial (pass a context record as a parameter), but the incident triggered two guardrails: a SpotBugs/Sonar rule for non-final fields in Spring stereotypes, and a concurrency test firing parallel requests with distinct users and asserting each response matched its caller.

## Common follow-ups

- **"Is a Spring singleton thread-safe?"** Only if you make it so. Spring guarantees safe *publication* after startup, not safe *use*.
- **"How do you break a classic singleton?"** Reflection (`setAccessible(true)`), serialization without `readResolve`, cloning, or multiple class loaders. Enum resists the first two.
- **"Singleton vs static utility class?"** A singleton can implement interfaces and be injected; a static class cannot. Prefer neither when a normal injected bean will do.
- **"What about virtual threads?"** Nothing changes for singletons. `synchronized` in DCL is fine; JDK 24+ no longer pins virtual threads in most `synchronized` cases.

## Pitfalls

- DCL without `volatile`.
- Mutable instance fields in `@Service`, `@Component`, `@Controller` beans.
- `SimpleDateFormat` (not thread-safe) as a singleton field; use `DateTimeFormatter`.
- Assuming one instance across a cluster; a singleton is per JVM (per class loader) at best.
- Static singletons holding a Spring bean reference, bypassing the container.
- Injecting a prototype into a singleton and expecting a new instance per call.
