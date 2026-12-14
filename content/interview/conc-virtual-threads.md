---
title: What are virtual threads (Java 21) and when should you NOT use them?
topic: concurrency
kind: concept
difficulty: medium
tags: [loom, virtual-threads, java21, spring-boot, structured-concurrency, pinning]
order: 30
spokenAnswer: >-
  Virtual threads became final in Java 21 through JEP 444. They are lightweight threads that the JVM manages, not the
  OS. They run on a small pool of carrier threads. When one blocks on a socket, a lock, or a queue, it unmounts, and the
  carrier runs another one. So I can keep simple thread per request, blocking code, and still handle tens of thousands
  of concurrent requests. That used to need reactive programming. In Spring Boot 3.2 and later, it is one property,
  spring threads virtual enabled equals true. Now, where would I not use them, or be careful? CPU-bound work gets no
  benefit, so I keep a platform pool sized to the cores for that. On Java 21 to 23, blocking inside synchronized pins
  the carrier. So I use ReentrantLock in hot paths, or I upgrade to 24 or later, where JEP 491 fixed it. I never pool
  virtual threads. I create one per task. Heavy ThreadLocal caches get multiplied by the number of threads. And the
  bottleneck moves downstream. Ten thousand virtual threads against a connection pool of twenty just turn into
  timeouts. So I keep pool limits, a semaphore, and timeouts. Finally, if the team already has a well-tuned reactive
  stack with streaming and backpressure, I would not rewrite it just to adopt virtual threads.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Virtual threads (JEP 444, final in Java 21) make **blocking cheap**. A blocked virtual thread costs a small heap object, not an OS thread. So thread-per-request code scales to very high concurrency, with no callbacks or reactive operators. They are a **throughput tool for IO-bound concurrency**. They do not speed up a single request. And they move the bottleneck from your thread pool to whatever your threads are waiting on.

Use them for: request/response services, fan-out to HTTP, DB, or cache, blocking SDKs, and Kafka/JMS consumers that call slow services.

Avoid them, or be careful, when: the work is CPU-bound, you are on JDK 21-23 with heavy `synchronized` plus blocking, the code relies on large `ThreadLocal` caches, the downstream cannot absorb the extra concurrency, or you already run a mature reactive pipeline that needs streaming backpressure.

## The model in one picture

```mermaid
flowchart LR
    subgraph JVM
      V1["VT 1 (running)"] --> C1["Carrier 1"]
      V2["VT 2 (running)"] --> C2["Carrier 2"]
      V3["VT 3 (parked on socket)"] -.-> H["Heap: saved stack chunks"]
      V4["VT 4 (parked on lock)"] -.-> H
      V5["VT 5..100000 (parked)"] -.-> H
    end
    C1 --> CPU1["Core 1"]
    C2 --> CPU2["Core 2"]
```

Carriers are platform threads in a `ForkJoinPool`. By default, its parallelism equals the number of cores. Only mounted virtual threads use a carrier. The rest sit on the heap until the event they wait for happens. (The companion question on platform vs virtual threads covers the continuation mechanics in depth.)

## Turning them on

```java
// Plain Java: one virtual thread per task, never pooled
try (ExecutorService exec = Executors.newVirtualThreadPerTaskExecutor()) {
    Future<User> user    = exec.submit(() -> userClient.get(id));
    Future<List<Order>> orders = exec.submit(() -> orderClient.list(id));
    return new Profile(user.get(), orders.get());
}

// Factory for frameworks that accept a ThreadFactory
ThreadFactory vtf = Thread.ofVirtual().name("kafka-handler-", 0).factory();
```

```yaml
# Spring Boot 3.2+
spring:
  threads:
    virtual:
      enabled: true      # Tomcat/Jetty request handling, @Async, @Scheduled, Kafka/Rabbit listeners
```

With the property on, Spring Boot sets up the embedded web server and the `applicationTaskExecutor` to use virtual threads. One note: virtual threads are daemon threads. So a pure background app should set `spring.main.keep-alive=true` to keep the JVM alive.

## When NOT to use them (and what to do instead)

| Situation | Why virtual threads hurt or don't help | Better option |
|---|---|---|
| CPU-bound work (image resize, compression, big JSON transforms, crypto) | no blocking means no unmounting; only `N_cpu` can run anyway, and they can starve IO-bound virtual threads of carriers | a dedicated platform pool sized to cores, or `ForkJoinPool` |
| JDK 21-23 with blocking inside `synchronized` | the carrier is pinned; enough pinned threads freeze the scheduler | `ReentrantLock` around blocking code, or upgrade to JDK 24+ (JEP 491) |
| Native/JNI calls that block | pins on every JDK version | isolate them on a platform pool |
| Large per-thread `ThreadLocal` caches (`SimpleDateFormat`, buffers, Jackson objects) | 100k threads times a 64 KB buffer is 6 GB | share thread-safe objects (`DateTimeFormatter`), pass context explicitly, use Scoped Values |
| Downstream with hard limits (DB pool of 20, rate-limited API) | more concurrency just turns into connection-acquire timeouts | a `Semaphore` or bulkhead per dependency, plus timeouts |
| Mature reactive stack with streaming and backpressure (WebFlux + R2DBC, Kafka Streams) | the rewrite costs a lot, and you lose operators you rely on | keep it; use VTs for new blocking code |
| Code that assumes a small, fixed number of threads (pool-based `ThreadLocal` reuse, thread affinity) | the meaning changes with one thread per task | refactor before you switch |
| Very latency-sensitive tight loops | no time slicing; a long CPU loop holds a carrier | platform threads |

## Limiting concurrency the right way

Pooling virtual threads to "limit them" is the wrong tool. A pool limits *threads*. But what you really want to limit is *access to a resource*.

```java
@Component
class InventoryGateway {
    // At most 30 concurrent calls, matching what the inventory service can absorb
    private final Semaphore permits = new Semaphore(30);
    private final RestClient client;

    InventoryGateway(RestClient.Builder builder) {
        this.client = builder.baseUrl("http://inventory").build();
    }

    Stock stock(String sku) {
        boolean acquired = false;
        try {
            acquired = permits.tryAcquire(200, TimeUnit.MILLISECONDS);
            if (!acquired) throw new ServiceBusyException("inventory");   // fail fast, map to 503
            return client.get().uri("/stock/{sku}", sku).retrieve().body(Stock.class);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException(e);
        } finally {
            if (acquired) permits.release();
        }
    }
}
```

Also check HikariCP `maximumPoolSize` and `connectionTimeout`, HTTP client connection pool limits, and per-call read timeouts. With virtual threads, these become your real concurrency controls.

## Pinning: detect and fix

```java
// JDK 21-23: pins the carrier for the entire HTTP call
public synchronized Token refresh() {
    return authClient.fetchToken();        // blocking IO inside a monitor
}

// Fix that works on every JDK: ReentrantLock lets the virtual thread unmount
private final ReentrantLock lock = new ReentrantLock();
public Token refresh() {
    lock.lock();
    try { return authClient.fetchToken(); }
    finally { lock.unlock(); }
}
```

To detect it, use the JFR event `jdk.VirtualThreadPinned`. It is on by default above 20 ms, and you can view it in JDK Mission Control. On 21-23 you also have `-Djdk.tracePinnedThreads=full`. Here, third-party libraries matter more than your own code. JDBC drivers, older HTTP clients, and logging appenders have been updated over time to avoid `synchronized` around IO. So keep your dependencies current.

## Structured concurrency and Scoped Values

Virtual threads make it natural to start a thread per subtask. The missing piece is **lifecycle**. If one subtask fails, the others should be cancelled. And no subtask should outlive the request. `StructuredTaskScope` solves this. It has been in preview since Java 21, and its API was reshaped in Java 25 with `StructuredTaskScope.open()` and `Joiner`s. Because the API is still in preview and has changed between releases, many teams stay with `newVirtualThreadPerTaskExecutor()` plus explicit timeouts in production.

Scoped Values (final in Java 25 via JEP 506) replace `ThreadLocal` for passing request context down a call tree, like a tenant ID or trace info. They are immutable, bounded to a scope, and cheap for child threads to inherit.

## Migration checklist

```mermaid
flowchart TD
    A["Profile: is the service IO-bound?"] -->|no| X["Stay on platform pools"]
    A -->|yes| B["Upgrade JDK, ideally 24+, and libraries (JDBC driver, HTTP client)"]
    B --> C["Enable spring.threads.virtual.enabled in a canary"]
    C --> D["Watch JFR pinning events, carrier utilization, heap"]
    D --> E["Add semaphores and timeouts for every bounded downstream"]
    E --> F["Remove obsolete large thread pools and ThreadLocal caches"]
    F --> G["Load test at 2-3x peak, compare p99 and error rate"]
```

## Production story

A service, similar to an API gateway, combined six downstream calls per request. It ran on Tomcat with `maxThreads=400`. When partners slowed down, all 400 threads blocked. The service returned connection-refused errors, even though CPU sat at 15%. After the move to JDK 21 with virtual threads, in-flight requests could grow into the thousands. Throughput during slowdowns roughly tripled. But the first canary used up the PostgreSQL connection pool for audit logging. Thousands of virtual threads queued on 20 connections. They hit `SQLTransientConnectionException` after the default 30 s `connectionTimeout`. Three changes fixed it: a semaphore that matched the pool size, a lower `connectionTimeout` of 2 s, and async audit writes through a bounded queue. The team kept a separate 8-thread platform pool for PDF rendering, which is CPU-bound.

## Common follow-ups

- **Do virtual threads make my code faster?** Per request, no. They let more requests wait at the same time. That raises throughput when threads are your limit.
- **Should I still use `CompletableFuture`?** For simple fan-out, blocking code on virtual threads is easier to read and debug. Keep futures where APIs already return them.
- **Do virtual threads work with `@Transactional`?** Yes. `ThreadLocal`-based transaction binding works, because each request still runs on one (virtual) thread.
- **What about `ThreadLocal` in libraries like MDC?** It works, but values are per virtual thread. Pass context to child tasks explicitly.
- **How many carriers are there?** By default, `availableProcessors()`. You can tune it with `jdk.virtualThreadScheduler.parallelism`.
- **Can I set priority or make them non-daemon?** No. Priority is ignored, and they are always daemon threads.

## Pitfalls

- Wrapping virtual threads in a fixed-size pool.
- Forgetting that the DB pool, not the thread count, is now your concurrency limit.
- Blocking in `synchronized` on JDK 21-23, or in native code.
- Running CPU-heavy tasks on the virtual scheduler.
- Big `ThreadLocal` caches multiplied by thousands of threads.
- Assuming `Thread.sleep` loops or busy-waiting are harmless. A spin loop never yields.
