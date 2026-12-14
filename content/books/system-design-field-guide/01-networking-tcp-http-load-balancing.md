---
title: "Networking Foundations: TCP, TLS, HTTP/3 & Load Balancing"
part: "Part I: Core Infrastructure"
order: 1
excerpt: "Follow a connection from DNS lookup and the TLS 1.3 1-RTT handshake all the way through L4 and L7 load balancers."
status: "published"
createdAt: "2026-11-12T09:10:00.000Z"
updatedAt: "2026-11-12T09:10:00.000Z"
---

Every distributed system runs over a network. That network can drop packets, send them twice, or deliver them in the wrong order. Do you want low tail latency for users around the world? Then you need to understand two basics. The first is L4 vs L7 routing. The second is how much each handshake costs.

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
| What it looks at | IP + Port (5-tuple) | Headers, Cookies, URL Path, JWT |
| Throughput | Millions of PPS (kernel/eBPF/DPDK) | Lower (it ends TLS & parses HTTP) |
| Connection reuse | Passes the connection through | Shares HTTP/2 & HTTP/3 pools (multiplexing) |
| Routing features | Health checks + weighted round-robin | Canary splits, rate limits, retries |

## Connection Handshake Budget

With TCP + TLS 1.2, opening a new connection costs **3 round trips** ($1\text{ RTT TCP} + 2\text{ RTT TLS}$). If you move to **TLS 1.3**, the TLS part drops to $1\text{ RTT}$. With session resumption, it can even be $0\text{ RTT}$. **HTTP/3 (QUIC)** helps too. It removes TCP head-of-line blocking (one lost packet holding up the rest) on lossy mobile links.

> [!NOTE]
> Always keep long-lived HTTP/2 or gRPC connection pools between your L7 proxy and your internal backend services. This way, internal RPCs pay $0$ handshake cost.
