---
title: "System Design Interview Roadmap (Part 1): Capacity Estimation, Latency Numbers & Scaling"
excerpt: "Back-of-the-envelope QPS, storage, and bandwidth math, orders-of-magnitude latency intuition, and stateless horizontal scaling fundamentals."
category: "system-design"
tags:
  - system-design
  - capacity-estimation
  - scalability
  - latency
status: "published"
series: "System Design Interview Roadmap"
part: 1
createdAt: "2026-12-03T11:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Good system design starts with order-of-magnitude estimation: convert Daily Active Users to **QPS** (`1 day ≈ 86,400s ≈ 10^5s`), multiply peak spikes by `3×–5×`, and remember RAM is ~100× faster than SSD and ~1,000× faster than cross-continent RTT.

## Back-of-the-Envelope Shortcuts

- **Seconds in a day**: $86,400 \approx 10^5$ seconds ($10\text{M req/day} \approx 100\text{ avg QPS}$; peak $\approx 300\text{–}500\text{ QPS}$).
- **Storage over 5 years**: $\text{Daily Writes} \times \text{Payload Bytes} \times 365 \times 5 \approx \text{writes/day} \times 1,825$.
- **Bandwidth**: $\text{QPS} \times \text{Avg Payload KB}$.

## Latency Orders of Magnitude Every Engineer Should Know

| Operation | Typical Order of Magnitude | Takeaway |
| :--- | :--- | :--- |
| L1/L2 CPU cache reference | ~1–10 nanoseconds | Contiguous arrays crush pointer chasing |
| Main RAM read | ~100 nanoseconds | In-memory structures are ultra-fast |
| Redis / Memcached network hop (same AZ) | ~0.5–1 millisecond | Ideal for hot read caches & rate limiters |
| NVMe SSD sequential read | ~0.1–1 millisecond | Commit logs (Kafka WAL) stay sequential |
| Cross-continent network round-trip | ~50–150 milliseconds | Push static/cache reads to edge CDN POPs |

```mermaid
flowchart LR
    Req["Traffic Grows 10x"] --> Stateless["Stateless Web / API Tiers (Horizontal Autoscale)"]
    Stateless --> Cache["Redis Cache + CDN Offload"]
    Cache --> DBScale["Read Replicas -> Partitioning / Sharding"]
```

## Vertical vs Horizontal Scaling

Scale **vertically** first when simplicity matters (bigger DB primary), and design **stateless** API servers from day one (no sticky local sessions) so adding pods behind a Load Balancer scales **horizontally** effortlessly.

## Recommended Sources

- [System Design Primer — GitHub](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — Back-of-the-Envelope Estimation](https://bytebytego.com/)
