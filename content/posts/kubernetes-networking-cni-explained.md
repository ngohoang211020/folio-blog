---
title: "Kubernetes Networking & CNI Explained: Pod-to-Pod Packet Flow"
excerpt: "Tracing how a packet travels from a Pod's veth pair across Linux network namespaces, bridge/eBPF dataplanes, and kube-proxy NAT rules to reach another node."
category: "network"
tags:
  - kubernetes
  - networking
  - linux
  - ebpf
status: "published"
createdAt: "2026-11-20T11:10:00.000Z"
updatedAt: "2026-11-22T15:00:00.000Z"
---

Every Kubernetes cluster promises a flat network model: every Pod gets a unique IP address, and Pods can communicate directly without NAT. Understanding how Linux network namespaces and Container Network Interface (CNI) plugins uphold that contract makes debugging production packet drops dramatically faster.

## End-to-End Cross-Node Pod Packet Flow

```mermaid
flowchart LR
    subgraph NodeA["Worker Node A (10.0.1.10)"]
        Pod1["Pod A (10.244.1.5)<br/>eth0"] -->|veth pair| HostA["Root Netns<br/>vethA / cni0 / eBPF"]
        HostA -->|Overlay VXLAN or BGP| NIC_A[eth0]
    end
    NIC_A -->|Cluster VPC Network| NIC_B[eth0]
    subgraph NodeB["Worker Node B (10.0.2.15)"]
        NIC_B -->|Decapsulate| HostB["Root Netns<br/>vethB / eBPF"]
        HostB -->|veth pair| Pod2["Pod B (10.244.2.8)<br/>eth0"]
    end
```

## Inspecting Pod Interfaces from the Node

When a container starts, the kubelet invokes the CNI binary (`calico`, `cilium`, `flannel`, or `aws-vpc-cni`), which creates a virtual Ethernet (`veth`) cable: one end sits inside the Pod's isolated network namespace as `eth0`, and the other end stays in the host root namespace.

```bash
# Find the pod's peer interface index inside the container
kubectl exec -it api-pod -- ip link show eth0

# Inspect host-side veth pairs & routing table on the worker node
ip route get 10.244.2.8
tcpdump -i any -nn host 10.244.2.8 and port 8080
```

## Service ClusterIP Translation: iptables vs eBPF

When Pod A sends traffic to a Kubernetes `Service` ClusterIP (`10.96.45.12`), that IP does not exist on any physical NIC. Instead, either `kube-proxy` (via `iptables`/`ipvs`) or an eBPF hook (`Cilium`) intercepts `connect()` / socket packets and rewrites the destination to one of the healthy backing `EndpointSlice` IPs.

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-api-to-postgres
  namespace: production
spec:
  podSelector:
    matchLabels:
      app: postgres
  policyTypes:
    - Ingress
  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: api-gateway
      ports:
        - protocol: TCP
          port: 5432
```

> [!WARNING]
> Standard `kube-proxy` iptables mode evaluates rules sequentially ($O(N)$ per service). On clusters with thousands of services, switching to IPVS or Cilium eBPF hash lookups cuts tail connection latency significantly.
