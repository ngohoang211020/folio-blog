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
> **TL;DR:** When you scale to $N$ backend pods, a plain `@Scheduled` job runs **$N$ times at the same time**. Protect these jobs with a distributed lock (**ShedLock**). Also turn on **graceful shutdown**, so Kubernetes rolling deploys never drop requests that are still in progress.

## Distributed Scheduling with ShedLock

Say you run 5 pods of `BillingService` with `@Scheduled(cron = "0 0 2 * * *")`. At 2:00 AM, all 5 pods generate invoices! **ShedLock** fixes this. It grabs an atomic lease row in PostgreSQL or Redis, so exactly one pod runs the job:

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

A sudden `SIGKILL` cuts off HTTP responses and database transactions in the middle. To avoid this, turn on graceful draining in `application.yml`. Then match it with the Kubernetes `terminationGracePeriodSeconds` setting:

```yaml
server:
  shutdown: graceful
spring:
  lifecycle:
    timeout-per-shutdown-phase: 25s
```

## Key Pitfalls & Takeaways

- Set `terminationGracePeriodSeconds` in your Kubernetes Pod spec a bit **higher** (for example, `35s`) than Spring's `timeout-per-shutdown-phase` (`25s`). This gives Spring time to finish before Kubernetes kills the pod.
- Add a short `preStop: sleep 5` hook. It gives `kube-proxy` and the Ingress time to stop sending new traffic before the server closes its sockets.

## Recommended Sources

- [Spring Boot Reference — Graceful Shutdown](https://docs.spring.io/spring-boot/reference/web/graceful-shutdown.html)
- [ShedLock GitHub Documentation](https://github.com/lukas-krecan/ShedLock)
