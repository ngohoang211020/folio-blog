---
title: Design a URL shortener (like bit.ly) handling 100M new URLs per month.
topic: system-design
kind: concept
difficulty: medium
tags: [system-design, hashing, caching]
order: 10
spokenAnswer: >-
  I'd clarify requirements first: create short links, redirect with low latency, optional custom aliases and expiry,
  and analytics. A hundred million writes a month is about forty writes a second, and reads are maybe a hundred times
  more, so around four thousand redirects per second, read-heavy. For the key, I'd generate a unique sixty-four-bit ID,
  from a range allocator or a Snowflake-style generator, and base62 encode it, which gives seven characters and avoids
  collision checks. Storage is a simple key-value lookup, so DynamoDB, Cassandra, or a sharded Postgres works. Redirects
  go through a CDN and a Redis cache since popular links are hot. I'd return 302 if we need analytics, and publish click
  events to Kafka asynchronously so the redirect path stays fast.
createdAt: 2026-12-13T00:00:00.000Z
---

## 1. Requirements & estimates
- Functional: shorten, redirect, custom alias, expiry, click analytics.
- Writes: 100M/month ≈ **40/s** (peak ×10). Reads 100:1 ≈ **4k/s**.
- Storage: 100M × 12 months × 5 yrs × ~500 B ≈ **3 TB**.
- Key space: base62, 7 chars = 62⁷ ≈ 3.5 trillion.

## 2. Key generation

| Option | Notes |
|---|---|
| Hash(URL) + truncate | collisions → check & retry; same URL → same code |
| **Counter/ID + base62** | no collisions; use range allocation per node (ZooKeeper/DB sequence blocks) or Snowflake |
| Pre-generated key service | fast; must avoid double hand-out |

## 3. Architecture

```mermaid
flowchart LR
  C[Client] --> CDN --> LB[Load balancer] --> API[Shortener service]
  API --> R[(Redis cache)]
  API --> DB[(KV store: code → url)]
  API -- click events --> K[[Kafka]] --> A[Analytics consumers] --> OLAP[(ClickHouse)]
```

- Redirect: cache-aside in Redis (LRU), CDN for hottest links.
- **301 vs 302**: 301 is cached by browsers (less load, lose analytics); 302 keeps analytics.
- Abuse: rate limit creation, malware URL scanning.
- Expiry: TTL attribute in store + lazy check on read.
