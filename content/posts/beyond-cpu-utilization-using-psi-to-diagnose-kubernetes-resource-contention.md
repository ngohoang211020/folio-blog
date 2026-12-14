---
title: 'Beyond CPU Utilization: Using PSI to Diagnose Kubernetes Resource Contention'
excerpt: |-
  I work on latency-sensitive AI inference services, where understanding why
  requests slow down matters. CPU utilization is one of the first things I check
  when investigating perform
category: devops
tags:
  - radar
status: published
lang: en
sourceUrl: >-
  https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/
sourceName: Kubernetes Blog
autoFetched: true
createdAt: '2026-12-04T08:37:57.088Z'
updatedAt: '2026-12-04T08:37:57.088Z'
---
> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/) · **Topic:** `DevOps` · **Published:** Dec 2, 2026

## Overview

The author works on AI inference services where latency matters a lot. So they need to understand why requests slow down. CPU utilization is one of the first things they check when they look into performance issues. But CPU utilization has a blind spot. It does not tell you if workloads are *waiting* for CPU time.

That gap made the author interested in Linux Pressure Stall Information (PSI). Here's the thing. A node can be fully used with two tasks running on two CPUs. It can also be fully used with six tasks fighting over those same two CPUs. CPU utilization looks about the same in both cases. But the amount of waiting can be very different.

PSI measures that waiting. Kubernetes exposes PSI through the kubelet. The metrics are stable from Kubernetes v1.36.

The author wanted to see the difference first-hand. So they ran the same workload in two setups, on a Kubernetes node limited to two CPUs. In both runs, kubectl top showed the node using 2001m of CPU. That means both CPUs were fully busy (the source preview is cut off at this point).

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
