---
title: How do you compose async calls with CompletableFuture and handle timeouts and errors?
topic: concurrency
kind: concept
difficulty: medium
tags: [completablefuture, async, timeouts, error-handling, virtual-threads]
order: 50
spokenAnswer: >-
  CompletableFuture is a promise that I can complete from anywhere and compose into a pipeline. I use thenApply for a
  synchronous transform. I use thenCompose when the next step is itself async, so I don't end up with a future of a
  future. And I use thenCombine or allOf when independent calls should run in parallel and then be joined. For errors,
  an exception in any stage skips the next stages until it reaches exceptionally, handle or whenComplete. It arrives
  wrapped in a CompletionException, so I unwrap the cause before I choose a fallback. For latency, I put orTimeout or
  completeOnTimeout on each remote call. Both were added in Java nine. I also put an overall deadline on the combined
  result. I watch for three mistakes. First, running blocking IO on the common ForkJoinPool. So I always pass my own
  executor to the Async methods. Second, calling join in the middle of a chain. Third, assuming that cancel or a timeout
  stops the work underneath. It does not interrupt the running task, so the HTTP client needs its own timeout too. On
  Java twenty one, for simple fan-out, I often use virtual threads with plain blocking calls instead. Stack traces and
  debugging are much nicer that way.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`CompletableFuture<T>` (Java 8+) is both a `Future` and a `CompletionStage`. It holds a value that will arrive later. It also gives you a set of combinators to build a **dependency graph** of async steps. A senior answer covers four things:

1. **Composition**: `thenApply` (map), `thenCompose` (flatMap), and `thenCombine` / `allOf` / `anyOf` (join).
2. **Error flow**: exceptions travel down the chain, wrapped in `CompletionException`, until `exceptionally` / `handle` / `whenComplete` deals with them.
3. **Time limits**: `orTimeout` and `completeOnTimeout` (Java 9+). Also know that they do **not** stop the work underneath.
4. **Threads**: which executor runs each stage. If you get this wrong (blocking IO on `ForkJoinPool.commonPool()`), you get the number one production bug.

## How it works under the hood

A `CompletableFuture` holds a `volatile Object result` and a **Treiber stack of dependent actions** (`Completion` objects). Completing it is a CAS on `result`. Whoever wins (a worker thread, a timeout, a manual `complete()`) then pops the dependents and fires them.

The key result of this is **which thread runs a non-async stage**:

- If the future is **already complete** when you call `thenApply(fn)`, then `fn` runs **right away on the calling thread**.
- Otherwise, `fn` runs on **the thread that completes the previous stage** (for example, a Netty event loop or your IO pool thread).
- `thenApplyAsync(fn)` without an executor runs on `ForkJoinPool.commonPool()`. That pool has `availableProcessors() - 1` threads. If that parallelism would be below 2, the JDK uses a new thread per task instead.
- `thenApplyAsync(fn, executor)` runs on the executor you choose. This is what you want for anything that blocks.

```mermaid
flowchart LR
    A["supplyAsync(getUser, io)"] --> C["thenCombine(Profile::new)"]
    B["supplyAsync(getOrders, io)"] --> T1["completeOnTimeout(List.of(), 300ms)"]
    T1 --> C
    C --> D["thenCompose(enrichAsync)"]
    D --> E["orTimeout(1s)"]
    E --> F{"handle(result, ex)"}
    F -->|ok| G["Profile"]
    F -->|"TimeoutException / other"| H["fallback or rethrow"]
```

## The composition toolbox

| Method | Shape | Use it for |
|---|---|---|
| `supplyAsync(s, ex)` / `runAsync(r, ex)` | start | start work on a given executor |
| `thenApply(fn)` | `T -> U` | a cheap synchronous transform |
| `thenCompose(fn)` | `T -> CF<U>` | the next step is itself async (avoids `CF<CF<U>>`) |
| `thenCombine(other, bifn)` | two futures -> one | two independent calls, combine the results |
| `allOf(cfs...)` | `CF<Void>` | wait for N futures, then read each with `join()` |
| `anyOf(cfs...)` | `CF<Object>` | the first to finish wins (hedged requests) |
| `thenAccept` / `thenRun` | side effect | terminal consumers |
| `exceptionally(fn)` | `Throwable -> T` | a fallback value on error |
| `handle(bifn)` | `(T, Throwable) -> U` | map success and failure in one place |
| `whenComplete(biconsumer)` | observe only | logging/metrics. The result or error passes through unchanged |
| `exceptionallyCompose` (Java 12) | `Throwable -> CF<T>` | an async fallback, like calling a secondary service |
| `orTimeout(t, unit)` (Java 9) | fail | completes exceptionally with `TimeoutException` |
| `completeOnTimeout(v, t, unit)` (Java 9) | default | completes normally with a default value |

## A realistic fan-out with timeouts and fallbacks

```java
@Service
public class ProfileService {

    private static final Logger log = LoggerFactory.getLogger(ProfileService.class);

    // Bounded, named pool for blocking HTTP calls. On Java 21 a virtual-thread executor is a good choice too.
    private final ExecutorService io = new ThreadPoolExecutor(
            32, 32, 0, TimeUnit.SECONDS,
            new ArrayBlockingQueue<>(1_000),
            Thread.ofPlatform().name("profile-io-", 0).factory(),
            new ThreadPoolExecutor.AbortPolicy());

    private final UserClient users;
    private final OrderClient orders;
    private final RecommendationClient recs;

    public ProfileService(UserClient users, OrderClient orders, RecommendationClient recs) {
        this.users = users; this.orders = orders; this.recs = recs;
    }

    public CompletableFuture<Profile> load(long userId) {
        CompletableFuture<User> user = CompletableFuture
                .supplyAsync(() -> users.get(userId), io)           // mandatory: no fallback
                .orTimeout(400, TimeUnit.MILLISECONDS);

        CompletableFuture<List<Order>> recentOrders = CompletableFuture
                .supplyAsync(() -> orders.recent(userId), io)
                .completeOnTimeout(List.of(), 300, TimeUnit.MILLISECONDS)   // degrade gracefully
                .exceptionally(ex -> {
                    log.warn("orders failed for {}", userId, unwrap(ex));
                    return List.of();
                });

        return user
                .thenCombine(recentOrders, Profile::new)
                // enrichment is itself async -> thenCompose, not thenApply
                .thenCompose(p -> recs.forUserAsync(userId)
                        .completeOnTimeout(List.of(), 200, TimeUnit.MILLISECONDS)
                        .thenApply(p::withRecommendations))
                .orTimeout(1, TimeUnit.SECONDS)                      // overall deadline
                .whenComplete((p, ex) -> {
                    if (ex != null) log.error("profile load failed for {}", userId, unwrap(ex));
                });
    }

    static Throwable unwrap(Throwable ex) {
        return (ex instanceof CompletionException || ex instanceof ExecutionException)
                && ex.getCause() != null ? ex.getCause() : ex;
    }
}
```

In a Spring MVC controller, you can return the `CompletableFuture<Profile>` directly. Spring completes the HTTP response asynchronously when the future completes. In WebFlux, wrap it with `Mono.fromFuture(...)`.

### Joining N results with `allOf`

```java
List<CompletableFuture<Price>> futures = skus.stream()
        .map(sku -> CompletableFuture.supplyAsync(() -> pricing.price(sku), io)
                .orTimeout(250, TimeUnit.MILLISECONDS))
        .toList();

CompletableFuture<List<Price>> all = CompletableFuture
        .allOf(futures.toArray(CompletableFuture[]::new))
        .thenApply(v -> futures.stream().map(CompletableFuture::join).toList()); // join() is safe: all done
```

`allOf` fails if **any** input fails. But it still waits for every input to finish first. It does not short-circuit. If you need fail-fast, cancel the rest yourself, or use structured concurrency (see below).

## Error propagation in detail

- An exception thrown inside `supplyAsync` completes the future exceptionally. Dependents see it wrapped in a `CompletionException`. Dependent stages are **skipped** until an error-handling stage.
- `join()` throws an unchecked `CompletionException`. `get()` throws a checked `ExecutionException`. Both wrap the cause. Java 19 added `resultNow()`, `exceptionNow()` and `state()` for futures that are already complete.
- `exceptionally` **recovers**: the downstream sees a normal value. `whenComplete` only **observes**: the downstream still sees the error.
- A failed future that nobody looks at just sits there. Nobody logs it. Always end a fire-and-forget chain with a `whenComplete` or `exceptionally` that logs.

```mermaid
sequenceDiagram
    participant S1 as supplyAsync
    participant S2 as thenApply
    participant S3 as thenCompose
    participant H as exceptionally
    participant D as downstream
    S1->>S2: completes with CompletionException(IOException)
    Note over S2,S3: fn not invoked, error passed along
    S2->>S3: same exception
    S3->>H: same exception
    H->>D: fallback value (normal completion)
```

## Timeouts and cancellation: the part people get wrong

`orTimeout` uses one shared daemon scheduler thread (`CompletableFuture.Delayer`). After the delay, it completes the future exceptionally. It **does not interrupt** the thread that runs the supplier. `cancel(true)` is the same. The `mayInterruptIfRunning` flag has no effect in `CompletableFuture`. The future is marked cancelled, and dependents fail with `CancellationException`. But the HTTP call or SQL query keeps running, and it keeps holding a connection.

Practical rules:

- Put a **real timeout on the client**. That means connect and read timeouts on `RestClient` / `WebClient` / `HttpClient`, and a JDBC query timeout or PostgreSQL `statement_timeout`. `orTimeout` only limits how long *the caller* waits.
- Make per-call timeouts shorter than the overall deadline. Then one slow dependency cannot use up the whole budget.
- Keep timeout callbacks cheap. Non-async stages triggered by a timeout run on the `Delayer` thread. If you block it, you delay every other timeout in the JVM. After a timeout, use the `*Async(fn, executor)` variants if the next step does real work.

## CompletableFuture vs virtual threads vs structured concurrency

| | CompletableFuture | Virtual threads + blocking code | StructuredTaskScope |
|---|---|---|---|
| Java version | 8+ | 21+ | preview since 21, the API is still changing |
| Style | callback pipeline | plain sequential code | fork/join inside a scope |
| Stack traces | split across threads | normal | normal |
| Cancel siblings on failure | manual | manual | automatic |
| Best for | libraries that return futures, event-driven code, reactive interop | request/response services that fan out | fan-out where all subtasks share one lifetime |

```java
// Java 21 alternative: the same fan-out, readable as sequential code
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    Future<User> user = exec.submit(() -> users.get(userId));
    Future<List<Order>> recent = exec.submit(() -> orders.recent(userId));
    return new Profile(user.get(400, TimeUnit.MILLISECONDS), recent.get(300, TimeUnit.MILLISECONDS));
}
```

I still use `CompletableFuture` when an API already returns one (Spring `@Async`, the JDK `HttpClient.sendAsync`, `KafkaTemplate.send()` in Spring Kafka 3). I also use it for "first of N" hedging with `anyOf`.

## Production story

A product-detail endpoint fanned out to five services with `supplyAsync(...)` and **no executor argument**. In staging, it was fine. In production, it ran on a 4-vCPU container, so the common pool had 3 threads. Each call blocked on HTTP for 50-200 ms. At around 30 RPS, requests queued up inside the pool. p99 went from about 180 ms to over 4 s. Unrelated `parallelStream()` code in the same JVM stalled too, because it shares the common pool. The thread dump showed every `ForkJoinPool.commonPool-worker-*` thread in a socket read. The fix had four parts: a dedicated bounded executor per downstream (a bulkhead), read timeouts at the client level, `completeOnTimeout` fallbacks for the two optional services, and a metric on executor queue depth. p99 dropped back under 250 ms.

## Common follow-ups

- **`thenApply` vs `thenCompose`?** If you use `thenApply` with a function that returns a future, you get `CF<CF<T>>`. `thenCompose` flattens it. It is the same as `map` vs `flatMap`.
- **`handle` vs `exceptionally` vs `whenComplete`?** `exceptionally` runs only on error, and it recovers. `handle` always runs and can transform both outcomes. `whenComplete` always runs, but it cannot change the result.
- **Does `orTimeout` free the thread?** No. It completes the future. The task keeps running unless your client times out or the task checks for interruption.
- **How do you pass MDC or trace context?** Wrap the executor (Spring's `TaskDecorator`, Micrometer context propagation). Stages run on other threads, where the `ThreadLocal` values are missing.
- **Why not just call `get()`?** It is fine at the very edge of the system. But inside a chain, it blocks a pool thread. It can also deadlock a bounded pool that waits on its own tasks.
- **How do you test it?** Complete futures by hand (`new CompletableFuture<>()`, then `complete` / `completeExceptionally`). Inject a direct executor (`Runnable::run`) to make the order predictable.

## Pitfalls

- Using `*Async` methods without an executor for blocking IO. It starves the common pool and affects `parallelStream`.
- Swallowed failures in fire-and-forget chains: no `join`, no `exceptionally`, no log.
- Forgetting to unwrap `CompletionException` before `instanceof` checks in fallbacks.
- Assuming `cancel(true)` or `orTimeout` interrupts the running task.
- `allOf` over hundreds of futures with no timeout per future. One hung call holds up the whole result.
- Losing `ThreadLocal` context (security, MDC, transactions) across stages. `@Transactional` does not cover async stages.
- Heavy work in non-async stages that ends up running on an event loop or on the timeout scheduler thread.
