---
title: "Java & Spring Boot Mastery (Part 3): Concurrency, JMM, CompletableFuture & Virtual Threads"
excerpt: "Mastering the Java Memory Model (volatile, happens-before), ReentrantLock vs synchronized, CompletableFuture fan-out, and Java 21 Virtual Threads."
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
> **TL;DR:** Understand `happens-before` visibility (`volatile` is not atomic `count++`!), prefer `CompletableFuture` timeouts or Java 21 Virtual Threads for I/O concurrency, and swap `synchronized` around I/O for `ReentrantLock`.

## Java Memory Model (JMM) in 3 Rules

1. **Visibility vs Atomicity**: `volatile` guarantees cross-thread memory visibility and prevents instruction reordering via a **happens-before** edge, but `volatile int count; count++;` is still a non-atomic read-modify-write race—use `AtomicInteger` or `LongAdder` instead!
2. **Thread Pools**: Always bound `ThreadPoolExecutor` queues and thread counts—never use unbounded `Executors.newCachedThreadPool()` or `newFixedThreadPool()` blindly under spikes.
3. **Virtual Threads (Java 21+)**: Lightweight heap-mounted continuations (`spring.threads.virtual.enabled=true`). Never pool virtual threads; use semaphores for downstream concurrency limits (see [Java Virtual Threads Deep Dive](/posts/java-virtual-threads-deep-dive)).

```mermaid
flowchart LR
    Task["Concurrent I/O Work"] --> FanOut["CompletableFuture.allOf(...) + orTimeout"]
    Task --> Loom["Executors.newVirtualThreadPerTaskExecutor()"]
    Loom --> Lock["Guard Blocking I/O with ReentrantLock (Avoid Pinning in JDK 21)"]
```

## Practical Pattern: Bounded Parallel Fan-Out with `CompletableFuture`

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
