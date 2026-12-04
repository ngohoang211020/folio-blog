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

I work on latency-sensitive AI inference services, where understanding why
requests slow down matters. CPU utilization is one of the first things I check
when investigating performance issues. But it doesn't tell me whether workloads
are waiting for CPU time.

 That distinction made me interested in Linux Pressure Stall Information (PSI).
A node can be fully utilized with two tasks running on two CPUs, or with six
tasks competing for those same CPUs. CPU utilization looks similar in both
cases, but the amount of waiting can be very different.

 PSI measures that waiting. Kubernetes exposes PSI through the kubelet, and the
metrics are
 stable from Kubernetes v1.36 .

 I wanted to see the difference for myself, so I ran the same workload in two
configurations on a Kubernetes node restricted to two CPUs. In both runs,
 kubectl top showed the node using 2001m of CPU, meaning both CPUs were f

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/12/01/using-psi-to-diagnose-kubernetes-resource-contention/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
