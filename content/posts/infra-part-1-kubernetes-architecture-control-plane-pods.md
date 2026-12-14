---
title: "Cloud & Kubernetes Infrastructure (Part 1): K8s Architecture, Control Plane & Pods"
excerpt: "How Kubernetes keeps the cluster matching your desired state, through the API Server, etcd, Scheduler, Controller Manager, Kubelet, and the Pod lifecycle."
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
> **TL;DR:** Kubernetes is a **declarative reconciliation loop**. You send your desired state as YAML to the **API Server**. It saves that state in **etcd**. Then controllers and the **Kubelet** keep pushing the worker nodes until they match it.

## Control Plane vs Worker Nodes

- **API Server (`kube-apiserver`)**: The only gate for all `kubectl` and internal reads and writes. It handles auth, admission control, and schema validation.
- **etcd**: A distributed key-value store that uses Raft. It holds the whole desired state of the cluster.
- **Scheduler (`kube-scheduler`)**: Puts each new, unassigned Pod on a suitable worker node. It looks at CPU and RAM requests, node affinity, and taints and tolerations.
- **Controller Manager**: Runs the reconciliation loops (`Deployment` -> `ReplicaSet` -> `Pod` counts).
- **Worker Node (`kubelet` + `containerd` + `kube-proxy`)**: The `kubelet` runs Pods through the CRI (`containerd`). It reports Pod status back to the API Server.

```mermaid
flowchart LR
    Kubectl["kubectl apply"] --> API["API Server"]
    API <--> Etcd[("etcd Raft Store")]
    API <--> Sched["Scheduler"]
    API <--> Ctrl["Controller Manager"]
    API <--> Kubelet["Worker Node: Kubelet + containerd"]
```

## Pod Lifecycle Essentials

A **Pod** is the smallest unit that Kubernetes schedules. It wraps one or more tightly coupled containers. They share one network IP (so they talk over `localhost`) and the same mounted volumes. Treat Pods as **ephemeral** (short-lived). Rely on a `Deployment` for stateless apps. Use a `StatefulSet` when you need ordered identities and stable PVCs, like for Kafka or databases.

## Key Takeaways

- In production, never edit live cluster objects by hand. Commit your manifests to Git instead.
- Split workloads into dedicated node pools with **taints and tolerations**. For example, keep GPU/ML pods or StatefulSets away from bursty stateless APIs.

## Recommended Sources

- [Kubernetes Official Docs — Cluster Architecture](https://kubernetes.io/docs/concepts/architecture/)
- [Kubernetes Official Docs — Pod Lifecycle](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/)
