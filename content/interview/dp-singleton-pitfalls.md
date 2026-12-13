---
title: How do you implement a thread-safe Singleton in Java, and why are Spring singletons different?
topic: design-patterns
kind: concept
difficulty: easy
tags: [singleton, thread-safety]
order: 40
spokenAnswer: >-
  The simplest thread-safe singletons are an enum with one value, which also handles serialization and reflection, or
  the holder class idiom, where a static nested class holds the instance and the JVM's class initialization guarantees
  lazy and thread-safe creation. Double-checked locking works only with a volatile field. But classic singletons are
  global state: hard to test and they hide dependencies. In Spring, singleton means one instance per application context,
  managed by the container and injected, so I get the benefits without static access. The catch is the same though: a
  Spring singleton is shared by all request threads, so it must be stateless or thread-safe, never store request data in
  fields.
createdAt: 2026-12-13T00:00:00.000Z
---

```java
public enum IdGenerator {           // 1. enum singleton
    INSTANCE;
    private final AtomicLong seq = new AtomicLong();
    public long next() { return seq.incrementAndGet(); }
}

public final class Config {          // 2. holder idiom (lazy, no locking)
    private Config() {}
    private static final class Holder { static final Config INSTANCE = new Config(); }
    public static Config get() { return Holder.INSTANCE; }
}
```

| Classic singleton | Spring singleton bean |
|---|---|
| one per classloader | one per `ApplicationContext` |
| static access, hidden dependency | injected, mockable |
| hard to test | easy to replace in tests |

> [!WARNING]
> Bug seen in real code: `@Service` with a mutable field like `private User currentUser;` — shared across all requests → data leaks between users.
