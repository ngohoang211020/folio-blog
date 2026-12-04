---
title: "Computer Networking Essentials (Part 4): HTTP/1.1 vs HTTP/2 vs HTTP/3, Proxies & Load Balancers"
excerpt: "How HTTP evolved across multiplexing and QUIC, Forward vs Reverse Proxies, CDN edge caching, and Layer 4 vs Layer 7 load balancing."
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
> **TL;DR:** HTTP/2 added stream multiplexing and HPACK over one TCP connection; **HTTP/3** moved to **QUIC/UDP** to remove TCP Head-of-Line stalls; Reverse Proxies and L4/L7 Load Balancers terminate TLS and distribute origin load.

## HTTP Evolution at a Glance

| Version | Transport | Multiplexing | Header Compression | Key Limitation / Breakthrough |
| :--- | :--- | :--- | :--- | :--- |
| **HTTP/1.1** | TCP | 1 active req/socket (browsers open ~6 sockets) | Plaintext repeated headers | Head-of-line blocking at HTTP layer |
| **HTTP/2** | TCP | Multiple parallel streams on 1 TCP connection | **HPACK** binary framing | Still suffers **TCP** Head-of-Line packet loss stall |
| **HTTP/3** | **QUIC (UDP)** | Independent streams without cross-stream blocking | **QPACK** | Eliminates TCP HoL + faster mobile handoffs |

```mermaid
flowchart LR
    User["Global User"] --> CDN["Edge CDN / WAF (HTTP/3)"]
    CDN -->|Cache Miss| L4["L4 LB (IP + Port Passthrough)"]
    L4 --> L7["L7 Reverse Proxy (NGINX / Envoy)"]
    L7 -->|Health-Checked Pool| Origin["Backend Pods"]
```

## Forward vs Reverse Proxy & L4 vs L7 Load Balancing

- **Forward Proxy** sits in front of **clients** (corporate egress filtering, privacy VPNs).
- **Reverse Proxy** sits in front of **origin servers** (NGINX, Envoy, Cloudflare), handling TLS termination, compression, rate limiting, and routing (`/api/*` vs `/static/*`).
- **L4 Load Balancer** inspects only IP + Port (extremely high packet throughput, no TLS decryption needed); **L7 Load Balancer** parses HTTP headers/paths/cookies to perform canary routing, sticky sessions, and retry policies.

## Key Takeaways

- Pair CDN `Cache-Control: public, max-age=31536000, immutable` on hashed static assets with short `s-maxage` + `stale-while-revalidate` on cacheable public APIs.

## Recommended Sources

- [Cloudflare Learning Center — HTTP/3 & Reverse Proxies](https://www.cloudflare.com/learning/cdn/glossary/reverse-proxy/)
- [MDN Web Docs — Evolution of HTTP](https://developer.mozilla.org/en-US/docs/Web/HTTP/Basics_of_HTTP/Evolution_of_HTTP)
