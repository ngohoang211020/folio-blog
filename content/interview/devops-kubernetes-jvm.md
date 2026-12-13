---
title: How do you configure a Java service on Kubernetes (resources, probes, autoscaling)?
topic: devops
kind: concept
difficulty: medium
tags: [kubernetes, jvm, autoscaling]
order: 20
spokenAnswer: >-
  For resources, I set memory request equal to limit for the JVM, because exceeding the limit means an OOM kill, and size
  the heap to about seventy-five percent of it, leaving room for metaspace, threads and direct memory. For CPU I set a
  request but often no limit or a generous one, because CPU throttling hurts JVM latency and GC, and the JVM uses the CPU
  count to size thread pools and GC threads. Probes: readiness on the actuator readiness endpoint so traffic waits for
  warm-up, liveness only checks the process itself, never downstream dependencies, otherwise a database outage restarts
  every pod. A startup probe protects slow starts. For scaling, the HPA on CPU works, but for queue consumers I scale on
  lag with KEDA. Plus a PodDisruptionBudget and anti-affinity across zones for availability.
createdAt: 2026-12-13T00:00:00.000Z
---

```yaml
resources:
  requests: { cpu: "1", memory: "1Gi" }
  limits:   { memory: "1Gi" }               # memory limit = request; CPU limit often omitted
startupProbe:
  httpGet: { path: /actuator/health/liveness, port: 8080 }
  failureThreshold: 30
  periodSeconds: 2
readinessProbe:
  httpGet: { path: /actuator/health/readiness, port: 8080 }
livenessProbe:
  httpGet: { path: /actuator/health/liveness, port: 8080 }   # must NOT check DB/Kafka
```

| Topic | Guidance |
|---|---|
| Heap | `-XX:MaxRAMPercentage=70-75` |
| CPU < 2 | JVM picks SerialGC → set `-XX:+UseG1GC` explicitly or give ≥ 2 CPUs |
| Autoscaling | HPA on CPU/RPS; KEDA on Kafka lag / SQS depth |
| Availability | ≥ 3 replicas, PDB `minAvailable`, topology spread across zones |
| Config/secrets | ConfigMap + Secret (or External Secrets / Vault), not baked in image |
