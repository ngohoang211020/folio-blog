---
title: What are virtual threads (Java 21) and when should you NOT use them?
topic: concurrency
kind: concept
difficulty: medium
tags: [loom, virtual-threads, java21]
order: 30
spokenAnswer: >-
  Virtual threads are lightweight threads managed by the JVM, mounted on a small pool of carrier platform threads.
  When a virtual thread blocks on IO, it unmounts and the carrier runs something else, so I can have a million
  concurrent blocking tasks with simple thread-per-request code instead of reactive programming. They help IO-bound
  workloads, not CPU-bound ones. Things to watch: before Java 24, blocking inside a synchronized block pins the carrier,
  so I used ReentrantLock in hot paths; I don't pool virtual threads, I create one per task; ThreadLocal-heavy code can use a
  lot of memory; and the real limit moves downstream, so I still need connection pool limits or a semaphore to protect the
  database. In Spring Boot 3.2 plus it's one property: spring.threads.virtual.enabled equals true.
createdAt: 2026-12-13T00:00:00.000Z
---

## Model
- `Thread.ofVirtual().start(r)` / `Executors.newVirtualThreadPerTaskExecutor()`.
- Carriers = `ForkJoinPool` sized to cores. Blocking JDK calls (sockets, `Lock`, `sleep`, `BlockingQueue`) → **unmount**.

## Good fit
Thread-per-request servers, fan-out HTTP/DB calls, replacing `CompletableFuture` chains with plain blocking code.

## Caveats

| Caveat | Mitigation |
|---|---|
| **Pinning**: `synchronized` + blocking (JDK 21–23), native frames | `ReentrantLock`; JDK 24 (JEP 491) fixes `synchronized` pinning; detect via `-Djdk.tracePinnedThreads` / JFR `VirtualThreadPinned` |
| CPU-bound work | no benefit — use platform pool |
| Don't pool them | create per task; limit concurrency with `Semaphore` |
| Downstream overload (DB pool of 20 vs 10k virtual threads) | bound with semaphores / pool sizes, timeouts |
| Heavy `ThreadLocal` caches | prefer `ScopedValue` (preview → final) |

```java
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    var user  = exec.submit(() -> userClient.get(id));
    var order = exec.submit(() -> orderClient.list(id));
    return new Profile(user.get(), order.get());
}
```

**Follow-up:** Structured concurrency (`StructuredTaskScope`) for cancellation and error propagation across subtasks.
