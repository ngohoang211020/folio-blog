---
title: How do you size a database connection pool (HikariCP)? What happens when it's too small or too big?
topic: backend
kind: concept
difficulty: medium
tags: [hikaricp, database, performance, postgres, pgbouncer, virtual-threads, littles-law]
order: 40
spokenAnswer: >-
  Counterintuitively, smaller pools are usually faster. A database can only execute as many queries truly in parallel as
  it has CPU cores and IO capacity, so a huge pool just adds context switching, lock contention and memory on the
  database side, and the queue moves from my application, where it is cheap, into the database, where it is expensive. I
  start from two angles. From the database side, the HikariCP guideline of roughly cores times two plus effective disks
  gives the total useful concurrency for the whole cluster, which I then divide across instances. From the application
  side, Little's law says connections needed equals throughput times average hold time, so a thousand queries per
  second at five milliseconds needs about five busy connections. Then I load test. And I always do the arithmetic for
  the worst case. If Postgres allows two hundred connections and I run twenty pods, each gets at most ten, and during a
  rolling deploy old and new pods overlap, so I leave headroom. Too small shows up as pending threads and connection
  timeouts. Too big shows up as a slow, overloaded database or too many connections errors. In practice, exhaustion is
  usually caused by long transactions, remote calls inside Transactional, or leaks, not by the pool size itself.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- The pool is a **concurrency limiter for the database**, not a throughput dial. Past the point where the DB is saturated, more connections make every query slower.
- Size from **both ends**: what the database can usefully run in parallel (cluster-wide), and what each instance needs by Little's law. Take the smaller, then load test.
- Use a **fixed-size pool** (`minimum-idle = maximum-pool-size`), a **short connection timeout**, and **observe** pending/acquire-time metrics.
- Pool exhaustion is usually a **symptom** (long transactions, slow queries, leaks, I/O inside `@Transactional`), not a sizing problem.

## Why more connections can be slower

Each connection is a server-side worker. In PostgreSQL it is a whole **OS process** (backend) with its own memory (a few MB baseline, more with `work_mem` per sort/hash), so 1,000 connections means 1,000 processes competing for, say, 16 cores. When active connections greatly exceed cores:

- The OS time-slices them: cache thrash and context switches.
- More concurrent transactions mean more lock contention, longer lock waits and more deadlocks.
- Postgres snapshot computation and some internal structures scale with the number of connections.
- Latency of *every* query rises, so each connection is held longer, which needs more connections: a feedback loop.

Queueing in the application (threads waiting on Hikari) is cheap and fair. Queueing inside the database is expensive.

## Sizing from two angles

### 1. What the database can do (cluster-wide budget)

HikariCP's well-known starting point:

```
connections ≈ (db_core_count × 2) + effective_spindle_count
```

For a 16-vCPU Postgres on SSDs, that is in the ballpark of 30–40 actively working connections for the **entire fleet**. It is a heuristic for active work, not a hard rule, but it reminds you the number is small.

### 2. What one instance needs (Little's law)

```
L = λ × W
needed connections ≈ peak queries (or transactions) per second × average connection hold time
```

Example: 800 transactions/s per instance at peak, each holding a connection for 6 ms on average: 800 × 0.006 ≈ 4.8, so ~5 busy connections; with burst headroom, 8–10 is plenty. If the hold time is 200 ms because someone calls a payment API inside the transaction, the same load needs 160 connections. **Fix the hold time, not the pool.**

### 3. The fleet arithmetic

```
pool_size × max_replicas × deploy_overlap + admin/migration/monitoring reserve ≤ max_connections
```

With `max_connections = 200`, 10 reserved, HPA max of 12 pods and a rolling update with `maxSurge: 25%` (15 pods briefly): 190 / 15 ≈ 12 per pod. Forget the surge or the autoscaler max and the deploy itself causes `FATAL: sorry, too many clients already`.

```mermaid
flowchart LR
  subgraph App["Each pod"]
    T["Request threads or virtual threads"] -->|"getConnection"| H["HikariCP pool, size 10"]
  end
  H -->|"10 x 15 pods = 150"| B["PgBouncer, transaction mode"]
  B -->|"about 40 server connections"| PG[("Postgres, 16 cores")]
```

## How HikariCP behaves under the hood

- Connections live in a `ConcurrentBag`; a thread first checks its own thread-local list of recently used connections, then the shared list, then waits on a handoff queue. This is why Hikari is fast and why it prefers a fixed pool.
- `getConnection()` blocks up to **`connectionTimeout`** (default **30 s**), then throws `SQLTransientConnectionException: Connection is not available, request timed out after 30000ms`.
- **`maxLifetime`** (default 30 min) retires connections; set it a bit **shorter** than any DB, proxy or firewall idle timeout so the pool never hands out a connection the network already killed.
- **`keepaliveTime`** pings idle connections to keep NATs and load balancers from dropping them.
- **`leakDetectionThreshold`** logs a stack trace when a connection is held longer than the threshold, invaluable for finding the code that forgot to close or held a transaction open.
- Defaults: `maximumPoolSize = 10`, `minimumIdle = maximumPoolSize` (fixed pool).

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

Spring Boot Actuator + Micrometer exposes Hikari metrics:

| Metric | What it tells you |
|---|---|
| `hikaricp_connections_active` | connections currently checked out |
| `hikaricp_connections_pending` | threads waiting for a connection, should be ~0 at steady state |
| `hikaricp_connections_acquire_seconds` | time to get a connection, watch p99 |
| `hikaricp_connections_usage_seconds` | hold time, your `W` in Little's law |
| `hikaricp_connections_timeout_total` | requests that gave up |

On the DB side: `pg_stat_activity` grouped by `state` (`active` vs `idle in transaction` is a red flag), wait events, and CPU.

## Symptoms

| Too small (or hold time too long) | Too big |
|---|---|
| `pending > 0`, acquire time rising | DB CPU pegged, run queue high |
| `SQLTransientConnectionException` timeouts | lock waits and deadlocks increase |
| request latency spikes while DB looks idle | `too many clients` during deploys or scale-out |
| thread pools fill up behind the pool | memory pressure on DB server |

## Virtual threads change the picture

With Java 21 virtual threads (`spring.threads.virtual.enabled=true`), Tomcat no longer caps concurrency at 200 platform threads. Ten thousand concurrent requests can all reach `getConnection()`. The pool becomes the **real** back-pressure point, which is good, but you want a short `connection-timeout` so requests fail fast rather than queue for 30 s, and you may want a semaphore or rate limiter in front. Do **not** raise the pool to match virtual-thread concurrency. Also note that older JDBC drivers using `synchronized` could pin carrier threads; JDK 24 (JEP 491) removed most pinning for `synchronized`, and recent drivers switched to `ReentrantLock`.

## A hidden deadlock: nested pool acquisition

If one request needs two connections at once (e.g. `REQUIRES_NEW` inside an existing transaction, or a second DataSource call from a listener), and every thread holds one and waits for a second, the pool deadlocks until timeouts fire. HikariCP's guidance: pool size ≥ `threads × (connections_per_task − 1) + 1`. Better: avoid needing two connections per request.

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

An order service ran 8 pods with `maximum-pool-size: 50` "to be safe" against a 200-connection Postgres. Everything was fine until a Black Friday autoscale to 20 pods: 1,000 potential connections. Postgres refused new ones, and the pods that did connect saturated its 16 cores; median query time went from 3 ms to 80 ms, so connections were held longer, so pending threads exploded. The fix: pool size 10, PgBouncer in transaction mode in front of Postgres, moving a fraud-check HTTP call out of the transaction (cutting hold time from ~120 ms to ~8 ms), and an alert on `hikaricp_connections_pending > 0` for 1 minute. Throughput at peak went *up* with one-fifth of the connections.

## Common follow-ups

- **Why `minimum-idle = maximum-pool-size`?** Creating a connection (TCP + TLS + auth) takes tens of milliseconds; a fixed pool avoids paying that during a spike.
- **When do you need PgBouncer?** Many instances or serverless functions, or when the sum of pools exceeds what Postgres should run. Transaction mode multiplexes but breaks session state (session-level prepared statements, advisory locks, `SET`); configure the driver accordingly.
- **Reader and writer pools?** Separate pools for primary and replicas, each sized to its own server.
- **What about R2DBC?** Same principle: `r2dbc-pool` `maxSize` is still bounded by the database.
- **How to find the leak?** `leak-detection-threshold`, then check `idle in transaction` sessions in `pg_stat_activity`.

## Pitfalls

- Sizing per pod without multiplying by replicas, surge and autoscaler max.
- Default 30 s `connectionTimeout` turning a DB blip into a full thread-pool meltdown.
- Remote calls or long computations inside `@Transactional`; Open Session In View (`spring.jpa.open-in-view`, on by default) holding connections for the whole request.
- `maxLifetime` longer than a firewall or proxy idle timeout, causing random "connection reset" errors.
- Raising the pool to fix latency that is actually caused by slow queries or lock waits.
- Ignoring background jobs, migrations and admin tools in the connection budget.
