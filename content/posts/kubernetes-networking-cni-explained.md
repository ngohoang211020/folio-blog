---
title: "Kubernetes Networking & CNI Explained: Pod-to-Pod Packet Flow"
excerpt: "Follow a packet from a Pod's veth pair through Linux network namespaces, bridge/eBPF dataplanes, and kube-proxy NAT rules until it reaches another node."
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

Every Kubernetes cluster promises a flat network model. Every Pod gets its own unique IP address. And Pods can talk to each other directly, without NAT. Two things keep that promise: Linux network namespaces and Container Network Interface (CNI) plugins. Once you understand how they work, you can debug packet drops in production much faster.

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

When a container starts, the kubelet calls the CNI binary (`calico`, `cilium`, `flannel`, or `aws-vpc-cni`). The CNI binary creates a virtual Ethernet (`veth`) cable. Think of it as a cable with two ends. One end sits inside the Pod's isolated network namespace, as `eth0`. The other end stays in the host root namespace.

```bash
# Find the pod's peer interface index inside the container
kubectl exec -it api-pod -- ip link show eth0

# Inspect host-side veth pairs & routing table on the worker node
ip route get 10.244.2.8
tcpdump -i any -nn host 10.244.2.8 and port 8080
```

## Service ClusterIP Translation: iptables vs eBPF

Say Pod A sends traffic to a Kubernetes `Service` ClusterIP (`10.96.45.12`). Here's the thing: that IP does not exist on any physical NIC. So who handles it? Either `kube-proxy` (via `iptables`/`ipvs`) or an eBPF hook (`Cilium`). It catches the `connect()` call or the socket packets. Then it rewrites the destination to one of the healthy `EndpointSlice` IPs behind the Service.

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
> Standard `kube-proxy` iptables mode checks rules one by one ($O(N)$ per service). On clusters with thousands of services, this gets slow. If you switch to IPVS or to Cilium eBPF hash lookups, tail connection latency drops a lot.
