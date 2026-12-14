---
title: A @Scheduled job runs on every replica. How do you run it exactly once across a cluster?
topic: backend
kind: concept
difficulty: medium
tags: [scheduling, distributed-lock, jobs, shedlock, quartz, kubernetes-cronjob, idempotency, fencing-token]
order: 30
spokenAnswer: >-
  Scheduled in Spring is purely local. Every replica has its own scheduler thread. So with five pods, the same cron
  fires five times. The first thing I say is this. True exactly once is not possible with locks alone. So I aim for at
  most one runner at a time, plus an idempotent job. Together they give effectively once. The simple fix is a
  distributed lock, usually ShedLock. Before the method runs, each instance tries to insert or update a row in a shed
  lock table, or a Redis key, with a lock until timestamp. Only one succeeds. The others skip this run. lockAtMostFor
  makes sure a crashed node does not hold the lock forever. lockAtLeastFor stops a fast job from running twice because
  of clock skew between nodes. The catch is that the lock can expire while a slow or paused job is still running. So the
  job must be safe to overlap. I process in small batches. I mark each item done in the same transaction. I use
  conditional updates, and I claim rows with select for update skip locked. For heavier needs I move to Quartz in
  clustered mode, for misfire handling and persistence. Or I use a Kubernetes CronJob with concurrency policy Forbid
  for batch work. Or a scheduler that only enqueues work for competing consumers, which also scales out horizontally.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- `@Scheduled` uses an in-process `TaskScheduler`. N replicas means N runs. Nothing in Spring coordinates them.
- "Exactly once" in a distributed system really means two things. You need **at most one runner at a time (a lock or a leader)**, plus **idempotent, resumable work**. One half alone is not enough.
- The tooling ladder goes like this: **ShedLock**, then a **DB work queue with `SKIP LOCKED`**, then **Quartz clustered**, then a **Kubernetes CronJob**, and finally a **scheduler that enqueues messages for workers** or a workflow engine (Temporal, etc.).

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

For some jobs, running twice does no harm (for example, refreshing a cache). For others, it is a disaster (charging subscriptions, sending invoices). So sort your jobs into these groups first.

## Option 1: ShedLock (lock per execution)

ShedLock wraps the scheduled method in an AOP proxy. Before the call, it tries to get a named lock in a shared store. If that fails, the call is skipped. It is not queued for later.

```sql
CREATE TABLE shedlock (
  name       VARCHAR(64)  PRIMARY KEY,
  lock_until TIMESTAMP    NOT NULL,
  locked_at  TIMESTAMP    NOT NULL,
  locked_by  VARCHAR(255) NOT NULL
);
```

Getting the lock is basically one atomic conditional write: `UPDATE shedlock SET lock_until = :until, locked_at = :now, locked_by = :me WHERE name = :name AND lock_until <= :now`. The first time, it is an `INSERT`. If one row was updated, you own the lock.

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

`lockAtMostFor` must be clearly longer than the job's normal run time. If the job runs longer than that, another node may start it in parallel. `lockAtLeastFor` keeps the lock for a short time, even for a 50 ms job. That way, a node whose clock is one second behind does not run the job again in the same window.

There are lock providers for JDBC, Redis, Mongo, ZooKeeper, DynamoDB, Kubernetes and more. Pick a store you already treat as critical. If you add Redis just for locks, you add one more way to fail.

## Option 2: Make the work itself concurrency-safe

Even with a lock, design the job so two runners would not cause harm. In a relational DB, the strongest tool is row claiming:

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

With `SKIP LOCKED`, many workers can pull separate batches without blocking each other. So you could even drop the lock and let every replica help. Combine it with conditional updates (`UPDATE ... SET status='EXPIRED' WHERE id=? AND status='HELD'`). Also add unique constraints on side effects (for example, one invoice per customer per period). Then a duplicate attempt simply does nothing.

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

How to reduce the risk:
- **Fencing tokens**: the lock returns a number that always goes up. The resource rejects writes that carry a token older than the last one it saw (for example, `UPDATE ... WHERE last_token < :token`).
- **Idempotent, item-level state changes**, as shown above. Then an overlap does no harm.
- **Lease renewal** for long jobs (ShedLock has `KeepAliveLockProvider`). Also check before each batch that you still hold the lock.

## Option comparison

| Option | Strengths | Weaknesses | When |
|---|---|---|---|
| ShedLock (DB/Redis) | tiny, uses annotations, uses your existing DB | only skips, no catch-up for missed runs, lease can expire | simple periodic jobs inside a service |
| `SKIP LOCKED` work queue | every node helps, no coordinator | adds DB load, needs a status column | backlog processing, outbox relays |
| Postgres advisory lock | no table, tied to the session, released on disconnect | must keep the same connection for the whole job | one short job, Postgres only |
| Quartz clustered (JDBC JobStore) | persistence, misfire policies, calendars, many jobs | heavier, its own tables, row-lock contention at scale | many dynamic jobs, business schedules |
| Leader election (K8s Lease, Spring Integration `LockRegistryLeaderInitiator`) | one leader runs all jobs | delay on failover, leader becomes a hotspot | many small jobs, singleton consumers |
| Kubernetes CronJob | separate from the service lifecycle, resource limits, `concurrencyPolicy: Forbid` | pod start-up cost, at-least-once (it can sometimes run twice or be missed) | batch jobs, reports, cleanups |
| Scheduler → queue → workers | scales horizontally, retries, DLQ | more moving parts | large or fan-out workloads |

The Kubernetes docs say clearly that CronJobs are only about once. In rare cases, a job may be created twice or not at all. So idempotency matters there too. Set `startingDeadlineSeconds` to limit how far it catches up.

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

A subscription service charged customers from an `@Scheduled` method. For years it ran on one VM. Then the team moved it to Kubernetes with three replicas. On the first billing day, some customers were charged three times. The hotfix was ShedLock. The real fix came after a second, rarer incident. A 10-minute GC storm let the lock expire in the middle of a run. So the team added a `billing_run(customer_id, period)` table with a unique constraint. They inserted that row in the same transaction that created the charge request. The call to the payment provider used the run id as its idempotency key. After that, even two runners at the same time could not double-charge anyone.

## Common follow-ups

- **Why not just run one replica of the scheduler?** That is a valid design (a separate "worker" deployment with `replicas: 1`). But rolling deploys and failovers can briefly give you zero or two instances. So you still want idempotency.
- **What about missed runs while all pods are down?** ShedLock skips them. Quartz has misfire instructions. A status table ("last successful period") lets a job catch up in a predictable way.
- **Time zones and DST?** Use `zone = "UTC"` or explicit zones. A job at 02:30 local time may run zero times or two times on a DST change day.
- **Redis lock with Redlock?** It is fine for efficiency (to avoid duplicate work). For correctness, people disagree about it. Pair it with fencing or idempotency.
- **Long jobs?** Split them into chunks with checkpoints. Or move to a job framework (Spring Batch with a job repository records state you can restart from).

## Pitfalls

- Forgetting `@EnableSchedulerLock`, or calling the method from the same class (no proxy, so no lock).
- Setting `lockAtMostFor` shorter than the job's run time.
- Using pod clocks instead of DB time to calculate leases.
- Using one huge transaction for the whole job. You get long locks, a retry redoes everything, and a connection is held for minutes.
- Spring's default scheduler has a **single thread**. One slow job delays all the others (`spring.task.scheduling.pool.size`, or virtual threads).
- Treating a lock as a correctness guarantee. It is only an optimization.
