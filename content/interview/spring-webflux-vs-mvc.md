---
title: Spring MVC vs WebFlux — when would you choose reactive?
topic: spring
kind: concept
difficulty: medium
tags: [webflux, reactive, mvc, virtual-threads, backpressure, netty]
order: 60
spokenAnswer: >-
  Spring MVC is the servlet model, one thread per request. While my code waits for the database or another service, the
  thread just blocks. That is simple to write, debug and profile, and it works with JDBC, JPA and every library. Its
  limit used to be threads, about two hundred by default on Tomcat, each with a megabyte or so of stack. WebFlux is
  non-blocking on Netty with a handful of event-loop threads, roughly one per core, and Reactor types Mono and Flux. A
  thread never waits; it registers a callback and moves on, so a few threads can juggle tens of thousands of concurrent
  connections, and Reactive Streams gives backpressure. The price is real: a different programming model, harder stack
  traces, context propagation for tracing and security, and one accidental blocking call on the event loop stalls
  everyone. It only pays off if the whole path is non-blocking, including R2DBC or reactive drivers. Since Java 21,
  virtual threads changed the default for me. With Spring Boot 3.2 and above I enable virtual threads and keep plain MVC
  and blocking code, and I get most of the concurrency benefit. I would still pick WebFlux for streaming like server-sent
  events or websockets, for gateways that fan out to many services, or where the ecosystem is already reactive, like
  Spring Cloud Gateway.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Both stacks solve the same problem, serving HTTP, with different **concurrency models**. MVC: a thread per request that blocks on I/O. WebFlux: a few event-loop threads that never block, with asynchronous composition through Reactor. Reactive used to be the only way to handle very high concurrency with I/O-bound workloads; since **Java 21 virtual threads**, MVC with blocking code scales comparably for most business services. Today the default is **MVC + virtual threads**, and WebFlux is a deliberate choice for **streaming, backpressure, high fan-out gateways, or an already reactive stack**.

## How each model uses threads

```mermaid
flowchart LR
    subgraph MVC["Spring MVC on Tomcat"]
        R1[request 1] --> T1["worker thread 1 (blocks on DB)"]
        R2[request 2] --> T2["worker thread 2 (blocks on HTTP)"]
        R3[request 201] --> Q["queue (pool of 200 exhausted)"]
    end
    subgraph WF["WebFlux on Netty"]
        A[10k connections] --> EL["event loops (about 1 per core)"]
        EL --> CB["non-blocking I/O, callbacks resume the pipeline"]
    end
```

**MVC (platform threads).** Tomcat's default `server.tomcat.threads.max` is 200. A request that spends 95% of its time waiting on I/O still occupies a thread, and each platform thread costs a reserved stack (typically up to 1 MB) plus kernel scheduling. Throughput ≈ threads ÷ latency (Little's law): 200 threads with 200 ms latency caps you near 1,000 requests per second, regardless of CPU.

**WebFlux.** Reactor Netty creates event-loop threads equal to the CPU count (minimum 4). A handler returns a `Mono`/`Flux` describing the pipeline; when a socket is ready, the event loop runs the next step. Nothing waits, so concurrency is bounded by memory and downstream capacity, not threads. **Backpressure** (Reactive Streams `request(n)`) lets a slow consumer limit how fast a producer emits, which matters for streams.

**MVC + virtual threads (Java 21+).** With `spring.threads.virtual.enabled=true` (Boot 3.2+), Tomcat runs each request on a virtual thread. When it blocks on a socket, the JVM unmounts it from its carrier thread, so blocking becomes cheap. You keep imperative code and thread-local-based libraries. JDK 24 (JEP 491) removed most pinning caused by `synchronized`; on JDK 21 some drivers still pinned carriers.

## The same endpoint three ways

```java
// 1. MVC, blocking, ideal with virtual threads
@RestController
class ProfileController {
    private final UserRepository users;          // JPA
    private final RestClient recommendations;

    ProfileController(UserRepository users, RestClient recommendations) {
        this.users = users;
        this.recommendations = recommendations;
    }

    @GetMapping("/profiles/{id}")
    ProfileDto get(@PathVariable long id) {
        User u = users.findById(id).orElseThrow();
        List<Item> recs = recommendations.get().uri("/recs/{id}", id)
                .retrieve().body(new ParameterizedTypeReference<>() {});
        return ProfileDto.of(u, recs);
    }
}
```

```java
// 2. WebFlux, fully non-blocking: R2DBC + WebClient, calls run concurrently
@RestController
class ReactiveProfileController {
    private final ReactiveUserRepository users;  // R2DBC
    private final WebClient recommendations;
    private final PriceFeed priceFeed;           // exposes Flux<Price> stream()

    ReactiveProfileController(ReactiveUserRepository users, WebClient recommendations,
                              PriceFeed priceFeed) {
        this.users = users;
        this.recommendations = recommendations;
        this.priceFeed = priceFeed;
    }

    @GetMapping("/profiles/{id}")
    Mono<ProfileDto> get(@PathVariable long id) {
        Mono<User> user = users.findById(id)
                .switchIfEmpty(Mono.error(new ResponseStatusException(HttpStatus.NOT_FOUND)));
        Mono<List<Item>> recs = recommendations.get().uri("/recs/{id}", id)
                .retrieve().bodyToFlux(Item.class).collectList()
                .timeout(Duration.ofMillis(300))
                .onErrorReturn(List.of());                       // degrade gracefully
        return Mono.zip(user, recs, ProfileDto::of);
    }

    @GetMapping(value = "/prices/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    Flux<Price> prices() {                                       // SSE: where reactive shines
        return priceFeed.stream().onBackpressureLatest();
    }
}
```

```java
// 3. Parallel fan-out on virtual threads (blocking style, concurrent calls)
ProfileDto get(long id) throws Exception {
    try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
        Future<User> user = exec.submit(() -> users.findById(id).orElseThrow());
        Future<List<Item>> recs = exec.submit(() -> fetchRecs(id));
        return ProfileDto.of(user.get(), recs.get());
    }
}
```

## Comparison

| | Spring MVC (platform threads) | Spring MVC + virtual threads | Spring WebFlux |
|---|---|---|---|
| Programming model | imperative | imperative | functional, `Mono`/`Flux` |
| Server | Tomcat/Jetty/Undertow | Tomcat/Jetty | Netty (or servlet containers) |
| Concurrency limit | thread pool (200) | memory, downstream limits | memory, downstream limits |
| Data access | JDBC/JPA | JDBC/JPA (watch pool size) | R2DBC, reactive Mongo/Redis/Cassandra |
| ThreadLocal (MDC, security, tx) | works | works | needs Reactor `Context` + context-propagation |
| Debugging | plain stack traces | plain stack traces | `checkpoint()`, `Hooks.onOperatorDebug`, BlockHound |
| Backpressure | no | no | yes |
| Streaming / SSE / WebSocket at scale | limited | OK | excellent |
| Learning curve | low | low | high |

Important nuance: virtual threads remove the **thread** bottleneck, not the **downstream** one. A Hikari pool of 20 connections still allows 20 concurrent queries; thousands of virtual threads will queue on it. Use semaphores or bulkheads to protect dependencies in both models.

## When I would choose WebFlux

1. **Streaming**: SSE, WebSockets, long-polling, streaming LLM tokens to thousands of clients.
2. **API gateway / BFF** with heavy fan-out and mostly proxying (Spring Cloud Gateway is built on WebFlux).
3. **Backpressure-sensitive pipelines**: consuming Kafka or other streams and writing to a slower sink.
4. **Already reactive ecosystem**: reactive drivers everywhere and a team fluent in Reactor.

And when I would not: CRUD services on JPA, teams new to reactive, heavy use of blocking libraries, or anything CPU-bound (reactive does not make CPU work faster).

## Rule zero of WebFlux: never block the event loop

```java
// BAD: blocks a Netty event loop; with 8 loops, 8 slow calls freeze the whole server
Mono<Report> r = Mono.just(jdbcTemplate.queryForObject(SQL, mapper));

// If you must call blocking code, offload it explicitly and lazily
Mono<Report> ok = Mono.fromCallable(() -> jdbcTemplate.queryForObject(SQL, mapper))
        .subscribeOn(Schedulers.boundedElastic());
```

Add BlockHound in tests to fail on blocking calls in non-blocking threads. Also remember: nothing happens until something subscribes, and `.block()` inside a reactive chain is a bug.

## Testing each stack

- **MVC**: `@WebMvcTest` with `MockMvc` (or `MockMvcTester` since Boot 3.4) for slices; `@SpringBootTest(webEnvironment = RANDOM_PORT)` with `RestClient` or `WebTestClient` for full tests.
- **WebFlux**: `@WebFluxTest` with `WebTestClient`; `StepVerifier` from `reactor-test` to assert emissions, errors and timing, including virtual time for `delay`/`timeout` operators so tests don't actually sleep.
- **Load tests** decide the argument: run Gatling or k6 against both prototypes with realistic downstream latency (for example a WireMock stub with 200 ms delay). Compare throughput, p99 and memory at the same CPU, not code elegance.

## Production story

A notification service was written in WebFlux "for scale" but used JPA through `Mono.fromCallable` without `subscribeOn`. Under a traffic spike, p99 latency jumped from 40 ms to 6 seconds while CPU sat at 20%. A thread dump showed all `reactor-http-nio` threads inside `SocketInputStream.read` from the JDBC driver. Short-term we offloaded to `boundedElastic`; longer term we rewrote the service as MVC with virtual threads, deleting about 30% of the code, and kept one WebFlux SSE endpoint in a separate small gateway service. Load tests showed equal throughput at the same CPU, and new team members could debug it.

## Common follow-ups

- **"Can I use WebClient in MVC?"** Yes, but in new code `RestClient` (Spring 6.1+) is the blocking-style equivalent; with virtual threads, blocking calls are fine.
- **"Is reactive faster?"** Not per request. It uses fewer threads under high concurrency; single-request latency is similar or slightly worse.
- **"How do you propagate trace IDs in WebFlux?"** Micrometer Tracing with `Hooks.enableAutomaticContextPropagation()` (Reactor 3.5.3+) bridges `ThreadLocal`s and the Reactor `Context`.
- **"Do virtual threads make WebFlux obsolete?"** For request/response services largely yes; for streams and backpressure, no.
- **"Can MVC return `Mono`?"** Yes, MVC adapts reactive return types via async servlet support, handy for incremental migration.

## Pitfalls

- Blocking calls (JDBC, `Thread.sleep`, file I/O, legacy SDKs) on event-loop threads.
- Mixing `spring-boot-starter-web` and `-webflux`: Boot picks MVC when both are present.
- Assuming virtual threads remove the need for connection-pool sizing and timeouts.
- Losing MDC, security context or transactions across operators.
- Choosing reactive for resume value rather than a workload that needs it.
