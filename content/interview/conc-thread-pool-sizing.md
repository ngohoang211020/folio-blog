---
title: How do you size and configure a ThreadPoolExecutor? What happens when it's saturated?
topic: concurrency
kind: concept
difficulty: medium
tags: [executor, thread-pool, backpressure, little-law, bulkhead]
order: 20
spokenAnswer: >-
  I start from the kind of work. For CPU-bound tasks the pool should be about the number of cores, because more threads
  just add context switches. For IO-bound tasks I use the rule of thumb cores times one plus wait time over compute
  time, or better, Little's law: the threads I need equal the target throughput times the time each task holds a thread.
  Then I validate with a load test, because the real ceiling is usually the downstream, like a connection pool of twenty.
  The part people get wrong is the execution order of ThreadPoolExecutor: it creates threads up to the core size, then
  queues, and only when the queue is full does it grow towards the max size, and when that's reached it calls the
  rejection handler. So with an unbounded LinkedBlockingQueue, which is what newFixedThreadPool uses, max size is never
  used and the queue can grow until the heap runs out, while latency silently explodes. In production I use a bounded
  queue, named threads, a deliberate rejection policy, either CallerRunsPolicy to push back on the producer or abort and
  return 503 fast, separate pools per dependency as bulkheads, and metrics on active count and queue depth. On Java 21,
  for blocking IO, virtual threads plus a semaphore often replace the whole sizing exercise.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A thread pool is a **queueing system**. Sizing it is a capacity-planning question (how many tasks must be in service at once?), and configuring it is a failure-mode question (what happens when demand exceeds that?). The senior answer is: size from the workload with Little's law, bound everything (threads and queue), choose the saturation behaviour deliberately, isolate dependencies, and observe queue depth.

## The execution algorithm (the classic trap)

`ThreadPoolExecutor.execute(task)` does this:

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

Consequences people miss:

- New threads beyond core are created **only when the queue is full**. Many people expect the opposite (grow first, then queue).
- With an **unbounded queue**, `offer` never fails, so `maximumPoolSize` is dead configuration and rejection never happens. `Executors.newFixedThreadPool(n)` and `newSingleThreadExecutor()` use an unbounded `LinkedBlockingQueue`.
- `Executors.newCachedThreadPool()` is the opposite extreme: a `SynchronousQueue` (no capacity) and max `Integer.MAX_VALUE`, so a burst creates thousands of threads.
- A thread is created even if other core threads are idle, until `corePoolSize` is reached. `prestartAllCoreThreads()` warms them up.
- Non-core threads die after `keepAliveTime` idle; core threads too if `allowCoreThreadTimeOut(true)`.

## Sizing: the math

**CPU-bound** (parsing, compression, crypto, in-memory computation):

```
threads ≈ N_cpu            (sometimes N_cpu + 1 to cover the occasional page fault)
```

Note that in a container `availableProcessors()` reflects the CPU quota (cgroup aware since JDK 10), so a pod with a 2-CPU limit reports 2 even on a 64-core node.

**IO-bound** (Brian Goetz's formula from *Java Concurrency in Practice*):

```
threads ≈ N_cpu × U_target × (1 + W / C)
```

where `W/C` is the ratio of wait time to compute time. A task that computes 5 ms and waits 45 ms on HTTP on 8 cores at 80% target utilization: `8 × 0.8 × (1 + 9) = 64` threads.

**Little's law** is more direct when you know the SLO: `L = λ × W`. To sustain 400 tasks/s where each holds a thread for 150 ms you need `400 × 0.15 = 60` threads in service. Add headroom for p99 latency, not just the mean.

Then check the **downstream ceiling**: 60 threads all calling a database through a HikariCP pool of 20 connections means 40 of them are waiting on the connection pool, not doing work. The effective limit is the smallest pool on the path.

## Choosing the queue

| Queue | Bounded | Behaviour | Typical use |
|---|---|---|---|
| `ArrayBlockingQueue(n)` | yes | single lock, preallocated array | default choice for a bounded work queue |
| `LinkedBlockingQueue(n)` | if capacity given | two locks, nodes allocated per task | high-throughput producer/consumer |
| `LinkedBlockingQueue()` | **no** | grows to `Integer.MAX_VALUE` | avoid for request work |
| `SynchronousQueue` | zero capacity | direct handoff, forces thread growth | cached pools, "run now or reject" |
| `PriorityBlockingQueue` | no | ordered by priority | rarely; starvation risk |

Queue size is a **latency** decision: a queue of 500 drained at 400 tasks/s adds up to about 1.25 s of waiting before work even starts. If your SLO is 300 ms, a queue that deep just converts fast failures into slow failures.

## Saturation: rejection policies

| Policy | What happens | When to use |
|---|---|---|
| `AbortPolicy` (default) | throws `RejectedExecutionException` | request paths: map to HTTP 503 / 429 and let clients retry |
| `CallerRunsPolicy` | submitting thread runs the task | natural backpressure for internal producers (Kafka consumer, batch loop) |
| `DiscardPolicy` | silently drops | best-effort only (metrics, cache warmups) |
| `DiscardOldestPolicy` | drops the oldest queued task, retries | "latest value wins" streams |
| custom | log, count, enqueue elsewhere | when you need a metric and a decision |

`CallerRunsPolicy` on a **Tomcat request thread** is dangerous: the request thread now does the work inline, and under overload you lose the protection the pool was supposed to provide. Use it where slowing the producer is the goal.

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

With Spring Boot you can also configure the auto-configured `ThreadPoolTaskExecutor` via `spring.task.execution.pool.core-size`, `max-size`, `queue-capacity` (unbounded by default) and `spring.task.execution.shutdown.await-termination`. Set `queue-capacity` explicitly.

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

Since Java 19, `ExecutorService` is `AutoCloseable`; `close()` does the `shutdown` plus wait for you.

## Bulkheads

One shared pool for all downstream calls means one slow dependency consumes every thread and takes down unrelated features. Give each dependency its own small pool (or a `Semaphore` / Resilience4j bulkhead) so failure is contained.

```mermaid
flowchart LR
    R["Request threads"] --> P1["pool: payments (16)"] --> S1["Payment API"]
    R --> P2["pool: inventory (8)"] --> S2["Inventory API (slow!)"]
    R --> P3["pool: emails (4)"] --> S3["SMTP"]
```

When Inventory slows down, only its 8 threads and its queue fill up and start rejecting; payments keep flowing.

## Virtual threads change the question

With Java 21, blocking IO no longer needs a large platform pool: use `Executors.newVirtualThreadPerTaskExecutor()` and limit **concurrency against the resource** instead of threads.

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

CPU-bound pools still matter and should still be sized to cores.

## Production story

A notification service used `Executors.newFixedThreadPool(20)` to send webhooks. A customer's endpoint started timing out after 30 s. Each task now held a thread for 30 s, throughput fell to under one task per second, and the unbounded queue grew by a few hundred tasks per second, each holding a full payload. After about forty minutes the pod died with `OutOfMemoryError`, losing everything still queued. The fix: a 3 s HTTP timeout, a bounded `ArrayBlockingQueue(1000)` with a rejection handler that writes overflow back to Kafka for retry, a per-customer `Semaphore` so one tenant cannot hold more than 5 threads, and an alert on queue depth above 50%.

## Common follow-ups

- **Why not just set a huge pool?** Memory per thread, context switching, and you move the queue to the downstream, which is usually worse at handling it.
- **Core vs max: when does max matter?** Only with a bounded queue that fills.
- **How do you pick the queue size?** From latency budget times drain rate, not from "big enough to never reject".
- **What happens to exceptions in `execute` vs `submit`?** `execute` lets them reach the thread's uncaught exception handler; `submit` captures them in the `Future`, so they vanish if no one calls `get()`.
- **How do you detect saturation early?** Queue depth trend, task wait time (time from submit to start), active count near max, and rejection counters.
- **`ForkJoinPool` vs `ThreadPoolExecutor`?** Fork/join is for recursive CPU-bound divide-and-conquer with work stealing; TPE is for independent tasks.

## Pitfalls

- `newFixedThreadPool` / `newSingleThreadExecutor` with an unbounded queue in request paths.
- `newCachedThreadPool` under bursty load (unbounded thread creation).
- Sizing threads above the downstream connection pool size.
- Tasks that submit to and then wait on the same bounded pool (thread starvation deadlock).
- Unnamed threads (`pool-7-thread-3`) that make dumps useless.
- No shutdown hook, so in-flight work is lost on deploy.
- `CallerRunsPolicy` on server request threads.
