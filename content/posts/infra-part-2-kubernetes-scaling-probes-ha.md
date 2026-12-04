---
title: "Cloud & Kubernetes Infrastructure (Part 2): Probes, Resource Limits, PDBs & Autoscaling"
excerpt: "Hardening Kubernetes workloads for production traffic using Startup/Readiness/Liveness probes, CPU/Memory requests vs limits, PDBs, and HPA."
category: "infra"
tags:
  - kubernetes
  - autoscaling
  - reliability
  - probes
status: "published"
series: "Cloud & Kubernetes Infrastructure"
part: 2
createdAt: "2026-12-03T05:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Set accurate `readinessProbe` vs `livenessProbe`, distinguish `requests` (scheduling floor) from `limits` (OOM/CPU ceiling), and add **PodDisruptionBudgets (PDB)** so node upgrades never take down all replicas.

## Probes: Stop Killing Healthy Slow-Starting Pods

| Probe Type | Action on Failure | What It Should Check |
| :--- | :--- | :--- |
| **`startupProbe`** | Kills container if slow startup exceeds threshold | Protects slow-booting Spring Boot apps before liveness runs |
| **`readinessProbe`** | Removes Pod IP from Service `EndpointSlice` (no traffic) | App ready + essential local warmups (avoid failing on flaky external APIs!) |
| **`livenessProbe`** | Restarts container (`CrashLoopBackOff` risk!) | Deadlock / corrupted process only—never check external DB health here! |

```mermaid
flowchart LR
    Start["Container Start"] --> Startup{"startupProbe OK?"}
    Startup -- Yes --> Ready{"readinessProbe OK?"}
    Ready -- Yes --> Traffic["Receive Service Traffic"]
    Ready -- No --> Remove["Remove from Service Endpoints"]
    Startup -- Live Check Fails --> Restart["Kubelet Restarts Pod"]
```

## Production Deployment Spec Snippet

```yaml
resources:
  requests:
    cpu: "250m"
    memory: "512Mi"
  limits:
    memory: "512Mi" # Set memory request == limit for Guaranteed RAM, avoid CPU throttling traps
readinessProbe:
  httpGet:
    path: /actuator/health/readiness
    port: 8080
  periodSeconds: 5
livenessProbe:
  httpGet:
    path: /actuator/health/liveness
    port: 8080
  periodSeconds: 10
```

## Scaling & Voluntary Eviction Safety

- **HPA (HorizontalPodAutoscaler)** scales replica count based on CPU/memory or custom Prometheus metrics; **KEDA** adds event-driven scaling on Kafka consumer lag or RabbitMQ queue depth.
- **PDB (`minAvailable: 2` or `maxUnavailable: 1`)** guarantees node drains never evict all healthy replicas simultaneously.

## Recommended Sources

- [Kubernetes Docs — Configure Liveness, Readiness & Startup Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [Kubernetes Docs — Pod Disruption Budgets](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/)
