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
> **TL;DR:** **Cache-Aside** is the safest default pattern for relational backends: read Redis first, compute from DB on miss, write back with a **jittered TTL**, and coalesce hot-key misses to stop cache stampedes.

## Caching Strategies Compared

| Strategy | Read Path | Write Path | Risk / Sweet Spot |
| :--- | :--- | :--- | :--- |
| **Cache-Aside (Lazy)** | Check Redis -> DB on miss -> Set TTL | Write DB + `DEL` cache key | Best default; brief stale window on concurrent write |
| **Write-Through** | Read Redis | Write Redis + DB synchronously | Strong cache freshness; higher write latency |
| **Write-Behind (Back)** | Read Redis | Write Redis -> async batch DB | Extreme write speed, **risk of data loss** on Redis crash |

```mermaid
flowchart LR
    Read["GET Product"] --> Hit{"Redis Hit?"}
    Hit -- Yes --> Fast["Return < 1ms"]
    Hit -- No --> Lock["Singleflight / Coalesce Miss"]
    Lock --> DB[("Query PostgreSQL")]
    DB --> Set["SET key + Base TTL + Random Jitter"]
```

## Three Classic Cache Failure Modes & Fixes

1. **Cache Stampede (Thundering Herd)**: Add `10–20%` random jitter to TTLs (`ttl + random(0, 60s)`) and coalesce concurrent misses per key.
2. **Cache Penetration (Non-Existent IDs)**: Cache negative sentinel misses (`"__NULL__"`) with a short `30s` TTL or check a Bloom Filter so bad IDs don't hammer Postgres.
3. **Eviction Policy**: Configure Redis `maxmemory-policy allkeys-lru` (or `volatile-lru`) so Redis never crashes with OOM when memory fills.

For distributed rate limiting with Redis Lua Token Buckets, check out [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter) and [System Design Field Guide](/books/system-design-field-guide).

## Recommended Sources

- [Redis Official Docs — Caching Patterns & Eviction](https://redis.io/docs/latest/develop/use/patterns/)
- [Baeldung — Spring Boot Cache with Redis](https://www.baeldung.com/spring-boot-redis-cache)
