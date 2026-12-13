---
title: How do you compose async calls with CompletableFuture and handle timeouts and errors?
topic: concurrency
kind: concept
difficulty: medium
tags: [completablefuture, async]
order: 50
spokenAnswer: >-
  CompletableFuture lets me run tasks asynchronously and compose them: thenApply to transform, thenCompose to chain
  another async call, thenCombine or allOf to run things in parallel and join results. For errors I use exceptionally or
  handle to provide a fallback, and orTimeout or completeOnTimeout, from Java 9, to bound latency. The common mistakes are
  using the default common pool for blocking IO, so I always pass my own executor; calling join in the middle of a chain,
  which blocks; and forgetting that exceptions get wrapped in CompletionException. On Java 21, for a lot of fan-out cases
  I'd now just use virtual threads with plain blocking code, which is easier to read and debug.
createdAt: 2026-12-13T00:00:00.000Z
---

```java
Executor io = Executors.newVirtualThreadPerTaskExecutor();

CompletableFuture<User>  user   = supplyAsync(() -> users.get(id), io);
CompletableFuture<List<Order>> orders = supplyAsync(() -> ordersClient.list(id), io)
        .completeOnTimeout(List.of(), 300, MILLISECONDS)      // degrade gracefully
        .exceptionally(ex -> { log.warn("orders failed", ex); return List.of(); });

Profile p = user.thenCombine(orders, Profile::new)
                .orTimeout(1, SECONDS)
                .join();
```

| Method | Use |
|---|---|
| `thenApply` | sync transform |
| `thenCompose` | flatMap to another future |
| `thenCombine` / `allOf` / `anyOf` | parallel join |
| `exceptionally` / `handle` / `whenComplete` | errors, fallback, logging |
| `orTimeout` / `completeOnTimeout` | latency bounds |

**Pitfalls:** default `ForkJoinPool.commonPool()` for IO; `*Async` variants without executor; swallowed exceptions when nobody calls `join`/`get`; cancellation does not interrupt the running task.
