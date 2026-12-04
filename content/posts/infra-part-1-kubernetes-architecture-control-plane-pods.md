---
title: "Cloud & Kubernetes Infrastructure (Part 1): K8s Architecture, Control Plane & Pods"
excerpt: "How Kubernetes reconciles desired state across API Server, etcd, Scheduler, Controller Manager, Kubelet, and the Pod lifecycle."
category: "infra"
tags:
  - kubernetes
  - infrastructure
  - etcd
  - pods
status: "published"
series: "Cloud & Kubernetes Infrastructure"
part: 1
createdAt: "2026-12-03T05:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Kubernetes is a **declarative reconciliation loop**: you submit desired YAML state to the **API Server**, it persists in **etcd**, and controllers + **Kubelet** continuously drive worker nodes to match it.

## Control Plane vs Worker Nodes

- **API Server (`kube-apiserver`)**: The sole gatekeeper for all `kubectl` and internal reads/writes (auth, admission control, schema validation).
- **etcd**: Distributed Raft key-value store holding the cluster's entire desired state.
- **Scheduler (`kube-scheduler`)**: Assigns newly created unbound Pods to suitable worker nodes based on CPU/RAM requests, node affinity, and taints/tolerations.
- **Controller Manager**: Runs reconciliation loops (`Deployment` -> `ReplicaSet` -> `Pod` counts).
- **Worker Node (`kubelet` + `containerd` + `kube-proxy`)**: `kubelet` runs Pods via CRI (`containerd`) and updates Pod status back to the API Server.

```mermaid
flowchart LR
    Kubectl["kubectl apply"] --> API["API Server"]
    API <--> Etcd[("etcd Raft Store")]
    API <--> Sched["Scheduler"]
    API <--> Ctrl["Controller Manager"]
    API <--> Kubelet["Worker Node: Kubelet + containerd"]
```

## Pod Lifecycle Essentials

A **Pod** is the smallest scheduling unit—wrapping one or more tightly coupled containers sharing one network IP (`localhost`) and mounted volumes. Treat Pods as **ephemeral**; rely on `Deployment` (stateless apps) or `StatefulSet` (ordered identities + stable PVCs like Kafka/DBs).

## Key Takeaways

- Never edit live cluster objects imperatively in production—commit manifests to Git.
- Separate workloads across dedicated node pools using **taints and tolerations** (e.g., isolate GPU/ML pods or StatefulSets from bursty stateless APIs).

## Recommended Sources

- [Kubernetes Official Docs — Cluster Architecture](https://kubernetes.io/docs/concepts/architecture/)
- [Kubernetes Official Docs — Pod Lifecycle](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/)
