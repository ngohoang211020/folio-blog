---
title: Kubernetes v1.38 Sneak Peek
excerpt: >-
  Kubernetes v1.38 is coming soon. Here are the planned deprecations and
  removals you should know about, starting with kubectl WebSocket changes.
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

The release date for Kubernetes v1.38 is getting closer. As the project grows and matures,
some features may be deprecated, removed, or replaced with better ones. This keeps the project healthy overall.
This post from the Kubernetes Blog lists some planned changes for the v1.38 release.
The release team thinks you should know about them, so you can keep maintaining your Kubernetes
environment and stay up to date. Keep in mind that this information is based on the current status
of the v1.38 release. It may change before the actual release date.

 Deprecations and removals for Kubernetes v1.38

 kubectl: WebSocket opt-out environment variables removed

 Since v1.30, kubectl uses WebSockets instead of SPDY by default for kubectl exec , attach and cp.
Since v1.31, it does the same for kubectl port-forward. The KUBECTL_REMOTE_COMMAND_WEBSOCKETS and
 KUBECTL_PORT_FORWARD_WEBSOCKETS environment variables (the summary is cut off here, so read the full article for the rest)

## Key Metadata

- **Focus Area:** DevOps
- **Detected Tags:** `DevOps`
- **Origin Link:** [Read full article on Kubernetes Blog](https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
