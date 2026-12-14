---
title: "Computer Networking Essentials (Part 4): HTTP/1.1 vs HTTP/2 vs HTTP/3, Proxies & Load Balancers"
excerpt: "How HTTP grew through multiplexing and QUIC, Forward vs Reverse Proxies, CDN edge caching, and Layer 4 vs Layer 7 load balancing."
category: "network"
tags:
  - http2
  - http3
  - load-balancer
  - cdn
  - reverse-proxy
status: "published"
series: "Computer Networking Essentials"
part: 4
createdAt: "2026-12-03T06:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** HTTP/2 added stream multiplexing and HPACK, all over one TCP connection. **HTTP/3** moved to **QUIC/UDP** to get rid of TCP Head-of-Line stalls. Reverse Proxies and L4/L7 Load Balancers terminate TLS and spread the load across your origin servers.

## HTTP Evolution at a Glance

| Version | Transport | Multiplexing | Header Compression | Key Limitation / Breakthrough |
| :--- | :--- | :--- | :--- | :--- |
| **HTTP/1.1** | TCP | 1 active request per socket (browsers open about 6 sockets) | Plain text headers, repeated every time | Head-of-line blocking at the HTTP layer |
| **HTTP/2** | TCP | Many parallel streams on 1 TCP connection | **HPACK** binary framing | Still stalls on **TCP** Head-of-Line packet loss |
| **HTTP/3** | **QUIC (UDP)** | Independent streams that never block each other | **QPACK** | Removes TCP HoL and makes mobile handoffs faster |

```mermaid
flowchart LR
    User["Global User"] --> CDN["Edge CDN / WAF (HTTP/3)"]
    CDN -->|Cache Miss| L4["L4 LB (IP + Port Passthrough)"]
    L4 --> L7["L7 Reverse Proxy (NGINX / Envoy)"]
    L7 -->|Health-Checked Pool| Origin["Backend Pods"]
```

## Forward vs Reverse Proxy & L4 vs L7 Load Balancing

- A **Forward Proxy** sits in front of **clients**. Examples are corporate egress filtering and privacy VPNs.
- A **Reverse Proxy** sits in front of **origin servers** (NGINX, Envoy, Cloudflare). It handles TLS termination, compression, rate limiting, and routing (`/api/*` vs `/static/*`).
- An **L4 Load Balancer** looks only at IP and Port. So it can push a huge number of packets, and it never needs to decrypt TLS. An **L7 Load Balancer** reads HTTP headers, paths, and cookies. With that, it can do canary routing, sticky sessions, and retry policies.

## Key Takeaways

- Use two CDN rules together. For hashed static assets, set `Cache-Control: public, max-age=31536000, immutable`. For public APIs that you can cache, set a short `s-maxage` plus `stale-while-revalidate`.

## Recommended Sources

- [Cloudflare Learning Center — HTTP/3 & Reverse Proxies](https://www.cloudflare.com/learning/cdn/glossary/reverse-proxy/)
- [MDN Web Docs — Evolution of HTTP](https://developer.mozilla.org/en-US/docs/Web/HTTP/Basics_of_HTTP/Evolution_of_HTTP)
