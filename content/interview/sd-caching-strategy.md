---
title: How do you design a caching layer? Discuss strategies, invalidation and failure modes.
topic: system-design
kind: concept
difficulty: medium
tags: [caching, redis, consistency]
order: 40
spokenAnswer: >-
  The default pattern is cache-aside: read from Redis, on a miss read the database and populate the cache with a TTL.
  On writes I update the database and then delete the cache key rather than updating it, which avoids races that leave
  stale values. Write-through and write-behind exist, but write-behind risks data loss. The hard parts are failure modes.
  Cache stampede, when a hot key expires and thousands of requests hit the database at once: I use request coalescing or a
  lock per key, and early probabilistic refresh. Cache penetration, requests for keys that don't exist: cache the null
  result briefly or use a bloom filter. Avalanche, many keys expiring together: add jitter to TTLs. And I always decide
  explicitly how stale data is allowed to be, since a cache trades consistency for latency.
createdAt: 2026-12-13T00:00:00.000Z
---

## Patterns

| Pattern | Read | Write | Note |
|---|---|---|---|
| **Cache-aside** | app checks cache → DB on miss | write DB → **delete** key | default |
| Read-through | cache loads from DB | — | library-managed |
| Write-through | — | write cache + DB synchronously | consistent, slower writes |
| Write-behind | — | write cache, flush async | fast, risk of loss |

## Failure modes

| Problem | Mitigation |
|---|---|
| **Stampede** (hot key expires) | single-flight / per-key lock, stale-while-revalidate, probabilistic early expiry |
| **Penetration** (non-existent keys) | cache negative results short TTL, bloom filter |
| **Avalanche** (mass expiry / Redis down) | TTL jitter, multi-level cache (Caffeine L1 + Redis L2), circuit breaker |
| Hot key | local L1 cache, key replication |
| Inconsistency | delete-after-write, CDC-driven invalidation (Debezium), versioned keys |

```java
@Cacheable(cacheNames = "product", key = "#id", sync = true)  // sync=true → single-flight per key
public ProductView get(long id) { ... }
```

**Senior signal:** state the staleness budget per data type (prices: seconds; catalog: minutes) and measure hit ratio.
