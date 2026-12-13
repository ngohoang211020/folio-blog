---
title: A @Scheduled job runs on every replica. How do you run it exactly once across a cluster?
topic: backend
kind: concept
difficulty: medium
tags: [scheduling, distributed-lock, jobs, shedlock, quartz, kubernetes-cronjob, idempotency, fencing-token]
order: 30
spokenAnswer: >-
  Scheduled in Spring is purely local. Every replica has its own scheduler thread, so with five pods the same cron fires
  five times. The first thing I say is that true exactly once is not achievable with locks alone, so I aim for at most
  one runner at a time plus an idempotent job, which together give effectively once. The simple fix is a distributed
  lock, typically ShedLock. Before the method runs, each instance tries to insert or update a row in a shed lock table,
  or a Redis key, with a lock until timestamp. Only one succeeds, the others skip this run. lockAtMostFor makes sure a
  crashed node does not hold the lock forever, and lockAtLeastFor stops a fast job from running twice because of clock
  skew between nodes. The catch is that the lock can expire while a slow or paused job is still running, so the job must
  be safe to overlap. I process in small batches, mark each item done in the same transaction, use conditional updates,
  and claim rows with select for update skip locked. For heavier needs I move on to Quartz in clustered mode for misfire
  handling and persistence, a Kubernetes CronJob with concurrency policy Forbid for batch work, or a scheduler that only
  enqueues work for competing consumers, which also scales out horizontally.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- `@Scheduled` uses an in-process `TaskScheduler`. N replicas means N executions. Nothing in Spring coordinates them.
- "Exactly once" in a distributed system is really **at-most-one concurrent runner (lock or leader) + idempotent, resumable work**. Either half alone is not enough.
- Tooling ladder: **ShedLock** → **DB work queue with `SKIP LOCKED`** → **Quartz clustered** → **Kubernetes CronJob** → **scheduler that enqueues messages for workers** / workflow engine (Temporal, etc.).

## Why it runs N times

```mermaid
sequenceDiagram
    participant A as Pod A scheduler
    participant B as Pod B scheduler
    participant C as Pod C scheduler
    participant DB as Database
    Note over A,C: cron 0 */5 * * * * fires on every pod at 10:05:00
    A->>DB: expire reservations
    B->>DB: expire reservations
    C->>DB: expire reservations
    Note over DB: 3x load, duplicate emails, possible double refunds
```

Duplicate execution is harmless for some jobs (refreshing a cache) and disastrous for others (charging subscriptions, sending invoices). Classify jobs first.

## Option 1: ShedLock (lock per execution)

ShedLock wraps the scheduled method in an AOP proxy. Before invoking, it tries to acquire a named lock in a shared store; if it fails, the invocation is skipped (not queued).

```sql
CREATE TABLE shedlock (
  name       VARCHAR(64)  PRIMARY KEY,
  lock_until TIMESTAMP    NOT NULL,
  locked_at  TIMESTAMP    NOT NULL,
  locked_by  VARCHAR(255) NOT NULL
);
```

Acquisition is essentially an atomic conditional write: `UPDATE shedlock SET lock_until = :until, locked_at = :now, locked_by = :me WHERE name = :name AND lock_until <= :now` (with an `INSERT` the first time). One row updated means you own it.

```java
@Configuration
@EnableScheduling
@EnableSchedulerLock(defaultLockAtMostFor = "10m")
class SchedulingConfig {
    @Bean
    LockProvider lockProvider(DataSource dataSource) {
        return new JdbcTemplateLockProvider(
            JdbcTemplateLockProvider.Configuration.builder()
                .withJdbcTemplate(new JdbcTemplate(dataSource))
                .usingDbTime()          // use DB clock, not each pod's clock: avoids skew issues
                .build());
    }
}

@Component
@RequiredArgsConstructor
class ReservationExpiryJob {
    private final ReservationRepository repo;
    private final TransactionTemplate tx;

    @Scheduled(cron = "0 */5 * * * *", zone = "UTC")
    @SchedulerLock(name = "expireReservations", lockAtMostFor = "4m", lockAtLeastFor = "30s")
    public void expireReservations() {
        LockAssert.assertLocked();                           // guard against missing proxy
        int processed;
        do {
            // Each batch is its own short transaction, so progress survives a crash.
            processed = tx.execute(s -> {
                List<Reservation> batch = repo.lockExpiredBatch(500); // FOR UPDATE SKIP LOCKED
                batch.forEach(Reservation::expire);                   // idempotent state change
                return batch.size();
            });
        } while (processed > 0);
    }
}
```

`lockAtMostFor` must be comfortably longer than the job's normal duration (if the job outlives it, another node may start in parallel). `lockAtLeastFor` holds the lock briefly even for a 50 ms job so a node whose clock is a second behind doesn't run it again in the same window.

Lock providers exist for JDBC, Redis, Mongo, ZooKeeper, DynamoDB, Kubernetes and more. Prefer the store you already treat as critical; adding Redis just for locks adds a failure mode.

## Option 2: Make the work itself concurrency-safe

Even with a lock, design so that two runners would not cause harm. The strongest tool in a relational DB is row claiming:

```java
public interface ReservationRepository extends JpaRepository<Reservation, Long> {
    @Query(value = """
        SELECT * FROM reservation
        WHERE status = 'HELD' AND expires_at < now()
        ORDER BY id
        LIMIT :limit
        FOR UPDATE SKIP LOCKED
        """, nativeQuery = true)
    List<Reservation> lockExpiredBatch(@Param("limit") int limit);
}
```

`SKIP LOCKED` lets multiple workers pull disjoint batches without blocking each other, so you could even drop the lock and let every replica help. Combine with conditional updates (`UPDATE ... SET status='EXPIRED' WHERE id=? AND status='HELD'`) and unique constraints on side effects (one invoice per customer per period) so a duplicate attempt becomes a no-op.

## The lock-expiry problem and fencing tokens

A lease-based lock cannot protect you from a runner that *thinks* it still holds the lock:

```mermaid
sequenceDiagram
    participant A as Pod A
    participant L as Lock store
    participant B as Pod B
    participant R as Resource
    A->>L: acquire lock, lease 4m
    Note over A: long GC pause or slow batch, 5 minutes
    L-->>L: lease expires
    B->>L: acquire lock, ok
    B->>R: write batch
    A->>R: wakes up and writes stale batch
    Note over R: two writers, lock did not help
```

Mitigations:
- **Fencing tokens**: the lock returns a monotonically increasing number; the resource rejects writes carrying a token older than the last one seen (e.g. `UPDATE ... WHERE last_token < :token`).
- **Idempotent, item-level state transitions** as above, so overlap is harmless.
- **Lease renewal** for long jobs (ShedLock has `KeepAliveLockProvider`), plus a check before each batch that the lock is still held.

## Option comparison

| Option | Strengths | Weaknesses | When |
|---|---|---|---|
| ShedLock (DB/Redis) | tiny, annotation-based, uses existing DB | skip-only, no misfire catch-up, lease expiry | simple periodic jobs inside a service |
| `SKIP LOCKED` work queue | every node helps, no coordinator | DB load, needs status column | backlog processing, outbox relays |
| Postgres advisory lock | no table, session-scoped, auto-release on disconnect | must hold the same connection for the job | single short job, Postgres only |
| Quartz clustered (JDBC JobStore) | persistence, misfire policies, calendars, many jobs | heavier, own tables, row-lock contention at scale | many dynamic jobs, business schedules |
| Leader election (K8s Lease, Spring Integration `LockRegistryLeaderInitiator`) | one leader runs all jobs | failover delay, leader is a hotspot | many small jobs, singleton consumers |
| Kubernetes CronJob | separate from service lifecycle, resource limits, `concurrencyPolicy: Forbid` | pod start-up cost, at-least-once (can occasionally run twice or be missed) | batch jobs, reports, cleanups |
| Scheduler → queue → workers | horizontal scale, retries, DLQ | more moving parts | large or fan-out workloads |

Kubernetes docs explicitly say CronJobs are approximately once: a job may be created twice or not at all in rare cases, so idempotency applies there too. Set `startingDeadlineSeconds` to bound catch-up behaviour.

```yaml
apiVersion: batch/v1
kind: CronJob
metadata: { name: monthly-invoices }
spec:
  schedule: "0 2 1 * *"
  timeZone: "Etc/UTC"
  concurrencyPolicy: Forbid
  startingDeadlineSeconds: 600
  jobTemplate:
    spec:
      backoffLimit: 2
      template:
        spec:
          restartPolicy: Never
          containers:
            - name: invoices
              image: registry.example.com/billing:1.42.0
              args: ["--spring.profiles.active=job", "--job=monthly-invoices"]
```

## Production story

A subscription service charged customers from an `@Scheduled` method. It had run on one VM for years; after moving to Kubernetes with three replicas, some customers were charged three times on the first billing day. The hotfix was ShedLock. The real fix came after a second, rarer incident where a 10-minute GC storm let the lock expire mid-run: the team added a `billing_run(customer_id, period)` table with a unique constraint and inserted that row in the same transaction as creating the charge request, and the payment provider call used the run id as its idempotency key. After that, even two concurrent runners could not double-charge.

## Common follow-ups

- **Why not just run one replica of the scheduler?** It is a valid design (a separate "worker" deployment with `replicas: 1`), but rolling deploys and failovers can briefly yield zero or two instances, so you still want idempotency.
- **What about missed runs while all pods are down?** ShedLock skips them. Quartz has misfire instructions; a status table ("last successful period") lets a job catch up deterministically.
- **Time zones and DST?** Use `zone = "UTC"` or explicit zones; a job at 02:30 local time may run zero or two times on DST transition days.
- **Redis lock with Redlock?** Fine for efficiency (avoid duplicate work), contested for correctness; pair with fencing or idempotency.
- **Long jobs?** Split into chunks with checkpoints, or move to a job framework (Spring Batch with a job repository records restartable state).

## Pitfalls

- Forgetting `@EnableSchedulerLock` or calling the method from the same class (no proxy, no lock).
- `lockAtMostFor` shorter than the job duration.
- Using pod clocks instead of DB time for lease calculations.
- One huge transaction for the whole job: long locks, a retry redoes everything, connection held for minutes.
- Spring's default scheduler has a **single thread**; one slow job delays all others (`spring.task.scheduling.pool.size`, or virtual threads).
- Treating a lock as a correctness guarantee instead of an optimization.
