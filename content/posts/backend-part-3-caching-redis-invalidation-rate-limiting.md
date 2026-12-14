---
title: "Backend Engineering Essentials (Part 3): Redis Caching, Stampede Defense & Rate Limiting"
excerpt: "Choosing Cache-Aside vs Write-Through, preventing thundering-herd cache stampedes with singleflight + jittered TTLs, and Redis data structure patterns."
category: "backend"
tags:
  - redis
  - caching
  - rate-limiting
  - performance
status: "published"
series: "Backend Engineering Essentials"
part: 3
createdAt: "2026-12-03T10:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** For relational backends, **Cache-Aside** is the safest default pattern. You read Redis first. On a miss, you load the data from the DB. You write it back with a **jittered TTL** (a TTL with a small random extra). And for hot keys, you merge concurrent misses into one DB call, so you avoid a cache stampede.

## Caching Strategies Compared

| Strategy | Read Path | Write Path | Risk / Sweet Spot |
| :--- | :--- | :--- | :--- |
| **Cache-Aside (Lazy)** | Check Redis, go to DB on a miss, then set a TTL | Write the DB, then `DEL` the cache key | Best default; data can be stale for a short time during concurrent writes |
| **Write-Through** | Read Redis | Write Redis and DB together, synchronously | Cache stays fresh; writes are slower |
| **Write-Behind (Back)** | Read Redis | Write Redis, then batch writes to the DB async | Very fast writes, but **you can lose data** if Redis crashes |

```mermaid
flowchart LR
    Read["GET Product"] --> Hit{"Redis Hit?"}
    Hit -- Yes --> Fast["Return < 1ms"]
    Hit -- No --> Lock["Singleflight / Coalesce Miss"]
    Lock --> DB[("Query PostgreSQL")]
    DB --> Set["SET key + Base TTL + Random Jitter"]
```

## Three Classic Cache Failure Modes & Fixes

1. **Cache Stampede (Thundering Herd)**: Many keys expire at the same moment, and all requests hit the DB at once. To fix this, add `10–20%` random jitter to your TTLs (`ttl + random(0, 60s)`). Also merge concurrent misses for the same key into one load.
2. **Cache Penetration (Non-Existent IDs)**: Requests ask for IDs that do not exist, so the cache never helps. Cache these misses as a negative marker (`"__NULL__"`) with a short `30s` TTL. Or check a Bloom Filter first. Either way, bad IDs don't hammer Postgres.
3. **Eviction Policy**: Set Redis `maxmemory-policy allkeys-lru` (or `volatile-lru`). Then Redis evicts old keys when memory fills up, instead of crashing with OOM.

Want distributed rate limiting with Redis Lua Token Buckets? Check out [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter) and [System Design Field Guide](/books/system-design-field-guide).

## Recommended Sources

- [Redis Official Docs — Caching Patterns & Eviction](https://redis.io/docs/latest/develop/use/patterns/)
- [Baeldung — Spring Boot Cache with Redis](https://www.baeldung.com/spring-boot-redis-cache)
