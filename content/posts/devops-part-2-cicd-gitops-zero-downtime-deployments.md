---
title: "DevOps & SRE Playbook (Part 2): CI/CD, GitOps & Zero-Downtime Deployments"
excerpt: "Designing fast CI/CD pipelines, pull-based GitOps with Argo CD, and comparing Rolling, Blue/Green, and Canary deployment strategies."
category: "devops"
tags:
  - cicd
  - gitops
  - canary
  - argo-cd
status: "published"
series: "DevOps & SRE Playbook"
part: 2
createdAt: "2026-12-03T04:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Keep CI fast (lint, unit/Testcontainers tests, immutable image tag), let **GitOps** pull desired state into Kubernetes, and roll out safely with Rolling, Blue/Green, or Canary releases.

## CI vs CD & Push vs GitOps Pull

1. **Continuous Integration (CI)**: Every commit runs static checks, unit/integration tests, vulnerability scans, and publishes an immutable artifact tagged with the Git SHA (`app:a1b2c3d`).
2. **GitOps (Pull-Based CD)**: Instead of giving GitHub Actions direct cluster-admin credentials (`kubectl apply`), an in-cluster controller (**Argo CD** or **Flux**) watches a Git manifests repo and reconciles drift automatically.

```mermaid
flowchart LR
    Dev["Git Push"] --> CI["CI: Test + Build Image SHA"]
    CI --> Reg["Container Registry"]
    CI -->|"Update Image Tag"| GitOpsRepo["GitOps Config Repo"]
    Argo["Argo CD (In-Cluster)"] -->|Pull & Sync| K8s["Kubernetes Cluster"]
```

## Deployment Strategies Compared

| Strategy | Traffic Shift | Rollback Speed | Cost / Infra Overhead | Best For |
| :--- | :--- | :--- | :--- | :--- |
| **Rolling Update** | Gradual pod replacement | Medium (re-roll old pods) | Low (1 extra surge pod) | Standard stateless microservices |
| **Blue / Green** | Instant router/LB flip | Instant (flip LB back) | High (2× capacity briefly) | Strict instant cutover or DB compat check |
| **Canary** | 5% -> 25% -> 100% by metrics | Fast (halt traffic weight) | Low–Medium (ingress/mesh) | High-risk APIs checking error/latency SLOs |

## Key Pitfalls & Takeaways

- **Backward-Compatible DB Migrations**: When running Rolling or Canary deployments, v1 and v2 run concurrently—always use the **Expand-and-Contract** pattern (add nullable column -> deploy v2 -> backfill -> drop old column later).

## Recommended Sources

- [Argo CD Docs — GitOps Principles](https://argo-cd.readthedocs.io/en/stable/)
- [Kubernetes Docs — Deployments & Rolling Updates](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
