---
title: How do you compose async calls with CompletableFuture and handle timeouts and errors?
topic: concurrency
kind: concept
difficulty: medium
tags: [completablefuture, async, timeouts, error-handling, virtual-threads]
order: 50
spokenAnswer: >-
  CompletableFuture is a promise I can complete from anywhere and compose into a pipeline. I use thenApply for a
  synchronous transform, thenCompose when the next step is itself async, so I don't end up with a future of a future,
  and thenCombine or allOf when independent calls should run in parallel and be joined. For errors, an exception in any
  stage skips the following stages until it hits exceptionally, handle or whenComplete, and it arrives wrapped in a
  CompletionException, so I unwrap the cause before deciding on a fallback. For latency I put orTimeout or
  completeOnTimeout, added in Java 9, on each remote call and an overall deadline on the combined result. The mistakes I
  watch for are running blocking IO on the common ForkJoinPool, so I always pass my own executor to the Async methods;
  calling join in the middle of a chain; and assuming cancel or a timeout stops the underlying work, because it doesn't
  interrupt the running task, so the HTTP client needs its own timeout too. On Java 21, for simple fan-out I often use
  virtual threads with plain blocking calls instead, because stack traces and debugging are much nicer.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

`CompletableFuture<T>` (Java 8+) is both a `Future` and a `CompletionStage`: a container for a value that will arrive later, plus a set of combinators to build a **dependency graph** of async steps. A senior answer covers four things:

1. **Composition** — `thenApply` (map), `thenCompose` (flatMap), `thenCombine` / `allOf` / `anyOf` (join).
2. **Error flow** — exceptions propagate down the chain, wrapped in `CompletionException`, until `exceptionally` / `handle` / `whenComplete` deals with them.
3. **Time bounds** — `orTimeout` and `completeOnTimeout` (Java 9+), and the fact that they do **not** stop the underlying work.
4. **Threads** — which executor runs each stage. Getting this wrong (blocking IO on `ForkJoinPool.commonPool()`) is the number one production bug.

## How it works under the hood

A `CompletableFuture` holds a `volatile Object result` and a **Treiber stack of dependent actions** (`Completion` objects). Completion is a CAS on `result`; whoever wins (a worker thread, a timeout, a manual `complete()`) then pops and fires the dependents.

The key consequence is **which thread runs a non-async stage**:

- If the future is **already complete** when you call `thenApply(fn)`, `fn` runs **immediately on the calling thread**.
- Otherwise `fn` runs on **the thread that completes the previous stage** (for example a Netty event loop or your IO pool thread).
- `thenApplyAsync(fn)` without an executor runs on `ForkJoinPool.commonPool()`, which has `availableProcessors() - 1` threads. If that parallelism would be below 2, the JDK uses a new thread per task instead.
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
| `supplyAsync(s, ex)` / `runAsync(r, ex)` | start | kick off work on a given executor |
| `thenApply(fn)` | `T -> U` | cheap synchronous transform |
| `thenCompose(fn)` | `T -> CF<U>` | next step is itself async (avoids `CF<CF<U>>`) |
| `thenCombine(other, bifn)` | two futures -> one | two independent calls, combine results |
| `allOf(cfs...)` | `CF<Void>` | wait for N futures, then read each with `join()` |
| `anyOf(cfs...)` | `CF<Object>` | first to finish wins (hedged requests) |
| `thenAccept` / `thenRun` | side effect | terminal consumers |
| `exceptionally(fn)` | `Throwable -> T` | fallback value on error |
| `handle(bifn)` | `(T, Throwable) -> U` | map success and failure in one place |
| `whenComplete(biconsumer)` | observe only | logging/metrics; result or error passes through unchanged |
| `exceptionallyCompose` (Java 12) | `Throwable -> CF<T>` | async fallback, e.g. call a secondary service |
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

In a Spring MVC controller you can return the `CompletableFuture<Profile>` directly; Spring completes the HTTP response asynchronously when the future completes. In WebFlux, wrap it with `Mono.fromFuture(...)`.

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

`allOf` fails if **any** input fails, but it still waits for every input to finish first. It does not short-circuit. If you need fail-fast, either cancel the rest yourself or use structured concurrency (below).

## Error propagation in detail

- An exception thrown inside `supplyAsync` completes the future exceptionally; dependents see it wrapped in a `CompletionException`. Dependent stages are **skipped** until an error-handling stage.
- `join()` throws an unchecked `CompletionException`; `get()` throws a checked `ExecutionException`. Both wrap the cause. Java 19 added `resultNow()`, `exceptionNow()` and `state()` for already-completed futures.
- `exceptionally` **recovers**: the downstream sees a normal value. `whenComplete` **observes**: the downstream still sees the error.
- An unobserved failed future just sits there. Nobody logs it. Always end a fire-and-forget chain with `whenComplete` or `exceptionally` that logs.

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

`orTimeout` uses a single shared daemon scheduler thread (`CompletableFuture.Delayer`) to complete the future exceptionally after the delay. It **does not interrupt** the thread that is running the supplier. `cancel(true)` is the same: the `mayInterruptIfRunning` flag has no effect in `CompletableFuture`. The future is marked cancelled, dependents fail with `CancellationException`, but the HTTP call or SQL query keeps running and keeps holding a connection.

Practical rules:

- Put a **real timeout on the client** (connect and read timeouts on `RestClient` / `WebClient` / `HttpClient`, a JDBC query timeout or PostgreSQL `statement_timeout`). `orTimeout` only bounds how long *the caller* waits.
- Set per-call timeouts shorter than the overall deadline, so one slow dependency cannot consume the whole budget.
- Keep timeout callbacks cheap. Non-async stages triggered by a timeout run on the `Delayer` thread, and blocking it delays every other timeout in the JVM. Use the `*Async(fn, executor)` variants after a timeout if the next step does real work.

## CompletableFuture vs virtual threads vs structured concurrency

| | CompletableFuture | Virtual threads + blocking code | StructuredTaskScope |
|---|---|---|---|
| Java version | 8+ | 21+ | preview since 21, API still evolving |
| Style | callback pipeline | plain sequential code | fork/join within a scope |
| Stack traces | fragmented across threads | normal | normal |
| Cancel siblings on failure | manual | manual | automatic |
| Best for | libraries returning futures, event-driven code, reactive interop | request/response services doing fan-out | fan-out where all subtasks share a lifetime |

```java
// Java 21 alternative: the same fan-out, readable as sequential code
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    Future<User> user = exec.submit(() -> users.get(userId));
    Future<List<Order>> recent = exec.submit(() -> orders.recent(userId));
    return new Profile(user.get(400, TimeUnit.MILLISECONDS), recent.get(300, TimeUnit.MILLISECONDS));
}
```

I still use `CompletableFuture` when an API already returns one (Spring `@Async`, the JDK `HttpClient.sendAsync`, `KafkaTemplate.send()` in Spring Kafka 3), and for "first of N" hedging with `anyOf`.

## Production story

A product-detail endpoint fanned out to five services with `supplyAsync(...)` and **no executor argument**. In staging it was fine. In production on a 4-vCPU container the common pool had 3 threads; each call blocked on HTTP for 50-200 ms, so at around 30 RPS requests queued inside the pool, p99 went from about 180 ms to over 4 s, and unrelated `parallelStream()` code in the same JVM stalled too because it shares the common pool. The thread dump showed every `ForkJoinPool.commonPool-worker-*` thread in a socket read. The fix: a dedicated bounded executor per downstream (bulkhead), client-level read timeouts, `completeOnTimeout` fallbacks for the two optional services, and a metric on executor queue depth. p99 dropped back under 250 ms.

## Common follow-ups

- **`thenApply` vs `thenCompose`?** `thenApply` with a function returning a future gives `CF<CF<T>>`. `thenCompose` flattens it. Same as `map` vs `flatMap`.
- **`handle` vs `exceptionally` vs `whenComplete`?** `exceptionally` runs only on error and recovers; `handle` always runs and can transform both outcomes; `whenComplete` always runs but cannot change the result.
- **Does `orTimeout` free the thread?** No. It completes the future; the task keeps running unless your client times out or the task checks interruption.
- **How do you pass MDC or trace context?** Wrap the executor (Spring's `TaskDecorator`, Micrometer context propagation), because stages run on other threads where `ThreadLocal` values are absent.
- **Why not just call `get()`?** Fine at the very edge of the system, but inside a chain it blocks a pool thread and can deadlock a bounded pool that waits on its own tasks.
- **How do you test it?** Complete futures manually (`new CompletableFuture<>()` then `complete` / `completeExceptionally`) and inject a direct executor (`Runnable::run`) to make ordering deterministic.

## Pitfalls

- `*Async` methods without an executor for blocking IO (starves the common pool, affects `parallelStream`).
- Swallowed failures in fire-and-forget chains: no `join`, no `exceptionally`, no log.
- Forgetting to unwrap `CompletionException` before `instanceof` checks in fallbacks.
- Assuming `cancel(true)` or `orTimeout` interrupts the running task.
- `allOf` over hundreds of futures with no per-future timeout: one hung call holds the whole result.
- Losing `ThreadLocal` context (security, MDC, transactions) across stages; `@Transactional` does not span async stages.
- Heavy work in non-async stages that ends up running on an event loop or on the timeout scheduler thread.
