---
title: Spring MVC vs WebFlux — when would you choose reactive?
topic: spring
kind: concept
difficulty: medium
tags: [webflux, reactive, mvc]
order: 60
spokenAnswer: >-
  Spring MVC is thread-per-request on a servlet container: simple, easy to debug, works with JDBC and JPA. WebFlux is
  non-blocking on Netty with a few event-loop threads and Reactor types, Mono and Flux. It shines when you have very high
  concurrency with lots of waiting on IO, streaming like server-sent events, or a gateway that fans out to many services,
  and when the whole stack is non-blocking, including R2DBC or reactive clients. The cost is complexity: harder debugging,
  stack traces, context propagation, and one blocking call on the event loop hurts everyone. Since Java 21, virtual
  threads with Spring MVC give most of the scalability benefits with simple blocking code, so today I'd default to MVC
  plus virtual threads and pick WebFlux for streaming or gateway-style workloads.
createdAt: 2026-12-13T00:00:00.000Z
---

| | Spring MVC | Spring WebFlux |
|---|---|---|
| Model | thread-per-request (blocking) | event loop (non-blocking) |
| Server | Tomcat/Jetty/Undertow | Netty (or servlet 3.1+) |
| Data access | JDBC/JPA | R2DBC, reactive Mongo/Redis |
| Debuggability | simple stack traces | needs `checkpoint()`, Hooks, BlockHound |
| Backpressure | n/a | built-in (Reactive Streams) |
| Best for | CRUD services, most business apps | gateways, streaming/SSE, massive fan-out |

## With Java 21
`spring.threads.virtual.enabled=true` → MVC handles thousands of concurrent blocking requests cheaply. Remaining reasons for WebFlux: streaming, backpressure, already-reactive ecosystem (Spring Cloud Gateway).

```java
// never do this on the event loop
Mono.fromCallable(() -> jdbcTemplate.query(...))
    .subscribeOn(Schedulers.boundedElastic());   // if you must wrap blocking code
```
