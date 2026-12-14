---
title: "System Design Interview Roadmap (Part 4): 4 Classic Blueprints (URL Shortener, Feed, Chat, Notifications)"
excerpt: "Short architecture blueprints and trade-offs for the 4 most common system design interviews: URL Shortener, Social Feed, Chat, and Notification Engine."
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
> **TL;DR:** System design interviews test how clearly you explain trade-offs. They don't test memorization. For these 4 classic architectures, know the read/write ratio skew, the fan-out strategies, stateful vs stateless tiers, and how each one survives failures.

## Blueprint Comparison Matrix

| System | Primary Bottleneck | Key Architectural Choice | Core Storage / Transport |
| :--- | :--- | :--- | :--- |
| **1. URL Shortener** | Redirects, with 100:1 more reads than writes | Snowflake or Counter ID encoded in Base62 (`7 chars` -> `62^7 ≈ 3.5T` URLs), plus a `301`/`302` cache | Redis hot cache + Postgres/DynamoDB |
| **2. Social News Feed** | Fan-out spikes when celebrities post | **Hybrid Fan-Out**: push on write for normal users (`<10k` followers), pull on read for celebrities | Redis Timeline ZSETs + Kafka fan-out workers |
| **3. Real-Time Chat** | Long-lived stateful sockets and delivery order | WebSocket Gateways, found through a Redis session registry (`userId -> gatewayPod`), plus a sequence ID for each chat | WebSockets + Kafka + Cassandra/Postgres |
| **4. Notification System** | Third-party rate limits and bursts | One queue per channel (**Email / SMS / Push**), DLQ retries, and a store for user preferences and dedup | Kafka/RabbitMQ + Redis dedup + Provider Adapters |

```mermaid
flowchart LR
    Post["New Post Created"] --> Check{"Author Followers > 10k?"}
    Check -- "No (Normal User)" --> Push["Fan-Out on Write -> Push to Follower Redis Timelines"]
    Check -- "Yes (Celebrity)" --> Pull["Skip Fan-Out -> Merge Dynamically on Reader Fetch"]
```

## Interview Delivery Checklist (45-Minute Framework)

1. **Clarify Scope & Estimations (5m)**: Ask about QPS, the read/write ratio, the latency SLA, and durability needs.
2. **High-Level Diagram & APIs (10m)**: Define clean REST, gRPC, or WebSocket contracts. Then sketch the core data model.
3. **Deep Dives on Bottlenecks (20m)**: Talk about partitioning, caching, handling hot keys, idempotency, and Outbox/DLQs.
4. **Failures & Observability (10m)**: Ask yourself: what breaks if Redis, Kafka, or one AZ goes down?

## Recommended Sources

- [System Design Primer — Classic Solutions](https://github.com/donnemartin/system-design-primer)
- [ByteByteGo — System Design Interview Guides](https://bytebytego.com/)
