---
title: "Caching Strategies, Cache Stampede & Redis Topologies"
part: "Part II: Data & Scale"
order: 2
excerpt: "Cache-aside vs write-through, how to protect hot keys with singleflight, and consistent hashing across Redis shards."
status: "published"
createdAt: "2026-11-13T09:10:00.000Z"
updatedAt: "2026-11-13T09:10:00.000Z"
---

A cache turns a disk query that takes milliseconds into a memory read that takes less than one. But there is a catch. Bad invalidation, or many keys expiring at once, can take down the very database the cache was supposed to protect.

## Cache-Aside with Singleflight Protection

Picture a popular key that expires at peak traffic. Now 500 concurrent requests miss the cache at the same time. All of them hit the primary database hard. We call this a **thundering herd / cache stampede**. The fix is to group concurrent misses for the same key (`singleflight`). Then only one backend worker queries the database.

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

A batch backfill can insert thousands of keys at once. Without jitter, they all expire in the same second. Random jitter spreads them out:

$$
\text{TTL}_{\text{effective}} = \text{TTL}_{\text{base}} + \text{Uniform}(0, 0.2 \cdot \text{TTL}_{\text{base}})
$$

> [!TIP]
> Some read-heavy endpoints can accept data that is a few seconds old. For these, use **stale-while-revalidate** together with a background refresh. This way, users never see latency spikes from cache misses.
