---
title: "System Design Interview Roadmap (Part 4): 4 Classic Blueprints (URL Shortener, Feed, Chat, Notifications)"
excerpt: "Concise architectural blueprints and trade-offs for the 4 most common system design interviews: URL Shortener, Social Feed, Chat, and Notification Engine."
category: "system-design"
tags:
  - system-design
  - architecture
  - interview
  - blueprints
status: "published"
series: "System Design Interview Roadmap"
part: 4
createdAt: "2026-12-03T11:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** System design interviews test trade-off clarity, not memorization—know read/write ratio skew, fan-out strategies, stateful vs stateless tiers, and failure resilience across these 4 canonical architectures.

## Blueprint Comparison Matrix

| System | Primary Bottleneck | Key Architectural Choice | Core Storage / Transport |
| :--- | :--- | :--- | :--- |
| **1. URL Shortener** | 100:1 read-heavy redirects | Base62-encoded Snowflake/Counter ID (`7 chars` -> `62^7 ≈ 3.5T` URLs) + `301`/`302` cache | Redis hot cache + Postgres/DynamoDB |
| **2. Social News Feed** | Celebrity fan-out spikes | **Hybrid Fan-Out**: Push-on-write for normal users (`<10k` followers); Pull-on-read for celebrities | Redis Timeline ZSETs + Kafka fan-out workers |
| **3. Real-Time Chat** | Persistent stateful sockets + delivery order | WebSocket Gateways mapped via Redis session registry (`userId -> gatewayPod`) + per-chat sequence ID | WebSockets + Kafka + Cassandra/Postgres |
| **4. Notification System** | Third-party rate limits & bursts | Per-channel queues (**Email / SMS / Push**) + DLQ retries + user preference & dedup store | Kafka/RabbitMQ + Redis dedup + Provider Adapters |

```mermaid
flowchart LR
    Post["New Post Created"] --> Check{"Author Followers > 10k?"}
    Check -- "No (Normal User)" --> Push["Fan-Out on Write -> Push to Follower Redis Timelines"]
    Check -- "Yes (Celebrity)" --> Pull["Skip Fan-Out -> Merge Dynamically on Reader Fetch"]
```

## Interview Delivery Checklist (45-Minute Framework)

1. **Clarify Scope & Estimations (5m)**: Ask QPS, read/write ratio, latency SLA, and durability requirements.
2. **High-Level Diagram & APIs (10m)**: Define clean REST/gRPC/WebSocket contracts and core data model.
3. **Deep Dives on Bottlenecks (20m)**: Partitioning, caching, hot-key mitigation, idempotency, Outbox/DLQs.
4. **Failures & Observability (10m)**: What breaks if Redis, Kafka, or one AZ goes down?

## Recommended Sources

- [System Design Primer — Classic Solutions](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — System Design Interview Guides](https://bytebytego.com/)
