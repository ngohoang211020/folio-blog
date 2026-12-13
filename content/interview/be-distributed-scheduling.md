---
title: A @Scheduled job runs on every replica. How do you run it exactly once across a cluster?
topic: backend
kind: concept
difficulty: medium
tags: [scheduling, distributed-lock, jobs]
order: 30
spokenAnswer: >-
  With multiple replicas, each instance fires the same Scheduled method, so the job runs N times. The simple fix is a
  distributed lock, for example ShedLock, which stores a lock row in the database or Redis with lockAtMostFor, so only one
  instance runs it and a crashed node doesn't hold the lock forever. But a lock alone isn't enough for correctness: the
  job itself should be idempotent and process work in batches it can mark done, because a lock can expire while a slow
  job is still running. For heavier or more critical workloads I'd use a proper job system: Quartz in clustered mode,
  Kubernetes CronJobs, or a queue where a scheduler enqueues work and workers compete for messages, which also scales
  horizontally.
createdAt: 2026-12-13T00:00:00.000Z
---

```java
@Scheduled(cron = "0 */5 * * * *")
@SchedulerLock(name = "expireReservations", lockAtMostFor = "4m", lockAtLeastFor = "30s")
public void expireReservations() {
    List<Reservation> batch;
    while (!(batch = repo.findExpired(500)).isEmpty()) {   // idempotent, batch-wise
        batch.forEach(r -> r.expire());
        repo.saveAll(batch);
    }
}
```

| Option | When |
|---|---|
| ShedLock (DB/Redis) | simple periodic jobs inside the service |
| Quartz clustered (JDBC job store) | many jobs, misfire handling, persistence |
| Kubernetes CronJob | batch jobs decoupled from the service |
| Scheduler → queue → workers | large workloads, parallelism, retries |
| `SELECT … FOR UPDATE SKIP LOCKED` | DB-backed work queue, competing consumers |

**Pitfalls:** lock expiry while still running (fencing tokens / idempotency), clock skew, long transactions in jobs.
