---
title: How do you size a database connection pool (HikariCP)? What happens when it's too small or too big?
topic: backend
kind: concept
difficulty: medium
tags: [hikaricp, database, performance, postgres, pgbouncer, virtual-threads, littles-law]
order: 40
spokenAnswer: >-
  It sounds backwards, but smaller pools are usually faster. A database can only run as many queries truly in
  parallel as it has CPU cores and IO capacity. So a huge pool just adds context switching, lock contention, and memory
  on the database side. The queue moves from my application, where it is cheap, into the database, where it is
  expensive. I start from two angles. From the database side, the HikariCP guideline is roughly cores times two plus
  effective disks. That gives the total useful concurrency for the whole cluster, which I then divide across
  instances. From the application side, Little's law says the connections you need equal throughput times average hold
  time. So a thousand queries per second at five milliseconds needs about five busy connections. Then I load test. And
  I always do the math for the worst case. If Postgres allows two hundred connections and I run twenty pods, each gets
  at most ten. During a rolling deploy, old and new pods overlap, so I leave headroom. A pool that is too small shows up
  as pending threads and connection timeouts. A pool that is too big shows up as a slow, overloaded database, or as too
  many connections errors. In practice, exhaustion usually comes from long transactions, remote calls inside
  Transactional, or leaks. It is rarely the pool size itself.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- The pool is a **concurrency limiter for the database**, not a throughput dial. Once the DB is saturated, more connections make every query slower.
- Size it from **both ends**. First, what the database can usefully run in parallel (across the whole cluster). Second, what each instance needs by Little's law. Take the smaller number, then load test.
- Use a **fixed-size pool** (`minimum-idle = maximum-pool-size`) and a **short connection timeout**. **Watch** the pending and acquire-time metrics.
- Pool exhaustion is usually a **symptom** (long transactions, slow queries, leaks, I/O inside `@Transactional`). It is rarely a sizing problem.

## Why more connections can be slower

Each connection is a worker on the server. In PostgreSQL, it is a whole **OS process** (a backend) with its own memory. That's a few MB at baseline, and more with `work_mem` for each sort or hash. So 1,000 connections means 1,000 processes fighting over, say, 16 cores. When active connections far outnumber cores:

- The OS time-slices them. You get cache thrash and context switches.
- More concurrent transactions mean more lock contention, longer lock waits, and more deadlocks.
- Postgres snapshot computation and some internal structures grow with the number of connections.
- The latency of *every* query goes up. So each connection is held longer, which needs more connections. That is a feedback loop.

Queueing in the application (threads waiting on Hikari) is cheap and fair. Queueing inside the database is expensive.

## Sizing from two angles

### 1. What the database can do (cluster-wide budget)

Here is HikariCP's well-known starting point:

```
connections ≈ (db_core_count × 2) + effective_spindle_count
```

For a 16-vCPU Postgres on SSDs, that comes to roughly 30 to 40 actively working connections for the **entire fleet**. It is a rule of thumb for active work, not a hard rule. But it reminds you that the number is small.

### 2. What one instance needs (Little's law)

```
L = λ × W
needed connections ≈ peak queries (or transactions) per second × average connection hold time
```

Here's an example. Say one instance handles 800 transactions/s at peak, and each holds a connection for 6 ms on average. 800 × 0.006 ≈ 4.8, so about 5 busy connections. With headroom for bursts, 8 to 10 is plenty. Now say the hold time is 200 ms, because someone calls a payment API inside the transaction. The same load then needs 160 connections. **Fix the hold time, not the pool.**

### 3. The fleet arithmetic

```
pool_size × max_replicas × deploy_overlap + admin/migration/monitoring reserve ≤ max_connections
```

Take `max_connections = 200`, with 10 reserved. The HPA max is 12 pods, and a rolling update uses `maxSurge: 25%` (so 15 pods for a short time). That gives 190 / 15 ≈ 12 per pod. If you forget the surge or the autoscaler max, the deploy itself causes `FATAL: sorry, too many clients already`.

```mermaid
flowchart LR
  subgraph App["Each pod"]
    T["Request threads or virtual threads"] -->|"getConnection"| H["HikariCP pool, size 10"]
  end
  H -->|"10 x 15 pods = 150"| B["PgBouncer, transaction mode"]
  B -->|"about 40 server connections"| PG[("Postgres, 16 cores")]
```

## How HikariCP behaves under the hood

- Connections live in a `ConcurrentBag`. A thread first checks its own thread-local list of recently used connections. Then it checks the shared list. Then it waits on a handoff queue. This is why Hikari is fast, and why it prefers a fixed pool.
- `getConnection()` blocks for up to **`connectionTimeout`** (default **30 s**). Then it throws `SQLTransientConnectionException: Connection is not available, request timed out after 30000ms`.
- **`maxLifetime`** (default 30 min) retires connections. Set it a bit **shorter** than any DB, proxy, or firewall idle timeout. Then the pool never hands out a connection the network has already killed.
- **`keepaliveTime`** pings idle connections, so NATs and load balancers don't drop them.
- **`leakDetectionThreshold`** logs a stack trace when a connection is held longer than the threshold. This is very useful for finding code that forgot to close a connection or kept a transaction open.
- Defaults: `maximumPoolSize = 10`, `minimumIdle = maximumPoolSize` (a fixed pool).

```yaml
spring:
  datasource:
    hikari:
      maximum-pool-size: 10          # per instance; check fleet arithmetic
      minimum-idle: 10               # fixed-size pool, no churn under bursts
      connection-timeout: 2000       # ms; fail fast and shed load instead of piling up for 30s
      max-lifetime: 1500000          # 25 min, below DB/proxy idle timeouts
      keepalive-time: 120000         # 2 min
      leak-detection-threshold: 20000
      pool-name: orders-db
```

## Observing it

Spring Boot Actuator + Micrometer expose Hikari metrics:

| Metric | What it tells you |
|---|---|
| `hikaricp_connections_active` | connections checked out right now |
| `hikaricp_connections_pending` | threads waiting for a connection; should be ~0 in steady state |
| `hikaricp_connections_acquire_seconds` | time to get a connection; watch the p99 |
| `hikaricp_connections_usage_seconds` | hold time, which is your `W` in Little's law |
| `hikaricp_connections_timeout_total` | requests that gave up |

On the DB side, look at `pg_stat_activity` grouped by `state` (`active` vs `idle in transaction`, which is a red flag). Also check wait events and CPU.

## Symptoms

| Too small (or hold time too long) | Too big |
|---|---|
| `pending > 0`, acquire time going up | DB CPU maxed out, long run queue |
| `SQLTransientConnectionException` timeouts | more lock waits and deadlocks |
| request latency spikes while the DB looks idle | `too many clients` during deploys or scale-out |
| thread pools fill up behind the pool | memory pressure on the DB server |

## Virtual threads change the picture

With Java 21 virtual threads (`spring.threads.virtual.enabled=true`), Tomcat no longer caps concurrency at 200 platform threads. Ten thousand concurrent requests can all reach `getConnection()`. The pool becomes the **real** back-pressure point, which is good. But you want a short `connection-timeout`, so requests fail fast instead of waiting 30 s in a queue. You may also want a semaphore or rate limiter in front. Do **not** raise the pool to match virtual-thread concurrency. Also, older JDBC drivers that used `synchronized` could pin carrier threads. JDK 24 (JEP 491) removed most pinning for `synchronized`, and recent drivers switched to `ReentrantLock`.

## A hidden deadlock: nested pool acquisition

Sometimes one request needs two connections at once. For example, `REQUIRES_NEW` inside an existing transaction, or a second DataSource call from a listener. If every thread holds one connection and waits for a second, the pool deadlocks until timeouts fire. HikariCP's guidance is pool size ≥ `threads × (connections_per_task − 1) + 1`. Better still, avoid needing two connections per request.

```java
@Service
class CheckoutService {
    // BAD: holds a DB connection for the whole remote call (often 100ms+)
    @Transactional
    public void checkoutBad(Cart cart) {
        Order o = orders.save(Order.from(cart));
        paymentClient.charge(o);            // remote I/O while holding a pooled connection
        o.markPaid();
    }

    // BETTER: short transactions around the I/O
    public void checkout(Cart cart) {
        Order o = tx.execute(s -> orders.save(Order.from(cart)));        // ~5ms
        PaymentResult r = paymentClient.charge(o);                       // no connection held
        tx.executeWithoutResult(s -> orders.markPaid(o.id(), r.ref()));  // ~5ms
    }
}
```

## Production story

An order service ran 8 pods with `maximum-pool-size: 50` "to be safe", against a Postgres with a 200-connection limit. Everything was fine until Black Friday, when it autoscaled to 20 pods. That's 1,000 possible connections. Postgres refused new ones. The pods that did connect saturated its 16 cores. Median query time went from 3 ms to 80 ms. So connections were held longer, and pending threads exploded. The fix had four parts. Pool size went down to 10. PgBouncer in transaction mode went in front of Postgres. A fraud-check HTTP call moved out of the transaction, which cut hold time from ~120 ms to ~8 ms. And an alert fired on `hikaricp_connections_pending > 0` for 1 minute. Peak throughput went *up*, with one-fifth of the connections.

## Common follow-ups

- **Why `minimum-idle = maximum-pool-size`?** Creating a connection (TCP + TLS + auth) takes tens of milliseconds. A fixed pool means you don't pay that cost during a spike.
- **When do you need PgBouncer?** When you have many instances or serverless functions, or when the sum of all pools is more than Postgres should run. Transaction mode multiplexes connections, but it breaks session state (session-level prepared statements, advisory locks, `SET`). Configure the driver to match.
- **Reader and writer pools?** Use separate pools for the primary and the replicas, each sized for its own server.
- **What about R2DBC?** Same principle. The `r2dbc-pool` `maxSize` is still limited by the database.
- **How do you find the leak?** Use `leak-detection-threshold`, then check for `idle in transaction` sessions in `pg_stat_activity`.

## Pitfalls

- Sizing per pod without multiplying by replicas, surge, and the autoscaler max.
- The default 30 s `connectionTimeout`, which turns a DB blip into a full thread-pool meltdown.
- Remote calls or long computations inside `@Transactional`. Also Open Session In View (`spring.jpa.open-in-view`, on by default), which holds connections for the whole request.
- A `maxLifetime` longer than a firewall or proxy idle timeout, which causes random "connection reset" errors.
- Raising the pool to fix latency that really comes from slow queries or lock waits.
- Leaving background jobs, migrations, and admin tools out of the connection budget.
