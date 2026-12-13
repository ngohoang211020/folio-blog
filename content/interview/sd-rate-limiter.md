---
title: Design a distributed rate limiter for an API gateway.
topic: system-design
kind: concept
difficulty: hard
tags: [rate-limiting, redis, gateway]
order: 20
spokenAnswer: >-
  I'd first agree on what to limit: per user, per API key or per IP, and per endpoint, with limits like a hundred
  requests per minute. For the algorithm I usually pick token bucket, because it allows short bursts while enforcing an
  average rate, or sliding window counter for smoother limits. For a distributed setup with many gateway instances, the
  state lives in Redis, and I update it atomically with a Lua script so read and write happen in one step. Keys have a
  TTL so memory stays bounded. When over the limit I return 429 with Retry-After and rate limit headers. For resilience,
  if Redis is down I fail open with a local in-memory limiter, so the limiter never takes the whole API down. For very
  high traffic I can do local pre-aggregation and sync to Redis periodically, trading a bit of accuracy for latency.
createdAt: 2026-12-13T00:00:00.000Z
---

## Algorithms

| Algorithm | Pros | Cons |
|---|---|---|
| Fixed window counter | simple | 2× burst at window edges |
| Sliding window log | exact | memory per request |
| **Sliding window counter** | smooth, O(1) memory | approximate |
| **Token bucket** | allows bursts, simple | 2 values per key |
| Leaky bucket | smooth output | adds queueing latency |

## Token bucket in Redis (atomic Lua)

```lua
-- KEYS[1]=bucket, ARGV: capacity, refill_per_sec, now_ms
local b = redis.call('HMGET', KEYS[1], 'tokens', 'ts')
local cap, rate, now = tonumber(ARGV[1]), tonumber(ARGV[2]), tonumber(ARGV[3])
local tokens = tonumber(b[1]) or cap
local ts = tonumber(b[2]) or now
tokens = math.min(cap, tokens + (now - ts) / 1000 * rate)
local allowed = tokens >= 1
if allowed then tokens = tokens - 1 end
redis.call('HSET', KEYS[1], 'tokens', tokens, 'ts', now)
redis.call('PEXPIRE', KEYS[1], math.ceil(cap / rate * 1000))
return allowed and 1 or 0
```

## Design points
- Placement: API gateway / sidecar; key = `tenant:{id}:{route}`.
- Response: `429` + `Retry-After`, `RateLimit-Limit/Remaining/Reset` headers.
- Redis Cluster: hash tags to keep a key on one shard; ~1 ms hop.
- Failure: **fail open** with local limiter (Bucket4j / Resilience4j) + alert.
- Multi-region: per-region limits or async global sync (accept small overshoot).
