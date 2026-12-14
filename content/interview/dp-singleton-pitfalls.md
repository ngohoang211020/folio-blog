---
title: How do you implement a thread-safe Singleton in Java, and why are Spring singletons different?
topic: design-patterns
kind: concept
difficulty: easy
tags: [singleton, thread-safety, double-checked-locking, class-initialization, spring-scopes, java-memory-model]
order: 40
spokenAnswer: >-
  In plain Java, there are two implementations I would actually use. The first is an enum with a single value. The JVM
  makes it thread safe, and it also survives serialization and reflection attacks. The second is the holder class
  idiom, where a private static nested class holds the instance. The JVM initializes a class lazily, on first use, and
  class initialization is guarded by a lock. So I get lazy, thread safe creation without writing any synchronization
  myself. Double checked locking also works, but only if the field is volatile. Without volatile, because of reordering,
  another thread can see a non null reference to an object whose constructor has not finished. Beyond the mechanics, I
  would point out that classic singletons are global mutable state. They hide dependencies. They are hard to replace in
  tests. And they are really one per class loader, not one per JVM. Spring singletons are different. There, singleton
  means one instance per application context, created and injected by the container. So I get the shared instance
  without static access, and I can swap it with a mock. The catch is the same, though. A Spring singleton is shared by
  every request thread. So it must be stateless or thread safe on purpose, and I never keep request or user data in its
  fields.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **Best options in plain Java**: the `enum` singleton (Effective Java's recommendation), or the **initialization-on-demand holder** idiom. Both rely on the JVM's class-initialization guarantees. So they are lazy (or close to lazy) and thread-safe, with no explicit locking.
- **Double-checked locking** is only correct with a `volatile` field (since the Java 5 memory model).
- **Classic singletons are a design smell** more often than not. They are hidden global state, and they are hard to test.
- **Spring singleton scope** means *one instance per `ApplicationContext`, injected*. It solves the testability problem, but not the concurrency one. All threads share the bean, so it must be stateless or thread-safe.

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

Two threads can see `null` at the same moment and create two instances. It gets worse. Without a happens-before edge, a thread might see a reference to an object that is only partly built.

### 2. Synchronized accessor (correct, slower)

```java
public static synchronized Registry get() {
    if (instance == null) instance = new Registry();
    return instance;
}
```

This is correct, but every call takes a monitor. Uncontended locking is cheap on modern JVMs, so this is often fine. But it is never better than options 4 or 5.

### 3. Eager static final

```java
public final class Registry {
    private static final Registry INSTANCE = new Registry();
    private Registry() {}
    public static Registry get() { return INSTANCE; }
}
```

This is thread-safe through class initialization. It is only "eager" compared to class init, and class init happens on the first active use of the class. So in practice, it is usually lazy enough. Its weakness: if the class has other static members, touching them also creates the instance.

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

Why `volatile`? `instance = new Registry()` is roughly three steps. Allocate memory, run the constructor, publish the reference. Without `volatile`, the JIT or the CPU may move the publish step before the constructor finishes. Then another thread on the unsynchronized fast path sees an object that is non-null but half-initialized. The volatile write creates a happens-before edge with the volatile read. The `local` variable is a small optimization, so you don't read the volatile field twice.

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

`Holder` is not initialized until `get()` first touches it. JLS section 12.4.2 says class initialization runs under an initialization lock. Once it completes, all threads see the fully initialized static fields. After that, access is a plain static read.

### 6. Enum singleton

```java
public enum IdGenerator {
    INSTANCE;
    private final AtomicLong seq = new AtomicLong();
    public long next() { return seq.incrementAndGet(); }
}
```

The advantages: initialization is thread-safe. Serialization returns the same constant (no `readResolve` needed). And reflection can't call the constructor (`Constructor.newInstance` throws for enums). The downsides: it can't extend a class, it is always eager on class init, and some teams find it unusual.

| Approach | Lazy | Thread-safe | Serialization-safe | Reflection-safe | Complexity |
|---|---|---|---|---|---|
| Naive lazy | yes | no | no | no | low |
| Synchronized method | yes | yes | no | no | low |
| Eager static final | on class init | yes | no | no | low |
| DCL + volatile | yes | yes | no | no | medium |
| Holder idiom | yes | yes | no | no | low |
| Enum | on class init | yes | yes | yes | low |

To make the non-enum versions "serialization-safe", add a `readResolve()` that returns the instance. For reflection, throw from the constructor if the instance already exists.

## Why singletons are a design smell

- **Hidden dependencies**: a `Config.get()` buried in a method hides the dependency. You can't see it in the constructor signature.
- **Global mutable state**: tests affect each other, and ordering bugs show up in parallel test runs.
- **Hard to substitute**: you can't pass in a fake without static mocking tools.
- **Lifecycle**: there is no clean hook for shutdown or reload.
- **Not truly one per JVM**: it is one per **class loader**. In application servers, OSGi, or test frameworks with isolated class loaders, you can have several.

Some uses are still fine: stateless utilities, caches of immutable data, and JDK-level things like `Runtime.getRuntime()`.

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
| the class enforces it (private constructor) | the container enforces it; the class is a normal class |
| static access, hidden dependency | constructor injection, visible dependency |
| hard to test | swap with `@MockitoBean` or a test config |
| no lifecycle | `@PostConstruct`, `@PreDestroy`, `SmartLifecycle` |

By default, Spring creates singletons eagerly at startup (use `@Lazy` to delay that). It stores them in `DefaultSingletonBeanRegistry`. It uses a three-level cache to resolve some circular dependencies during creation. You can even have two beans of the same class with different names. Each one is a "singleton".

There are other scopes too: `prototype` (a new instance on each lookup), `request`, `session`, `application`, and `websocket`. To inject a shorter-lived scope into a singleton, you need a scoped proxy (`@RequestScope` creates one by default) or an `ObjectProvider`.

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

The correct version keeps per-request data in local variables or method parameters. Fields stay `final`, and they are immutable or thread-safe.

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

What if you really need shared mutable state, like counters or caches? Use `AtomicLong`, `ConcurrentHashMap`, or Caffeine. When you run several instances, move it out of the JVM (Redis).

## Production story

An internal API sometimes returned another customer's address in a response. The root cause was a `@Component` mapper. It stored the "current locale and customer" in instance fields, to avoid passing them through several private methods. Under load, two requests interleaved between setting the field and reading it. It never reproduced locally with a single user. The fix was simple: pass a context record as a parameter. But the incident led to two guardrails. One was a SpotBugs/Sonar rule for non-final fields in Spring stereotypes. The other was a concurrency test. It fired parallel requests with different users, and checked that each response matched its caller.

## Common follow-ups

- **"Is a Spring singleton thread-safe?"** Only if you make it so. Spring guarantees safe *publication* after startup. It does not guarantee safe *use*.
- **"How do you break a classic singleton?"** With reflection (`setAccessible(true)`), serialization without `readResolve`, cloning, or multiple class loaders. An enum resists the first two.
- **"Singleton vs static utility class?"** A singleton can implement interfaces and be injected. A static class can't. Prefer neither when a normal injected bean will do.
- **"What about virtual threads?"** Nothing changes for singletons. `synchronized` in DCL is fine. JDK 24+ no longer pins virtual threads in most `synchronized` cases.

## Pitfalls

- DCL without `volatile`.
- Mutable instance fields in `@Service`, `@Component`, or `@Controller` beans.
- `SimpleDateFormat` (not thread-safe) as a singleton field. Use `DateTimeFormatter`.
- Assuming one instance across a cluster. A singleton is per JVM (per class loader) at best.
- Static singletons holding a reference to a Spring bean, which goes around the container.
- Injecting a prototype into a singleton and expecting a new instance on every call.
