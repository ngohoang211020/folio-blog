---
title: When would you avoid Java Streams or parallel streams?
topic: core-java
kind: concept
difficulty: medium
tags: [streams, performance, functional]
order: 50
spokenAnswer: >-
  Streams are great for readable, declarative transformations, but I avoid them in very hot loops where boxing and
  lambda overhead matter, when I need checked exceptions or early exits with complex state, and when a simple for
  loop is clearer. Parallel streams I use rarely: they run on the shared common ForkJoinPool, so one blocking task
  can starve the whole application, and they only pay off for large, CPU-bound, easily splittable data like arrays,
  with no shared mutable state. For IO-bound work I prefer an explicit executor or virtual threads. Also streams are
  lazy and single-use, and side effects inside map or peek are a code smell.
createdAt: 2026-12-13T00:00:00.000Z
---

## Where streams shine
Filtering/mapping/grouping collections: `collect(groupingBy(..., counting()))`, `toMap` with merge function, `flatMap` over nested data.

## Pitfalls

| Pitfall | Fix |
|---|---|
| Boxing in numeric pipelines | `IntStream`, `mapToLong`, `sum()` |
| `toMap` throws on duplicate keys | Provide a merge function |
| Side effects in `map`/`peek` | Keep pipelines pure; use `forEach` at the end only |
| Reusing a stream | Streams are single-use → `IllegalStateException` |
| Parallel + blocking IO | Uses `ForkJoinPool.commonPool()` (cores − 1) → starves other code |
| Parallel on `LinkedList` / `Stream.iterate` | Poor splitting → slower than sequential |
| Ordered ops (`limit`, `findFirst`) in parallel | Expensive; use `unordered()` / `findAny` |

```java
// IO fan-out: don't use parallelStream — use virtual threads (Java 21)
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    List<Future<Price>> fs = ids.stream().map(id -> exec.submit(() -> client.price(id))).toList();
    for (var f : fs) prices.add(f.get());
}
```

**Rule of thumb:** measure with JMH before claiming a parallel stream is faster.
