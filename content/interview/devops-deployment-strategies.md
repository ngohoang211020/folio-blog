---
title: Compare rolling, blue-green and canary deployments. How do you design a CI/CD pipeline?
topic: devops
kind: concept
difficulty: medium
tags: [cicd, deployment, canary]
order: 30
spokenAnswer: >-
  Rolling updates replace pods gradually; they're the Kubernetes default, cheap, but both versions serve traffic during the
  rollout and rollback is another rollout. Blue-green runs a full second environment and switches traffic at once, giving
  instant rollback, at double the cost, and the database still has to support both versions. Canary sends a small
  percentage of traffic, like five percent, to the new version, compares error rate and latency against the baseline, and
  promotes automatically or rolls back, which is the safest for high-traffic services, using Argo Rollouts or a service
  mesh. My pipeline: on every PR, build, unit and integration tests with Testcontainers, static analysis and dependency
  scanning; on merge, build an immutable image once, deploy to staging, run smoke and contract tests, then progressive
  delivery to production with feature flags to decouple deploy from release.
createdAt: 2026-12-13T00:00:00.000Z
---

| Strategy | Rollback speed | Cost | Risk exposure |
|---|---|---|---|
| Recreate | slow (downtime) | low | 100 % |
| Rolling | medium | low | grows gradually |
| Blue-green | instant (switch) | 2× infra | 100 % at switch |
| **Canary** | fast (automated) | low–medium | small % first |

## Pipeline sketch

```mermaid
flowchart LR
  PR[PR] --> CI[Build · unit · Testcontainers IT · lint · SAST · dependency scan]
  CI --> M[Merge to main]
  M --> IMG[Build image once · sign · push]
  IMG --> STG[Deploy staging · smoke · contract tests]
  STG --> CAN[Canary 5% → 25% → 100% with metric analysis]
```

- **Build once, promote the same artifact** through environments.
- GitOps (Argo CD/Flux): desired state in Git, auditable rollbacks.
- **Feature flags** separate deploy from release; kill switches for risky features.
- DB migrations (Flyway/Liquibase) run before app rollout, backward compatible.
