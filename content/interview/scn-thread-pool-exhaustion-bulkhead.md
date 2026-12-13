---
title: "Cascading latency: Service A calls B (healthy) and C (hanging). Endpoints that only use B start timing out. Why?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, bulkhead, thread-pool, timeouts, virtual-threads, connection-pool, resilience4j, littles-law]
order: 40
spokenAnswer: >-
  Because the endpoints share resources even though they call different dependencies. A has one pool of request
  threads, Tomcat's two hundred by default, and maybe one HTTP client connection pool. Calls to C hang, and each one
  holds a request thread until a long timeout, or forever if nobody set one. Little's law makes it obvious: concurrency
  equals arrival rate times time in the system, so if C calls normally take fifty milliseconds and now take thirty
  seconds, the threads needed for that traffic go up six hundred times. Within seconds all two hundred threads are
  parked waiting on C, and requests that only need B can't even get a thread, so they queue and time out too. One bad
  dependency has taken down unrelated endpoints. The fix is the bulkhead pattern. I isolate resources per dependency,
  a semaphore or small thread pool for C and a separate connection pool, so C can only exhaust its own compartment and
  excess calls are rejected immediately. Then strict timeouts on every client, connect, pool acquire and read, sized from
  C's real latency. A circuit breaker that counts slow calls makes calls to C fail fast once it's clearly broken, and
  load shedding at the edge protects the rest. Virtual threads make threads cheap, but connections and downstream
  capacity still need bulkheads.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Failures spread through **shared, finite resources**: request threads, HTTP connection pools, database connections, CPU, memory. A hanging dependency doesn't fail; it *holds* resources. By Little's law, holding time multiplied by arrival rate determines how many resources are tied up, so a dependency that goes from 50 ms to 30 s ties up 600 times as many threads. Once the shared pool is full, every endpoint suffers. **Bulkheads** partition resources so one dependency can only sink its own compartment; **timeouts** cap holding time; **circuit breakers** stop calling a dependency that is clearly broken; **load shedding** rejects early instead of queueing.

## How the cascade unfolds

```mermaid
flowchart LR
  subgraph A["Service A: Tomcat pool, 200 threads"]
    E1["/orders (uses B)"]
    E2["/reports (uses C)"]
  end
  E1 --> P(("shared pool"))
  E2 --> P
  P --> B["B: healthy, 20 ms"]
  P --> C["C: hanging"]
```

Timeline with 100 req/s to `/reports` and 400 req/s to `/orders`:

| Time | Event |
|---|---|
| t0 | C starts hanging (DB lock, GC death spiral, network blackhole) |
| t0 + 2 s | 200 `/reports` requests in flight, all parked in socket reads to C |
| t0 + 2 s | Tomcat pool is full; new connections wait in the accept queue (`accept-count`, default 100) |
| t0 + 3 s | Accept queue full; `/orders` requests time out at the load balancer, though B is fine |
| t0 + 30 s | First C calls hit a 30 s read timeout, threads freed, immediately consumed by new `/reports` calls |

Little's law: in-flight = rate x latency. `/reports`: 100 req/s x 30 s = 3,000 concurrent requests wanted, against 200 threads. No pool size fixes that; only bounding concurrency and latency does.

## Where the shared resources are

| Resource | Default (Spring Boot 3 / common libs) | How C exhausts it |
|---|---|---|
| Tomcat worker threads | `server.tomcat.threads.max=200` | Requests parked on C |
| Tomcat accept queue | `server.tomcat.accept-count=100` | Fills once threads are gone |
| HTTP client connections | Apache HttpClient 5: 5 per route, 25 total | Shared pool across hosts if total is the limit |
| `@Async` / `CompletableFuture` default executor | Shared common pool | Blocking calls to C starve everyone |
| JDBC pool (HikariCP) | `maximumPoolSize=10` | Holding a DB connection while calling C |
| Memory | Heap | Queued requests and buffered responses |

That last JDBC row is a classic: a `@Transactional` method that calls C over HTTP holds a database connection for the whole hang, so the DB pool, and therefore every DB-backed endpoint, dies too.

## Fix: compartments

```mermaid
flowchart LR
  subgraph A2["Service A with bulkheads"]
    E3["/orders"] --> BB["B compartment: 100 permits, own conn pool"]
    E4["/reports"] --> CB["C compartment: 20 permits, fail fast"]
  end
  BB --> B2["B"]
  CB --> C2["C (hanging)"]
```

| Resource | Bulkhead technique |
|---|---|
| Threads / concurrency | Resilience4j `Bulkhead` (semaphore) or `ThreadPoolBulkhead` per dependency |
| HTTP connections | Separate `HttpClient`/connection manager per downstream with its own limits |
| Database | Separate Hikari pools for OLTP and reporting; never hold a connection across remote calls |
| Deployment | Separate deployments or node pools for critical vs batch traffic |
| Tenants | Per-tenant concurrency limits so one tenant can't starve others |

### Resilience4j configuration

```yaml
resilience4j:
  bulkhead:
    instances:
      serviceC:
        maxConcurrentCalls: 20      # C can never hold more than 20 request threads
        maxWaitDuration: 0          # reject immediately when full (no hidden queue)
  timelimiter:
    instances:
      serviceC:
        timeoutDuration: 800ms      # about p99 of C x 1.5
  circuitbreaker:
    instances:
      serviceC:
        slowCallDurationThreshold: 500ms
        slowCallRateThreshold: 50   # hanging counts as failure
        failureRateThreshold: 50
        waitDurationInOpenState: 15s
        permittedNumberOfCallsInHalfOpenState: 3
```

```java
@Service
@RequiredArgsConstructor
public class ReportService {
    private final RestClient cClient;   // dedicated client and pool for C

    @Bulkhead(name = "serviceC", fallbackMethod = "reportUnavailable")
    @CircuitBreaker(name = "serviceC", fallbackMethod = "reportUnavailable")
    public Report fetch(long id) {
        return cClient.get().uri("/reports/{id}", id).retrieve().body(Report.class);
    }

    private Report reportUnavailable(long id, Throwable t) {
        // BulkheadFullException, CallNotPermittedException, timeouts all land here
        return Report.unavailable(id);
    }
}
```

### Dedicated client with hard timeouts

```java
@Bean
RestClient cClient(RestClient.Builder builder) {
    var cm = PoolingHttpClientConnectionManagerBuilder.create()
            .setMaxConnTotal(20).setMaxConnPerRoute(20)          // matches the bulkhead
            .setDefaultConnectionConfig(ConnectionConfig.custom()
                    .setConnectTimeout(Timeout.ofMilliseconds(200))
                    .setSocketTimeout(Timeout.ofMilliseconds(800))
                    .build())
            .build();
    var http = HttpClients.custom().setConnectionManager(cm)
            .setDefaultRequestConfig(RequestConfig.custom()
                    .setConnectionRequestTimeout(Timeout.ofMilliseconds(50))   // pool acquire
                    .setResponseTimeout(Timeout.ofMilliseconds(800))
                    .build())
            .build();
    return builder.baseUrl("http://service-c")
            .requestFactory(new HttpComponentsClientHttpRequestFactory(http))
            .build();
}
```

Three timeouts matter: **connect** (C's host is unreachable), **pool acquire** (our own compartment is full), and **read/response** (C accepted but hangs). A missing read timeout is the single most common cause of this incident; many clients default to infinite.

## Semaphore vs thread-pool bulkhead

| Aspect | Semaphore `Bulkhead` | `ThreadPoolBulkhead` |
|---|---|---|
| Runs on | Caller's thread | Separate executor |
| Overhead | Very low | Thread hand-off, context propagation |
| Timeout of blocking call | Needs client timeouts | Caller can stop waiting via `TimeLimiter`, worker may keep running |
| With virtual threads | Natural fit | Mostly unnecessary |
| Use when | Default choice | Need async isolation from caller thread |

## What changes with virtual threads?

With `spring.threads.virtual.enabled=true` (Spring Boot 3.2+ on Java 21), Tomcat runs each request on a virtual thread, so "all 200 threads are blocked" largely disappears: thousands of parked virtual threads are cheap. But the cascade just moves:

- Unbounded concurrency to C now means thousands of open connections or an exhausted connection pool, plus memory for every in-flight request.
- C gets hammered harder, which delays its recovery.
- Shared pools (JDBC, HTTP) are still finite; a virtual thread holding a Hikari connection while waiting on C still starves the DB pool.
- On JDK 21 to 23, blocking inside `synchronized` can pin the carrier thread; JDK 24 (JEP 491) removed most of that pinning.

So the bulkhead becomes a **semaphore on concurrency** rather than a thread pool, but you still need it.

## Production story

An insurance quote API called a pricing engine and a legacy document service that generated PDFs. The document service's database ran a long vacuum, and calls started hanging. The RestTemplate had no read timeout. Within 40 seconds all Tomcat threads were stuck in socket reads; the quote endpoint, which never called the document service, returned 504s from the load balancer for 25 minutes, until pods were restarted. Thread dumps (`jcmd <pid> Thread.print`) showed 200 threads in `SocketInputStream.socketRead0` under the document client. Fixes: timeouts on every client, a 15-permit bulkhead and a dedicated pool for documents, PDF generation made asynchronous (respond with a link, generate later), and a dashboard of in-flight calls per dependency.

## Common follow-ups

- **"How do you size a bulkhead?"** Little's law with C's healthy p99 and expected peak rate, plus headroom: 50 req/s x 0.2 s = 10 concurrent, so 15 to 20 permits.
- **"Bulkhead vs rate limiter?"** A bulkhead limits concurrency (in-flight), a rate limiter limits rate (per second). Hangs are a concurrency problem.
- **"How do you spot this in production?"** Thread dumps grouped by stack, Tomcat busy-thread gauges, per-dependency in-flight metrics (Resilience4j exports `available_concurrent_calls`).
- **"Where else do bulkheads apply?"** Kafka consumers (separate consumer groups for slow handlers), schedulers, per-tenant pools.

## Pitfalls

- Clients with no read timeout (still common with hand-built HTTP clients).
- One shared HTTP client for every downstream with a global connection limit.
- Calling remote services inside `@Transactional`, holding a DB connection.
- Bulkheads with a long `maxWaitDuration`, which just reintroduces queueing.
- Timeouts longer than the caller's own timeout, so work continues after nobody is waiting.
- Assuming virtual threads removed the need for isolation.
