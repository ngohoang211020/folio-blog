---
title: "System Design Interview Roadmap (Part 1): Capacity Estimation, Latency Numbers & Scaling"
excerpt: "Quick back-of-the-envelope math for QPS, storage, and bandwidth, a feel for latency at each order of magnitude, and the basics of stateless horizontal scaling."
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
> **TL;DR:** Good system design starts with rough, order-of-magnitude estimates. Turn Daily Active Users into **QPS** (`1 day ≈ 86,400s ≈ 10^5s`). For peak spikes, multiply by `3×–5×`. And remember: RAM is about 100× faster than SSD, and about 1,000× faster than a cross-continent RTT.

## Back-of-the-Envelope Shortcuts

- **Seconds in a day**: A day has $86,400 \approx 10^5$ seconds. So $10\text{M req/day} \approx 100\text{ avg QPS}$. At peak, expect $\approx 300\text{–}500\text{ QPS}$.
- **Storage over 5 years**: Use $\text{Daily Writes} \times \text{Payload Bytes} \times 365 \times 5 \approx \text{writes/day} \times 1,825$.
- **Bandwidth**: Just multiply, $\text{QPS} \times \text{Avg Payload KB}$.

## Latency Orders of Magnitude Every Engineer Should Know

| Operation | Typical Order of Magnitude | Takeaway |
| :--- | :--- | :--- |
| L1/L2 CPU cache reference | ~1–10 nanoseconds | Contiguous arrays are much faster than pointer chasing |
| Main RAM read | ~100 nanoseconds | In-memory structures are very fast |
| Redis / Memcached network hop (same AZ) | ~0.5–1 millisecond | Great for hot read caches and rate limiters |
| NVMe SSD sequential read | ~0.1–1 millisecond | This is why commit logs (Kafka WAL) stay sequential |
| Cross-continent network round-trip | ~50–150 milliseconds | Move static and cached reads to edge CDN POPs |

```mermaid
flowchart LR
    Req["Traffic Grows 10x"] --> Stateless["Stateless Web / API Tiers (Horizontal Autoscale)"]
    Stateless --> Cache["Redis Cache + CDN Offload"]
    Cache --> DBScale["Read Replicas -> Partitioning / Sharding"]
```

## Vertical vs Horizontal Scaling

When you want to keep things simple, scale **vertically** first. For example, get a bigger DB primary. But design your API servers to be **stateless** from day one. That means no sticky local sessions. Then you can scale **horizontally** with little effort. You just add more pods behind a Load Balancer.

## Recommended Sources

- [System Design Primer — GitHub](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — Back-of-the-Envelope Estimation](https://bytebytego.com/)
