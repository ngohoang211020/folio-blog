---
title: How do you size a database connection pool (HikariCP)? What happens when it's too small or too big?
topic: backend
kind: concept
difficulty: medium
tags: [hikaricp, database, performance]
order: 40
spokenAnswer: >-
  Counterintuitively, smaller pools are usually faster. The database can only run as many queries truly in parallel as
  it has CPU cores and IO capacity, so a huge pool just adds context switching and lock contention. A starting point is
  around cores times two plus the number of disks on the database server, divided across all application instances. So if
  Postgres allows two hundred connections and I run twenty pods, each pod gets at most ten. Too small, and threads wait on
  getConnection, which shows up as Hikari pending threads and connection timeout errors. Too big, and the database is
  overloaded or hits max connections during a deploy, when old and new pods overlap. I monitor active, idle and pending
  metrics, set a short connection timeout to fail fast, keep transactions short, and use PgBouncer if there are many instances.
createdAt: 2026-12-13T00:00:00.000Z
---

```yaml
spring.datasource.hikari:
  maximum-pool-size: 10          # per instance; × replicas (× 2 during rolling deploy!) ≤ DB max_connections
  minimum-idle: 10               # fixed-size pool is recommended
  connection-timeout: 2000       # fail fast (ms) instead of default 30s
  max-lifetime: 1500000          # < DB/proxy idle timeout
  leak-detection-threshold: 20000
```

## Formula (starting point, then load test)
`connections ≈ (db_cores × 2) + effective_spindles` — for the **whole cluster**, not per pod.

## Symptoms
| Too small | Too big |
|---|---|
| `hikaricp_connections_pending` > 0 | DB CPU thrashing, lock contention |
| `SQLTransientConnectionException` timeouts | `too many connections` during deploys |
| latency spikes under load | memory per connection on DB (Postgres ~10 MB) |

**Root causes of pool exhaustion** are usually long transactions (remote calls inside `@Transactional`), slow queries, or leaks — not the pool size. With virtual threads, the pool becomes the real concurrency limit.
