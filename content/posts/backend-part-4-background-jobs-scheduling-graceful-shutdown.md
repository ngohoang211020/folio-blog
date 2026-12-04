---
title: "Backend Engineering Essentials (Part 4): Background Jobs, Distributed Cron & Graceful Shutdown"
excerpt: "Preventing duplicate cron runs across Kubernetes replicas with ShedLock and draining in-flight HTTP/Kafka work cleanly on SIGTERM."
category: "backend"
tags:
  - background-jobs
  - shedlock
  - graceful-shutdown
  - spring-boot
status: "published"
series: "Backend Engineering Essentials"
part: 4
createdAt: "2026-12-03T10:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** When scaling to $N$ backend pods, plain `@Scheduled` jobs run **$N$ times concurrently**—guard them with distributed locking (**ShedLock**) and enable **graceful shutdown** so Kubernetes rolling deploys never drop in-flight requests.

## Distributed Scheduling with ShedLock

If you run 5 pods of `BillingService` with `@Scheduled(cron = "0 0 2 * * *")`, all 5 pods generate invoices at 2:00 AM! **ShedLock** acquires an atomic lease row in PostgreSQL or Redis so exactly one pod runs the job:

```java
@Scheduled(cron = "0 */5 * * * *")
@SchedulerLock(name = "reconcilePendingPayments", lockAtLeastFor = "1m", lockAtMostFor = "4m")
public void reconcilePendingPayments() {
    reconciliationService.runBatch();
}
```

```mermaid
sequenceDiagram
    autonumber
    participant K8s as "Kubernetes"
    participant LB as "Service Endpoints"
    participant Pod as "Spring Boot Pod"
    K8s->>Pod: "Send SIGTERM"
    K8s->>LB: "Remove Pod IP from Endpoints"
    Pod->>Pod: "Stop accepting new HTTP / Kafka polls"
    Pod->>Pod: "Finish in-flight TXs (up to 30s)"
    Pod-->>K8s: "Exit 0 cleanly"
```

## Graceful Shutdown in Spring Boot + Kubernetes

Abrupt `SIGKILL` kills mid-flight HTTP responses and database transactions. Enable graceful draining in `application.yml` and align Kubernetes `terminationGracePeriodSeconds`:

```yaml
server:
  shutdown: graceful
spring:
  lifecycle:
    timeout-per-shutdown-phase: 25s
```

## Key Pitfalls & Takeaways

- Set `terminationGracePeriodSeconds` in your Kubernetes Pod spec slightly **higher** (e.g., `35s`) than Spring's `timeout-per-shutdown-phase` (`25s`), and add a short `preStop: sleep 5` hook so `kube-proxy`/Ingress stops routing new traffic before the server closes sockets.

## Recommended Sources

- [Spring Boot Reference — Graceful Shutdown](https://docs.spring.io/spring-boot/reference/web/graceful-shutdown.html)
- [ShedLock GitHub Documentation](https://github.com/lukas-krecan/ShedLock)
