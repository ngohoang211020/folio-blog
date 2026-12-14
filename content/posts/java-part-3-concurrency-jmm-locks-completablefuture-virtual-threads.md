---
title: "Java & Spring Boot Mastery (Part 3): Concurrency, JMM, CompletableFuture & Virtual Threads"
excerpt: "A guide to the Java Memory Model (volatile, happens-before), ReentrantLock vs synchronized, CompletableFuture fan-out, and Java 21 Virtual Threads."
category: "java"
tags:
  - java-concurrency
  - virtual-threads
  - jmm
  - completablefuture
status: "published"
series: "Java & Spring Boot Mastery"
part: 3
createdAt: "2026-12-03T08:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Understand `happens-before` visibility. `volatile` does not make `count++` atomic. For I/O concurrency, prefer `CompletableFuture` with timeouts, or Java 21 Virtual Threads. And if a lock wraps I/O, use `ReentrantLock` instead of `synchronized`.

## Java Memory Model (JMM) in 3 Rules

1. **Visibility vs Atomicity**: `volatile` makes sure other threads see the latest value. Its **happens-before** edge stops instruction reordering. But `volatile int count; count++;` is still a race. The `++` is a read, a change, and a write, and it is not atomic. Use `AtomicInteger` or `LongAdder` instead.
2. **Thread Pools**: Always set limits on `ThreadPoolExecutor` queues and thread counts. Under traffic spikes, don't blindly use unbounded `Executors.newCachedThreadPool()` or `newFixedThreadPool()`.
3. **Virtual Threads (Java 21+)**: Lightweight continuations that live on the heap (`spring.threads.virtual.enabled=true`). Never pool virtual threads. To limit how many calls hit a downstream service, use semaphores (see [Java Virtual Threads Deep Dive](/posts/java-virtual-threads-deep-dive)).

```mermaid
flowchart LR
    Task["Concurrent I/O Work"] --> FanOut["CompletableFuture.allOf(...) + orTimeout"]
    Task --> Loom["Executors.newVirtualThreadPerTaskExecutor()"]
    Loom --> Lock["Guard Blocking I/O with ReentrantLock (Avoid Pinning in JDK 21)"]
```

## Practical Pattern: Bounded Parallel Fan-Out with `CompletableFuture`

Two calls run in parallel, each with a timeout. A failed orders call gives an empty list:

```java
public DashboardView loadDashboard(UUID userId, Executor ioExecutor) {
    CompletableFuture<Profile> profileFut = CompletableFuture
            .supplyAsync(() -> profileClient.fetch(userId), ioExecutor)
            .orTimeout(2, TimeUnit.SECONDS);

    CompletableFuture<List<Order>> ordersFut = CompletableFuture
            .supplyAsync(() -> orderClient.recent(userId), ioExecutor)
            .orTimeout(2, TimeUnit.SECONDS)
            .exceptionally(ex -> List.of()); // graceful degradation on non-critical slice

    return profileFut.thenCombine(ordersFut, DashboardView::new).join();
}
```

## Recommended Sources

- [Baeldung — Java Concurrency & CompletableFuture](https://www.baeldung.com/java-completablefuture)
- [OpenJDK JEP 444 — Virtual Threads](https://openjdk.org/jeps/444)
