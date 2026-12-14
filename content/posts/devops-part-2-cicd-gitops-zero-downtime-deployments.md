---
title: "DevOps & SRE Playbook (Part 2): CI/CD, GitOps & Zero-Downtime Deployments"
excerpt: "How to build fast CI/CD pipelines, use pull-based GitOps with Argo CD, and pick between Rolling, Blue/Green, and Canary deployments."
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
> **TL;DR:** Keep CI fast: lint, run unit and Testcontainers tests, and build an immutable image tag. Let **GitOps** pull the desired state into Kubernetes. Then roll out safely with Rolling, Blue/Green, or Canary releases.

## CI vs CD & Push vs GitOps Pull

1. **Continuous Integration (CI)**: Every commit runs static checks, unit and integration tests, and vulnerability scans. Then it publishes an immutable artifact tagged with the Git SHA (`app:a1b2c3d`).
2. **GitOps (Pull-Based CD)**: You do not give GitHub Actions direct cluster-admin credentials to run `kubectl apply`. Instead, a controller inside the cluster (**Argo CD** or **Flux**) watches a Git repo with your manifests. When the cluster drifts from Git, it fixes the drift on its own.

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
| **Rolling Update** | Replaces pods step by step | Medium (roll the old pods back) | Low (1 extra surge pod) | Standard stateless microservices |
| **Blue / Green** | Instant flip at the router or LB | Instant (flip the LB back) | High (2× capacity for a short time) | Strict instant cutover, or a DB compatibility check |
| **Canary** | 5% -> 25% -> 100%, based on metrics | Fast (stop the traffic weight) | Low–Medium (ingress or mesh) | High-risk APIs where you watch error and latency SLOs |

## Key Pitfalls & Takeaways

- **Backward-Compatible DB Migrations**: In a Rolling or Canary deployment, v1 and v2 run at the same time. Always use the **Expand-and-Contract** pattern. First add a nullable column. Then deploy v2. Then backfill the data. Drop the old column later.

## Recommended Sources

- [Argo CD Docs — GitOps Principles](https://argo-cd.readthedocs.io/en/stable/)
- [Kubernetes Docs — Deployments & Rolling Updates](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
