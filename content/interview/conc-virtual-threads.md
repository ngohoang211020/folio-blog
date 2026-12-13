---
title: What are virtual threads (Java 21) and when should you NOT use them?
topic: concurrency
kind: concept
difficulty: medium
tags: [loom, virtual-threads, java21, spring-boot, structured-concurrency, pinning]
order: 30
spokenAnswer: >-
  Virtual threads, final in Java 21 through JEP 444, are lightweight threads managed by the JVM rather than the OS. They
  run on a small pool of carrier threads, and when one blocks on a socket, a lock or a queue, it unmounts and the carrier
  runs another one. That means I can keep simple thread-per-request, blocking code and still handle tens of thousands of
  concurrent requests, which used to require reactive programming. In Spring Boot 3.2 and later it's one property,
  spring.threads.virtual.enabled equals true. Where I would not use them, or would be careful: CPU-bound work gets no
  benefit, so I keep a platform pool sized to cores for that. On Java 21 to 23, blocking inside synchronized pins the
  carrier, so I either use ReentrantLock in hot paths or upgrade to 24 or later where JEP 491 fixed it. I never pool
  virtual threads; I create one per task. Heavy ThreadLocal caches get multiplied by the number of threads. And the
  bottleneck moves downstream, so ten thousand virtual threads against a connection pool of twenty just turns into
  timeouts; I keep pool limits, a semaphore and timeouts. If the team already has a well-tuned reactive stack with
  streaming and backpressure, I wouldn't rewrite it just to adopt virtual threads.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Virtual threads (JEP 444, final in Java 21) make **blocking cheap**. A blocked virtual thread costs a small heap object instead of an OS thread, so thread-per-request code scales to very high concurrency without callbacks or reactive operators. They are a **throughput tool for IO-bound concurrency**, not a speed-up for individual requests, and they move the bottleneck from your thread pool to whatever your threads are waiting on.

Use them for: request/response services, fan-out to HTTP/DB/cache, blocking SDKs, Kafka/JMS consumers that call slow services.

Avoid or be careful when: work is CPU-bound, you are on JDK 21-23 with heavy `synchronized` + blocking, code relies on large `ThreadLocal` caches, the downstream cannot absorb the extra concurrency, or you already run a mature reactive pipeline that needs streaming backpressure.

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

Carriers are platform threads in a `ForkJoinPool` with parallelism equal to the number of cores by default. Only mounted virtual threads use a carrier. The rest sit on the heap until the event they wait for fires. (The companion question on platform vs virtual threads covers the continuation mechanics in depth.)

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

With the property on, Spring Boot configures the embedded web server and the `applicationTaskExecutor` to use virtual threads. Note that virtual threads are daemon threads, so a pure background app should set `spring.main.keep-alive=true` to keep the JVM alive.

## When NOT to use them (and what to do instead)

| Situation | Why virtual threads hurt or don't help | Better option |
|---|---|---|
| CPU-bound work (image resize, compression, big JSON transforms, crypto) | no blocking means no unmounting; only `N_cpu` can run anyway, and they can starve IO-bound virtual threads of carriers | dedicated platform pool sized to cores, or `ForkJoinPool` |
| JDK 21-23 with blocking inside `synchronized` | carrier is pinned; enough pinned threads freeze the scheduler | `ReentrantLock` around blocking code, upgrade to JDK 24+ (JEP 491) |
| Native/JNI calls that block | pins on every JDK version | isolate on a platform pool |
| Large per-thread `ThreadLocal` caches (`SimpleDateFormat`, buffers, Jackson objects) | 100k threads times a 64 KB buffer is 6 GB | share thread-safe objects (`DateTimeFormatter`), pass context explicitly, Scoped Values |
| Downstream with hard limits (DB pool of 20, rate-limited API) | more concurrency just becomes connection-acquire timeouts | `Semaphore` or bulkhead per dependency, timeouts |
| Mature reactive stack with streaming and backpressure (WebFlux + R2DBC, Kafka Streams) | rewrite cost, you lose operators you rely on | keep it; use VTs for new blocking code |
| Code assuming a small fixed number of threads (pool-based `ThreadLocal` reuse, thread affinity) | semantics change with one thread per task | refactor before switching |
| Very latency-sensitive tight loops | no time slicing; a long CPU loop holds a carrier | platform threads |

## Limiting concurrency the right way

Pooling virtual threads to "limit them" is the wrong tool: the pool limits *threads*, but what you want to limit is *access to a resource*.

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

Also check: HikariCP `maximumPoolSize` and `connectionTimeout`, HTTP client connection pool limits, and per-call read timeouts. With virtual threads these become your real concurrency controls.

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

Detection: JFR event `jdk.VirtualThreadPinned` (on by default above 20 ms), viewable in JDK Mission Control; on 21-23 also `-Djdk.tracePinnedThreads=full`. Third-party libraries matter more than your own code here: JDBC drivers, older HTTP clients and logging appenders have been updated over time to avoid `synchronized` around IO, so keep dependencies current.

## Structured concurrency and Scoped Values

Virtual threads make it natural to spawn a thread per subtask. The missing piece is **lifecycle**: if one subtask fails, the others should be cancelled, and no subtask should outlive the request. `StructuredTaskScope` (preview since Java 21, API reshaped in Java 25 with `StructuredTaskScope.open()` and `Joiner`s) addresses this. Because the API is still in preview and has changed between releases, many teams stick to `newVirtualThreadPerTaskExecutor()` with explicit timeouts in production.

Scoped Values (final in Java 25 via JEP 506) are the replacement for `ThreadLocal` when passing request context such as tenant ID or trace info down a call tree: immutable, bounded to a scope, and cheap to inherit by child threads.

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

An API gateway-style service aggregated six downstream calls per request using Tomcat with `maxThreads=400`. During partner slowdowns, all 400 threads blocked and the service returned connection-refused errors even though CPU sat at 15%. Moving to JDK 21 with virtual threads let in-flight requests grow into the thousands, and throughput during slowdowns roughly tripled. The first canary, however, exhausted the PostgreSQL connection pool used for audit logging: thousands of virtual threads queued on 20 connections and hit `SQLTransientConnectionException` after the 30 s default `connectionTimeout`. Adding a semaphore matching the pool size, lowering `connectionTimeout` to 2 s, and making audit writes asynchronous through a bounded queue fixed it. The team kept a separate 8-thread platform pool for PDF rendering, which is CPU-bound.

## Common follow-ups

- **Do virtual threads make my code faster?** Per request, no. They let more requests wait concurrently, which raises throughput when you are thread-limited.
- **Should I still use `CompletableFuture`?** For simple fan-out, blocking code on virtual threads is easier to read and debug. Keep futures where APIs already return them.
- **Do virtual threads work with `@Transactional`?** Yes, `ThreadLocal`-based transaction binding works because each request still runs on one (virtual) thread.
- **What about `ThreadLocal` in libraries like MDC?** Works, but values are per virtual thread; propagate context explicitly to child tasks.
- **How many carriers are there?** Default `availableProcessors()`, tunable via `jdk.virtualThreadScheduler.parallelism`.
- **Can I set priority or make them non-daemon?** No; priority is ignored and they are always daemon.

## Pitfalls

- Wrapping virtual threads in a fixed-size pool.
- Forgetting that the DB pool, not the thread count, is now your concurrency limit.
- Blocking in `synchronized` on JDK 21-23 or in native code.
- CPU-heavy tasks on the virtual scheduler.
- Big `ThreadLocal` caches multiplied by thousands of threads.
- Assuming `Thread.sleep` loops or busy-waiting are harmless; a spin loop never yields.
