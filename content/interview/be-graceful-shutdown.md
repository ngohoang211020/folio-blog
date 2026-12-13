---
title: How do you achieve zero-downtime deployments and graceful shutdown for a Spring Boot service?
topic: backend
kind: concept
difficulty: medium
tags: [deployment, kubernetes, shutdown]
order: 20
spokenAnswer: >-
  On deploy, Kubernetes sends SIGTERM to the old pod and at the same time removes it from the service endpoints, but that
  removal propagates with a delay. So first I add a short preStop sleep so the load balancer stops sending new requests.
  Then Spring Boot's graceful shutdown stops accepting new requests and waits for in-flight ones to finish, up to a
  timeout. Kafka consumers should stop polling and commit offsets, scheduled jobs should finish or be safely resumable,
  and thread pools should drain. The termination grace period must be longer than preStop plus the shutdown timeout. On
  the startup side, readiness probes keep traffic away until the app is warmed up. And database changes must be backward
  compatible with both versions running at once, using expand and contract migrations.
createdAt: 2026-12-13T00:00:00.000Z
---

```yaml
# application.yml
server.shutdown: graceful
spring.lifecycle.timeout-per-shutdown-phase: 20s
management.endpoint.health.probes.enabled: true
```

```yaml
# deployment.yaml
spec:
  terminationGracePeriodSeconds: 45          # > preStop + shutdown timeout
  containers:
    - lifecycle:
        preStop:
          exec: { command: ["sh", "-c", "sleep 10"] }   # let endpoints/LB catch up
      readinessProbe:
        httpGet: { path: /actuator/health/readiness, port: 8080 }
      livenessProbe:
        httpGet: { path: /actuator/health/liveness, port: 8080 }
```

## Checklist
- In-flight HTTP requests drain (graceful shutdown).
- Kafka: stop container, commit offsets; idempotent consumers for redelivery.
- `@Scheduled` / batch jobs: resumable, distributed lock released.
- Executors: `shutdown()` + `awaitTermination`.
- DB schema: **expand → migrate → contract** so v1 and v2 run against the same schema.
- Rolling update `maxUnavailable: 0`, `maxSurge: 1` (or canary).
