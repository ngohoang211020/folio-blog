---
title: "Networking Foundations: TCP, TLS, HTTP/3 & Load Balancing"
part: "Part I: Core Infrastructure"
order: 1
excerpt: "Tracing connection lifecycles from DNS resolution and TLS 1.3 1-RTT handshakes through L4 vs L7 load balancers."
status: "published"
createdAt: "2026-11-12T09:10:00.000Z"
updatedAt: "2026-11-12T09:10:00.000Z"
---

Every distributed system runs over a network that can drop, duplicate, or reorder packets. Understanding L4 vs L7 routing and handshake costs is foundational to hitting low global tail latency.

## Edge-to-Origin Request Flow

```mermaid
flowchart LR
    Browser([Client]) -->|QUIC / HTTP3| Edge[Anycast Edge CDN]
    Edge -->|L4 DSR / Maglev| L4[L4 Load Balancer]
    L4 -->|TCP + TLS Termination| L7[Envoy / NGINX L7 Proxy]
    L7 -->|gRPC Keep-Alive Pool| Svc1[Service Replica A]
    L7 -->|gRPC Keep-Alive Pool| Svc2[Service Replica B]
```

## L4 vs L7 Load Balancing

| Feature | L4 Load Balancer (TCP/UDP) | L7 Load Balancer (HTTP/gRPC) |
| :--- | :--- | :--- |
| Packet inspection | IP + Port (5-tuple) | Headers, Cookies, URL Path, JWT |
| Throughput | Millions of PPS (kernel/eBPF/DPDK) | Lower (terminates TLS & parses HTTP) |
| Connection reuse | Connection pass-through | Multiplexes HTTP/2 & HTTP/3 pools |
| Routing intelligence | Health checks + weighted round-robin | Canary splits, rate limits, retries |

## Connection Handshake Budget

With TCP + TLS 1.2, establishing a fresh connection costs **3 round trips** ($1\text{ RTT TCP} + 2\text{ RTT TLS}$). Upgrading to **TLS 1.3** drops TLS negotiation to $1\text{ RTT}$ (or $0\text{ RTT}$ with session resumption), and **HTTP/3 (QUIC)** removes TCP head-of-line blocking on lossy mobile links.

> [!NOTE]
> Always keep persistent HTTP/2 or gRPC connection pools between your L7 proxy and internal backend services so internal RPCs pay $0$ handshake overhead.
