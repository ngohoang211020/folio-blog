---
title: How do you size and configure a ThreadPoolExecutor? What happens when it's saturated?
topic: concurrency
kind: concept
difficulty: medium
tags: [executor, thread-pool, backpressure, little-law, bulkhead]
order: 20
spokenAnswer: >-
  I start from the kind of work. For CPU-bound tasks, the pool should be about the number of cores. More threads just
  add context switches. For IO-bound tasks, I use the rule of thumb cores times one plus wait time over compute time.
  Or better, Little's law. The threads I need equal the target throughput times the time each task holds a thread.
  Then I check it with a load test, because the real ceiling is usually downstream, like a connection pool of twenty.
  The part people get wrong is the order ThreadPoolExecutor follows. It creates threads up to the core size. Then it
  queues. Only when the queue is full does it grow toward the max size. When that is reached, it calls the rejection
  handler. So with an unbounded LinkedBlockingQueue, which is what newFixedThreadPool uses, max size is never used.
  The queue can grow until the heap runs out, while latency quietly explodes. In production I use a bounded queue and
  named threads. I pick a rejection policy on purpose. Either CallerRunsPolicy to push back on the producer, or abort
  and return 503 fast. I use separate pools per dependency as bulkheads. And I track active count and queue depth. On
  Java 21, for blocking IO, virtual threads plus a semaphore often replace the whole sizing exercise.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A thread pool is a **queueing system**. Sizing it is a capacity-planning question: how many tasks must be in service at once? Configuring it is a failure-mode question: what happens when demand is higher than that? Here is the senior answer. Size from the workload with Little's law. Bound everything (threads and queue). Choose the saturation behavior on purpose. Isolate dependencies. And watch the queue depth.

## The execution algorithm (the classic trap)

Here is what `ThreadPoolExecutor.execute(task)` does:

```mermaid
flowchart TD
    A["execute(task)"] --> B{"poolSize < corePoolSize?"}
    B -->|yes| C["start a new core thread with this task"]
    B -->|no| D{"queue.offer(task) succeeds?"}
    D -->|yes| E["task waits in queue"]
    D -->|no, queue full| F{"poolSize < maximumPoolSize?"}
    F -->|yes| G["start a non-core thread with this task"]
    F -->|no| H["RejectedExecutionHandler.rejectedExecution"]
```

What people miss:

- New threads beyond core are created **only when the queue is full**. Many people expect the opposite (grow first, then queue).
- With an **unbounded queue**, `offer` never fails. So `maximumPoolSize` is dead config, and rejection never happens. `Executors.newFixedThreadPool(n)` and `newSingleThreadExecutor()` both use an unbounded `LinkedBlockingQueue`.
- `Executors.newCachedThreadPool()` is the other extreme. It uses a `SynchronousQueue` (no capacity) and a max of `Integer.MAX_VALUE`. So a burst creates thousands of threads.
- Until `corePoolSize` is reached, a new thread is created even if other core threads are idle. `prestartAllCoreThreads()` warms them up ahead of time.
- Non-core threads die after `keepAliveTime` of idle time. Core threads do too, if you set `allowCoreThreadTimeOut(true)`.

## Sizing: the math

**CPU-bound** (parsing, compression, crypto, in-memory computation):

```
threads ≈ N_cpu            (sometimes N_cpu + 1 to cover the occasional page fault)
```

Note: in a container, `availableProcessors()` reflects the CPU quota (it is cgroup aware since JDK 10). So a pod with a 2-CPU limit reports 2, even on a 64-core node.

**IO-bound** (Brian Goetz's formula from *Java Concurrency in Practice*):

```
threads ≈ N_cpu × U_target × (1 + W / C)
```

Here `W/C` is the ratio of wait time to compute time. Take a task that computes for 5 ms and waits 45 ms on HTTP. On 8 cores at 80% target utilization, you get `8 × 0.8 × (1 + 9) = 64` threads.

**Little's law** is more direct when you know the SLO: `L = λ × W`. Say you need 400 tasks/s, and each one holds a thread for 150 ms. Then you need `400 × 0.15 = 60` threads in service. Add headroom for p99 latency, not just the mean.

Then check the **downstream ceiling**. Imagine 60 threads all calling a database through a HikariCP pool of 20 connections. Then 40 of them wait on the connection pool instead of doing work. The real limit is the smallest pool on the path.

## Choosing the queue

| Queue | Bounded | Behavior | Typical use |
|---|---|---|---|
| `ArrayBlockingQueue(n)` | yes | one lock, preallocated array | default choice for a bounded work queue |
| `LinkedBlockingQueue(n)` | if you give a capacity | two locks, one node allocated per task | high-throughput producer/consumer |
| `LinkedBlockingQueue()` | **no** | grows to `Integer.MAX_VALUE` | avoid it for request work |
| `SynchronousQueue` | zero capacity | direct handoff, forces thread growth | cached pools, "run now or reject" |
| `PriorityBlockingQueue` | no | ordered by priority | rarely; risk of starvation |

Queue size is a **latency** decision. A queue of 500, drained at 400 tasks/s, adds up to about 1.25 s of waiting before work even starts. If your SLO is 300 ms, a queue that deep just turns fast failures into slow failures.

## Saturation: rejection policies

| Policy | What happens | When to use |
|---|---|---|
| `AbortPolicy` (default) | throws `RejectedExecutionException` | request paths: map it to HTTP 503 / 429 and let clients retry |
| `CallerRunsPolicy` | the submitting thread runs the task | natural backpressure for internal producers (Kafka consumer, batch loop) |
| `DiscardPolicy` | drops the task silently | best-effort work only (metrics, cache warmups) |
| `DiscardOldestPolicy` | drops the oldest queued task, then retries | "latest value wins" streams |
| custom | log, count, enqueue somewhere else | when you need a metric and a decision |

Be careful with `CallerRunsPolicy` on a **Tomcat request thread**. The request thread now does the work inline. Under overload, you lose the protection the pool was supposed to give you. Use it where slowing down the producer is the goal.

## A production-grade configuration

```java
@Configuration
class ExecutorConfig {

    @Bean(destroyMethod = "") // lifecycle handled below
    ThreadPoolExecutor paymentIoExecutor(MeterRegistry registry) {
        int cores = Runtime.getRuntime().availableProcessors();
        var pool = new ThreadPoolExecutor(
                cores * 4,                       // core: sized from W/C measurements
                cores * 8,                       // max: used only when the queue is full
                30, TimeUnit.SECONDS,            // idle non-core threads retire
                new ArrayBlockingQueue<>(200),   // bounded: about 0.5 s of backlog at target rate
                Thread.ofPlatform().name("payment-io-", 0).factory(),
                (task, executor) -> {            // fail fast with a metric
                    registry.counter("executor.rejected", "pool", "payment-io").increment();
                    throw new RejectedExecutionException("payment-io saturated");
                });
        pool.prestartAllCoreThreads();
        // Micrometer exposes active threads, pool size, queued tasks, completed tasks
        ExecutorServiceMetrics.monitor(registry, pool, "payment-io");
        return pool;
    }
}
```

With Spring Boot, you can also configure the auto-configured `ThreadPoolTaskExecutor`. Use `spring.task.execution.pool.core-size`, `max-size`, `queue-capacity` (unbounded by default), and `spring.task.execution.shutdown.await-termination`. Always set `queue-capacity` yourself.

### Graceful shutdown

```java
void shutdown(ExecutorService pool) throws InterruptedException {
    pool.shutdown();                                         // stop accepting, finish queued work
    if (!pool.awaitTermination(20, TimeUnit.SECONDS)) {
        List<Runnable> dropped = pool.shutdownNow();         // interrupt running, return queued
        log.warn("forced shutdown, {} tasks dropped", dropped.size());
        pool.awaitTermination(5, TimeUnit.SECONDS);
    }
}
```

Since Java 19, `ExecutorService` is `AutoCloseable`. So `close()` does the `shutdown` and the wait for you.

## Bulkheads

Say you have one shared pool for all downstream calls. Then one slow dependency eats every thread and takes down features that have nothing to do with it. Give each dependency its own small pool (or a `Semaphore` or a Resilience4j bulkhead). That way, the failure stays contained.

```mermaid
flowchart LR
    R["Request threads"] --> P1["pool: payments (16)"] --> S1["Payment API"]
    R --> P2["pool: inventory (8)"] --> S2["Inventory API (slow!)"]
    R --> P3["pool: emails (4)"] --> S3["SMTP"]
```

When Inventory slows down, only its 8 threads and its queue fill up and start rejecting. Payments keep flowing.

## Virtual threads change the question

With Java 21, blocking IO no longer needs a large platform pool. Use `Executors.newVirtualThreadPerTaskExecutor()`, and limit **concurrency against the resource** instead of limiting threads.

```java
private final Semaphore inventoryPermits = new Semaphore(50);

Stock check(String sku) throws InterruptedException {
    if (!inventoryPermits.tryAcquire(100, TimeUnit.MILLISECONDS)) {
        throw new ServiceBusyException("inventory");          // same fail-fast idea as a full queue
    }
    try { return inventoryClient.stock(sku); }
    finally { inventoryPermits.release(); }
}
```

CPU-bound pools still matter. You should still size them to the cores.

## Production story

A notification service used `Executors.newFixedThreadPool(20)` to send webhooks. Then one customer's endpoint started timing out after 30 s. Now each task held a thread for 30 s. Throughput fell to under one task per second. Meanwhile, the unbounded queue grew by a few hundred tasks per second, and each task held a full payload. After about forty minutes, the pod died with `OutOfMemoryError`. Everything still in the queue was lost. The fix had four parts. A 3 s HTTP timeout. A bounded `ArrayBlockingQueue(1000)` with a rejection handler that writes overflow back to Kafka for retry. A per-customer `Semaphore`, so one tenant cannot hold more than 5 threads. And an alert when queue depth goes above 50%.

## Common follow-ups

- **Why not just set a huge pool?** Each thread costs memory and context switches. And you move the queue to the downstream, which is usually worse at handling it.
- **Core vs max: when does max matter?** Only with a bounded queue that fills up.
- **How do you pick the queue size?** From the latency budget times the drain rate. Not from "big enough to never reject".
- **What happens to exceptions in `execute` vs `submit`?** With `execute`, they reach the thread's uncaught exception handler. With `submit`, they are captured in the `Future`. So they vanish if no one calls `get()`.
- **How do you detect saturation early?** Watch the queue depth trend, the task wait time (from submit to start), an active count near max, and rejection counters.
- **`ForkJoinPool` vs `ThreadPoolExecutor`?** Fork/join is for recursive, CPU-bound divide-and-conquer with work stealing. TPE is for independent tasks.

## Pitfalls

- Using `newFixedThreadPool` or `newSingleThreadExecutor` with an unbounded queue in request paths.
- Using `newCachedThreadPool` under bursty load (it creates threads without limit).
- Sizing threads above the downstream connection pool size.
- Tasks that submit to the same bounded pool and then wait on it (thread starvation deadlock).
- Unnamed threads (`pool-7-thread-3`) that make dumps useless.
- No shutdown hook, so in-flight work is lost on deploy.
- `CallerRunsPolicy` on server request threads.
