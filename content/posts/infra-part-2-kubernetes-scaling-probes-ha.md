---
title: "Cloud & Kubernetes Infrastructure (Part 2): Probes, Resource Limits, PDBs & Autoscaling"
excerpt: "How to make Kubernetes workloads ready for production traffic with Startup, Readiness, and Liveness probes, CPU and memory requests vs limits, PDBs, and HPA."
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
> **TL;DR:** Set your `readinessProbe` and `livenessProbe` correctly. Know the difference between `requests` (the floor used for scheduling) and `limits` (the ceiling for OOM and CPU). Add **PodDisruptionBudgets (PDB)** so a node upgrade never takes down all your replicas.

## Probes: Stop Killing Healthy Slow-Starting Pods

| Probe Type | Action on Failure | What It Should Check |
| :--- | :--- | :--- |
| **`startupProbe`** | Kills the container if startup takes longer than the threshold | Protects slow-booting Spring Boot apps before the liveness probe starts |
| **`readinessProbe`** | Removes the Pod IP from the Service `EndpointSlice`, so it gets no traffic | The app is ready and key local warmups are done (don't fail because a flaky external API is down) |
| **`livenessProbe`** | Restarts the container (watch out for `CrashLoopBackOff`) | Only a deadlock or a broken process. Never check external DB health here |

```mermaid
flowchart LR
    Start["Container Start"] --> Startup{"startupProbe OK?"}
    Startup -- Yes --> Ready{"readinessProbe OK?"}
    Ready -- Yes --> Traffic["Receive Service Traffic"]
    Ready -- No --> Remove["Remove from Service Endpoints"]
    Startup -- Live Check Fails --> Restart["Kubelet Restarts Pod"]
```

## Production Deployment Spec Snippet

Note that the memory request equals the memory limit:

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

- **HPA (HorizontalPodAutoscaler)** changes the number of replicas based on CPU, memory, or custom Prometheus metrics. **KEDA** adds event-driven scaling, for example on Kafka consumer lag or RabbitMQ queue depth.
- **PDB (`minAvailable: 2` or `maxUnavailable: 1`)** makes sure a node drain never evicts all healthy replicas at the same time.

## Recommended Sources

- [Kubernetes Docs — Configure Liveness, Readiness & Startup Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [Kubernetes Docs — Pod Disruption Budgets](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/)
