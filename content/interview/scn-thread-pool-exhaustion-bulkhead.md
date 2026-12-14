---
title: "Cascading latency: Service A calls B (healthy) and C (hanging). Endpoints that only use B start timing out. Why?"
topic: resilience
kind: concept
difficulty: hard
tags: [scenario, bulkhead, thread-pool, timeouts, virtual-threads, connection-pool, resilience4j, littles-law]
order: 40
spokenAnswer: >-
  Because the endpoints share resources, even though they call different dependencies. A has one pool of request
  threads. In Tomcat that is two hundred by default. And maybe it has one HTTP client connection pool. Calls to C hang.
  Each one holds a request thread until a long timeout, or forever if nobody set one. Little's law makes it clear.
  Concurrency equals arrival rate times time in the system. If C calls normally take fifty milliseconds and now take
  thirty seconds, the threads needed for that traffic go up six hundred times. Within seconds, all two hundred threads
  are parked, waiting on C. Requests that only need B can't even get a thread. So they queue and time out too. One bad
  dependency has taken down unrelated endpoints. The fix is the bulkhead pattern. I isolate resources per dependency: a
  semaphore or a small thread pool for C, and a separate connection pool. Then C can only use up its own compartment,
  and extra calls are rejected right away. Next, I set strict timeouts on every client: connect, pool acquire, and read.
  I size them from C's real latency. A circuit breaker that counts slow calls makes calls to C fail fast once it's
  clearly broken. And load shedding at the edge protects the rest. Virtual threads make threads cheap. But connections
  and downstream capacity still need bulkheads.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Failures spread through **shared, limited resources**: request threads, HTTP connection pools, database connections, CPU, and memory. A hanging dependency doesn't fail. It *holds* resources. Little's law says that holding time multiplied by arrival rate gives the number of resources tied up. So a dependency that goes from 50 ms to 30 s ties up 600 times as many threads. Once the shared pool is full, every endpoint suffers. Here are the four tools. **Bulkheads** split resources, so one dependency can only sink its own compartment. **Timeouts** cap the holding time. **Circuit breakers** stop calling a dependency that is clearly broken. And **load shedding** rejects early instead of queueing.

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

Here is a timeline with 100 req/s to `/reports` and 400 req/s to `/orders`:

| Time | Event |
|---|---|
| t0 | C starts hanging (a DB lock, a GC death spiral, a network blackhole) |
| t0 + 2 s | 200 `/reports` requests are in flight, all parked in socket reads to C |
| t0 + 2 s | The Tomcat pool is full; new connections wait in the accept queue (`accept-count`, default 100) |
| t0 + 3 s | The accept queue is full; `/orders` requests time out at the load balancer, even though B is fine |
| t0 + 30 s | The first C calls hit a 30 s read timeout; threads are freed and new `/reports` calls take them at once |

Little's law: in-flight = rate x latency. For `/reports`: 100 req/s x 30 s = 3,000 requests at the same time, against 200 threads. No pool size fixes that. Only limits on concurrency and latency do.

## Where the shared resources are

| Resource | Default (Spring Boot 3 / common libs) | How C uses it up |
|---|---|---|
| Tomcat worker threads | `server.tomcat.threads.max=200` | Requests parked on C |
| Tomcat accept queue | `server.tomcat.accept-count=100` | Fills up once the threads are gone |
| HTTP client connections | Apache HttpClient 5: 5 per route, 25 total | One pool shared across hosts, if the total is the limit |
| `@Async` / `CompletableFuture` default executor | The shared common pool | Blocking calls to C starve everyone |
| JDBC pool (HikariCP) | `maximumPoolSize=10` | Holding a DB connection while calling C |
| Memory | Heap | Queued requests and buffered responses |

That last JDBC row is a classic. A `@Transactional` method that calls C over HTTP holds a database connection for the whole hang. So the DB pool dies too, and with it every endpoint that uses the DB.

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
| Threads / concurrency | A Resilience4j `Bulkhead` (semaphore) or `ThreadPoolBulkhead` per dependency |
| HTTP connections | A separate `HttpClient`/connection manager per downstream, with its own limits |
| Database | Separate Hikari pools for OLTP and reporting; never hold a connection across remote calls |
| Deployment | Separate deployments or node pools for critical and batch traffic |
| Tenants | Concurrency limits per tenant, so one tenant can't starve the others |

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

Three timeouts matter. **Connect** covers the case where C's host is unreachable. **Pool acquire** covers the case where our own compartment is full. **Read/response** covers the case where C accepted the call but hangs. A missing read timeout is the most common cause of this incident. Many clients default to infinite.

## Semaphore vs thread-pool bulkhead

| Aspect | Semaphore `Bulkhead` | `ThreadPoolBulkhead` |
|---|---|---|
| Runs on | The caller's thread | A separate executor |
| Overhead | Very low | Thread hand-off, context propagation |
| Timeout of a blocking call | Needs client timeouts | The caller can stop waiting via `TimeLimiter`; the worker may keep running |
| With virtual threads | A natural fit | Mostly not needed |
| Use when | It's the default choice | You need async isolation from the caller's thread |

## What changes with virtual threads?

Turn on `spring.threads.virtual.enabled=true` (Spring Boot 3.2+ on Java 21). Now Tomcat runs each request on a virtual thread. So "all 200 threads are blocked" mostly goes away, because thousands of parked virtual threads are cheap. But the cascade just moves somewhere else:

- Unlimited concurrency to C now means thousands of open connections, or a used-up connection pool. Plus memory for every request in flight.
- C gets hit harder, which delays its recovery.
- Shared pools (JDBC, HTTP) are still limited. A virtual thread that holds a Hikari connection while it waits on C still starves the DB pool.
- On JDK 21 to 23, blocking inside `synchronized` can pin the carrier thread. JDK 24 (JEP 491) removed most of that pinning.

So the bulkhead becomes a **semaphore on concurrency** instead of a thread pool. But you still need it.

## Production story

An insurance quote API called a pricing engine and a legacy document service that made PDFs. The document service's database ran a long vacuum, and calls started to hang. The RestTemplate had no read timeout. Within 40 seconds, all Tomcat threads were stuck in socket reads. The quote endpoint never called the document service. Yet it returned 504s from the load balancer for 25 minutes, until the pods were restarted. Thread dumps (`jcmd <pid> Thread.print`) showed 200 threads in `SocketInputStream.socketRead0` under the document client. The fixes: timeouts on every client, a 15-permit bulkhead and a dedicated pool for documents, PDF generation made async (respond with a link, generate later), and a dashboard of in-flight calls per dependency.

## Common follow-ups

- **"How do you size a bulkhead?"** Use Little's law with C's healthy p99 and the expected peak rate, plus some headroom. For example, 50 req/s x 0.2 s = 10 at once, so 15 to 20 permits.
- **"Bulkhead vs rate limiter?"** A bulkhead limits concurrency (calls in flight). A rate limiter limits rate (calls per second). Hangs are a concurrency problem.
- **"How do you spot this in production?"** Thread dumps grouped by stack, Tomcat busy-thread gauges, and in-flight metrics per dependency (Resilience4j exports `available_concurrent_calls`).
- **"Where else do bulkheads apply?"** Kafka consumers (separate consumer groups for slow handlers), schedulers, and pools per tenant.

## Pitfalls

- Clients with no read timeout (still common with hand-built HTTP clients).
- One shared HTTP client for every downstream, with a global connection limit.
- Calling remote services inside `@Transactional`, which holds a DB connection.
- Bulkheads with a long `maxWaitDuration`. That just brings queueing back.
- Timeouts longer than the caller's own timeout. Work then goes on after nobody is waiting.
- Assuming virtual threads removed the need for isolation.
