---
title: Spring MVC vs WebFlux — when would you choose reactive?
topic: spring
kind: concept
difficulty: medium
tags: [webflux, reactive, mvc, virtual-threads, backpressure, netty]
order: 60
spokenAnswer: >-
  Spring MVC is the servlet model, with one thread per request. While my code waits for the database or another
  service, the thread just blocks. That is simple to write, debug and profile. And it works with JDBC, JPA and every
  library. Its limit used to be threads. Tomcat has about two hundred by default, each with a megabyte or so of stack.
  WebFlux is non blocking. It runs on Netty with a handful of event loop threads, roughly one per core, and uses the
  Reactor types Mono and Flux. A thread never waits. It registers a callback and moves on. So a few threads can handle
  tens of thousands of concurrent connections. And Reactive Streams gives you backpressure. The price is real. It is a
  different programming model, stack traces are harder, and you need context propagation for tracing and security. One
  accidental blocking call on the event loop stalls everyone. It only pays off if the whole path is non blocking,
  including R2DBC or reactive drivers. Since Java 21, virtual threads changed my default. With Spring Boot 3.2 and
  above, I turn on virtual threads and keep plain MVC and blocking code. I get most of the concurrency benefit. I
  would still pick WebFlux for streaming, like server sent events or websockets. Also for gateways that fan out to
  many services, or where the ecosystem is already reactive, like Spring Cloud Gateway.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Both stacks solve the same problem, serving HTTP. They use different **concurrency models**. MVC uses a thread per request, and that thread blocks on I/O. WebFlux uses a few event-loop threads that never block, and composes work asynchronously through Reactor. Reactive used to be the only way to handle very high concurrency with I/O-bound workloads. Since **Java 21 virtual threads**, MVC with blocking code scales about as well for most business services. So today the default is **MVC + virtual threads**. WebFlux is a deliberate choice for **streaming, backpressure, gateways with high fan-out, or a stack that is already reactive**.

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

**MVC (platform threads).** Tomcat's default `server.tomcat.threads.max` is 200. A request may spend 95% of its time waiting on I/O, but it still holds a thread. Each platform thread costs a reserved stack (typically up to 1 MB) plus kernel scheduling. Throughput ≈ threads ÷ latency (Little's law). So 200 threads with 200 ms latency cap you near 1,000 requests per second, no matter how much CPU you have.

**WebFlux.** Reactor Netty creates as many event-loop threads as there are CPUs (minimum 4). A handler returns a `Mono`/`Flux` that describes the pipeline. When a socket is ready, the event loop runs the next step. Nothing waits. So memory and downstream capacity limit concurrency, not threads. **Backpressure** (Reactive Streams `request(n)`) lets a slow consumer limit how fast a producer emits. That matters for streams.

**MVC + virtual threads (Java 21+).** With `spring.threads.virtual.enabled=true` (Boot 3.2+), Tomcat runs each request on a virtual thread. When it blocks on a socket, the JVM unmounts it from its carrier thread. So blocking becomes cheap. You keep imperative code and libraries based on thread-locals. JDK 24 (JEP 491) removed most pinning caused by `synchronized`. On JDK 21, some drivers still pinned carriers.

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
| Data access | JDBC/JPA | JDBC/JPA (watch the pool size) | R2DBC, reactive Mongo/Redis/Cassandra |
| ThreadLocal (MDC, security, tx) | works | works | needs Reactor `Context` + context-propagation |
| Debugging | plain stack traces | plain stack traces | `checkpoint()`, `Hooks.onOperatorDebug`, BlockHound |
| Backpressure | no | no | yes |
| Streaming / SSE / WebSocket at scale | limited | OK | excellent |
| Learning curve | low | low | high |

One important detail: virtual threads remove the **thread** bottleneck, not the **downstream** one. A Hikari pool of 20 connections still allows only 20 concurrent queries. Thousands of virtual threads will queue on it. Use semaphores or bulkheads to protect your dependencies in both models.

## When I would choose WebFlux

1. **Streaming**: SSE, WebSockets, long-polling, or streaming LLM tokens to thousands of clients.
2. **API gateway / BFF** with heavy fan-out that mostly proxies (Spring Cloud Gateway is built on WebFlux).
3. **Pipelines that need backpressure**: consuming Kafka or other streams and writing to a slower sink.
4. **An ecosystem that is already reactive**: reactive drivers everywhere, and a team that knows Reactor well.

And when I would not: CRUD services on JPA, teams new to reactive, heavy use of blocking libraries, or anything CPU-bound. Reactive does not make CPU work faster.

## Rule zero of WebFlux: never block the event loop

```java
// BAD: blocks a Netty event loop; with 8 loops, 8 slow calls freeze the whole server
Mono<Report> r = Mono.just(jdbcTemplate.queryForObject(SQL, mapper));

// If you must call blocking code, offload it explicitly and lazily
Mono<Report> ok = Mono.fromCallable(() -> jdbcTemplate.queryForObject(SQL, mapper))
        .subscribeOn(Schedulers.boundedElastic());
```

Add BlockHound in tests. It fails the test when blocking calls run on non-blocking threads. Also remember two things. Nothing happens until something subscribes. And `.block()` inside a reactive chain is a bug.

## Testing each stack

- **MVC**: use `@WebMvcTest` with `MockMvc` (or `MockMvcTester` since Boot 3.4) for slices. Use `@SpringBootTest(webEnvironment = RANDOM_PORT)` with `RestClient` or `WebTestClient` for full tests.
- **WebFlux**: use `@WebFluxTest` with `WebTestClient`. Use `StepVerifier` from `reactor-test` to assert emissions, errors and timing. It includes virtual time for `delay`/`timeout` operators, so tests don't really sleep.
- **Load tests** settle the argument. Run Gatling or k6 against both prototypes with realistic downstream latency (for example, a WireMock stub with a 200 ms delay). Compare throughput, p99 and memory at the same CPU, not how elegant the code looks.

## Production story

A notification service was written in WebFlux "for scale". But it used JPA through `Mono.fromCallable` without `subscribeOn`. During a traffic spike, p99 latency jumped from 40 ms to 6 seconds, while CPU sat at 20%. A thread dump showed all `reactor-http-nio` threads inside `SocketInputStream.read` from the JDBC driver. In the short term, we offloaded the calls to `boundedElastic`. Later, we rewrote the service as MVC with virtual threads and deleted about 30% of the code. We kept one WebFlux SSE endpoint in a separate small gateway service. Load tests showed the same throughput at the same CPU. And new team members could debug it.

## Common follow-ups

- **"Can I use WebClient in MVC?"** Yes. But in new code, `RestClient` (Spring 6.1+) is the blocking-style equivalent. With virtual threads, blocking calls are fine.
- **"Is reactive faster?"** Not per request. It uses fewer threads under high concurrency. Latency for a single request is similar or slightly worse.
- **"How do you propagate trace IDs in WebFlux?"** Micrometer Tracing with `Hooks.enableAutomaticContextPropagation()` (Reactor 3.5.3+). It bridges `ThreadLocal`s and the Reactor `Context`.
- **"Do virtual threads make WebFlux obsolete?"** For request/response services, mostly yes. For streams and backpressure, no.
- **"Can MVC return `Mono`?"** Yes. MVC adapts reactive return types through async servlet support. This is handy for a step-by-step migration.

## Pitfalls

- Blocking calls (JDBC, `Thread.sleep`, file I/O, legacy SDKs) on event-loop threads.
- Mixing `spring-boot-starter-web` and `-webflux`. Boot picks MVC when both are present.
- Assuming virtual threads remove the need for connection-pool sizing and timeouts.
- Losing MDC, security context or transactions across operators.
- Choosing reactive because it looks good on a resume, not because the workload needs it.
