---
title: "Caching Strategies, Cache Stampede & Redis Topologies"
part: "Part II: Data & Scale"
order: 2
excerpt: "Cache-aside vs write-through, protecting hot keys with singleflight coalescing, and consistent hashing across Redis shards."
status: "published"
createdAt: "2026-11-13T09:10:00.000Z"
updatedAt: "2026-11-13T09:10:00.000Z"
---

Caching turns millisecond disk queries into sub-millisecond memory reads, yet poorly designed invalidation or expiration storms can take down the exact database the cache was meant to protect.

## Cache-Aside with Singleflight Protection

When a popular key expires at peak traffic, 500 concurrent requests can simultaneously miss the cache and hammer the primary database — a **thundering herd / cache stampede**. Coalescing concurrent misses per key (`singleflight`) ensures only one backend worker queries the database.

```mermaid
flowchart TD
    Req[Read Key K] --> Redis{Redis Hit?}
    Redis -- Hit --> Return[Return Value < 1ms]
    Redis -- Miss --> SF{In-Flight Fetch Exists for K?}
    SF -- Yes --> Wait[Await Shared Promise]
    SF -- No --> DB[(Query Database Once)]
    DB --> Set[SET K with Jittered TTL]
    Set --> Wait
    Wait --> Return
```

## Calculating Safe Jittered TTL

Adding random jitter prevents thousands of keys inserted during a batch backfill from expiring at the exact same second:

$$
\text{TTL}_{\text{effective}} = \text{TTL}_{\text{base}} + \text{Uniform}(0, 0.2 \cdot \text{TTL}_{\text{base}})
$$

> [!TIP]
> For read-heavy endpoints where stale data for a few seconds is acceptable, combine **stale-while-revalidate** with background refresh so users never experience cache-miss latency spikes.
