---
title: Kubernetes v1.38 Sneak Peek
excerpt: >-
  As we get closer to the release date for Kubernetes v1.38, the project
  develops and matures,

  features may be deprecated, removed, or replaced with better ones for the
  project's ove
category: devops
tags:
  - radar
status: published
lang: en
sourceUrl: 'https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/'
sourceName: Kubernetes Blog
autoFetched: true
createdAt: '2026-12-04T09:32:23.185Z'
updatedAt: '2026-12-04T09:32:23.185Z'
---
> [!NOTE]
> **Source:** [Kubernetes Blog](https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/) · **Topic:** `DevOps` · **Published:** Nov 23, 2026

## Overview

As we get closer to the release date for Kubernetes v1.38, the project develops and matures,
features may be deprecated, removed, or replaced with better ones for the project's overall health.
This blog post outlines some of the planned changes for the Kubernetes v1.38 release that the
release team feels you should be aware of for the continued maintenance of your Kubernetes
environment and keeping up to date with the latest changes. The information listed below is based
on the current status of the v1.38 release and may change before the actual release date.

 Deprecations and removals for Kubernetes v1.38

 kubectl: WebSocket opt-out environment variables removed

 kubectl has used WebSockets instead of SPDY by default for kubectl exec , attach and cp since
v1.30, and for kubectl port-forward since v1.31. The KUBECTL_REMOTE_COMMAND_WEBSOCKETS and
 KUBECTL_PORT_FORWARD_WEBSOCKETS enviro

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
