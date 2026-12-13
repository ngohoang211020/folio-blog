---
title: How do you size and configure a ThreadPoolExecutor? What happens when it's saturated?
topic: concurrency
kind: concept
difficulty: medium
tags: [executor, thread-pool, backpressure]
order: 20
spokenAnswer: >-
  For CPU-bound work I size the pool around the number of cores. For IO-bound work the rough formula is cores times one
  plus wait time over compute time, but I validate with load tests. The important part is how ThreadPoolExecutor behaves:
  it creates threads up to the core size, then queues tasks, and only when the queue is full does it grow to max size,
  and after that it applies the rejection policy. So with an unbounded LinkedBlockingQueue, max pool size is never used
  and the queue can grow until out of memory. In production I use a bounded queue, named threads, a deliberate rejection
  policy such as CallerRunsPolicy for backpressure or failing fast, and I expose metrics for active threads and queue depth.
  For blocking IO on Java 21, virtual threads often remove the sizing problem entirely.
createdAt: 2026-12-13T00:00:00.000Z
---

## Execution order (common trap)
1. `poolSize < core` → new thread.
2. else → **enqueue**.
3. queue full and `poolSize < max` → new thread.
4. else → `RejectedExecutionHandler`.

> With `Executors.newFixedThreadPool` the queue is an **unbounded** `LinkedBlockingQueue` → hidden OOM risk.

```java
var pool = new ThreadPoolExecutor(
    16, 32, 60, TimeUnit.SECONDS,
    new ArrayBlockingQueue<>(500),
    Thread.ofPlatform().name("payment-io-", 0).factory(),
    new ThreadPoolExecutor.CallerRunsPolicy());   // natural backpressure
```

## Sizing
- CPU-bound: `N_cpu` (or `N_cpu + 1`).
- IO-bound: `N_cpu × U × (1 + W/C)` → then load test.
- Separate pools per dependency (**bulkhead**) so a slow downstream doesn't exhaust everything.

## Rejection policies
`AbortPolicy` (throw, default) · `CallerRunsPolicy` (throttle producer) · `DiscardPolicy` / `DiscardOldestPolicy` (lossy — only for best-effort work).

**Shutdown:** `shutdown()` → `awaitTermination` → `shutdownNow()`; tie it to Spring lifecycle for graceful shutdown.
