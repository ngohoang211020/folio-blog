---
title: 'Kueue Now Works with Karpenter: Capacity-Aware Admission with CapacityBuffers'
excerpt: >-
  Many teams run batch and AI/ML workloads on clusters that grow and shrink with
  demand.
   Kueue decides when those workloads can start,
  and an autoscaler such as Karpenter adds the n
category: backend
tags:
  - radar
status: published
lang: en
sourceUrl: 'https://kubernetes.io/blog/2026/12/08/kueue-karpenter-capacitybuffers/'
sourceName: Kubernetes Blog
autoFetched: true
createdAt: '2026-12-09T05:09:50.604Z'
updatedAt: '2026-12-09T05:09:50.604Z'
---
> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/12/08/kueue-karpenter-capacitybuffers/) · **Topic:** `Backend` · **Published:** Dec 9, 2026

## Overview

Many teams run batch and AI/ML workloads on clusters that grow and shrink with demand.
 Kueue decides when those workloads can start,
and an autoscaler such as Karpenter adds the nodes they need.
Until now, Kueue could admit a job before Karpenter had the nodes for it, because Kueue had no way to ask Karpenter for capacity and wait until it was ready.

 Kueue v0.21 adds a CapacityBuffer admission check , an alpha feature that closes this gap.
Kueue now asks the autoscaler for capacity through the
 CapacityBuffer API,
which Karpenter supports, and admits a workload only after Karpenter reports that it has room for it.

 Quota is not capacity

 Kueue admits a workload when its ClusterQueue has enough quota for it.
Quota is a budget: it says how much CPU, GPUs, or other resources a team may use, not how many nodes exist right now.
On a cluster that scales with demand, the nodes for that quo

## Key Metadata

- **Focus Area:** Backend
- **Detected Tags:** `Backend`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/12/08/kueue-karpenter-capacitybuffers/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
