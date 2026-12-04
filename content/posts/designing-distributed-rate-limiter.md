---
title: "Designing a Distributed Rate Limiter with Redis Lua & Token Buckets"
excerpt: "How to protect multi-region APIs against burst traffic and race conditions using atomic Redis Lua scripts, sliding windows, and fail-open circuit breakers."
category: "backend"
tags:
  - redis
  - rate-limiting
  - distributed-systems
  - java
coverImage: "/api/media/images/system-architecture-sample.svg"
status: "published"
featured: true
createdAt: "2026-11-28T09:00:00.000Z"
updatedAt: "2026-12-01T10:30:00.000Z"
---

Rate limiting looks simple on a single server: keep an in-memory counter per IP or API key and reject requests above the threshold. Once traffic spreads across dozens of API gateway pods behind a load balancer, local counters diverge and a naive `GET` followed by `SET` in Redis introduces race conditions.

![Distributed API Gateway and Redis Topology](/api/media/images/system-architecture-sample.svg)

## Why Naive Read-Modify-Write Breaks Under Concurrency

If two gateway pods read `remaining = 1` at the exact same millisecond, both pods allow the request and decrement to `0`. Under load spikes, a single key can easily leak 5–10× its quota.

```mermaid
sequenceDiagram
    autonumber
    participant C as Client
    participant GW as API Gateway
    participant R as Redis Cluster
    participant App as Upstream Service

    C->>GW: GET /v1/orders (API Key)
    GW->>R: EVALSHA token_bucket_sha key, capacity, rate, now
    alt Tokens Available >= 1
        R-->>GW: [allowed=1, remaining=14]
        GW->>App: Forward request
        App-->>GW: 200 OK
        GW-->>C: 200 OK + X-RateLimit-Remaining: 14
    else Bucket Empty
        R-->>GW: [allowed=0, retry_after_ms=420]
        GW-->>C: 429 Too Many Requests
    end
```

## Atomic Token Bucket in Redis Lua

Redis executes Lua scripts atomically on a single thread. By computing token refill inside Lua using `redis.call('TIME')`, every gateway pod shares a consistent clock source without clock skew.

```lua
-- KEYS[1]: bucket key (e.g., rl:apikey:42)
-- ARGV[1]: max capacity
-- ARGV[2]: refill rate (tokens per second)
-- ARGV[3]: requested tokens (usually 1)
local key = KEYS[1]
local capacity = tonumber(ARGV[1])
local refill_rate = tonumber(ARGV[2])
local requested = tonumber(ARGV[3])

local time = redis.call("TIME")
local now_ms = tonumber(time[1]) * 1000 + math.floor(tonumber(time[2]) / 1000)

local bucket = redis.call("HMGET", key, "tokens", "last_refill")
local tokens = tonumber(bucket[1])
local last_refill = tonumber(bucket[2])

if tokens == nil then
  tokens = capacity
  last_refill = now_ms
else
  local elapsed_sec = math.max(0, (now_ms - last_refill) / 1000.0)
  tokens = math.min(capacity, tokens + elapsed_sec * refill_rate)
  last_refill = now_ms
end

local allowed = 0
if tokens >= requested then
  tokens = tokens - requested
  allowed = 1
end

redis.call("HMSET", key, "tokens", tokens, "last_refill", last_refill)
local ttl_sec = math.ceil(capacity / refill_rate) * 2
redis.call("EXPIRE", key, ttl_sec)

return { allowed, math.floor(tokens) }
```

## Fail-Open Decision Path in Production

> [!WARNING]
> Never let a Redis timeout turn into a global outage for every customer. Rate limiters are defensive infrastructure: when Redis latency crosses your budget (for example, `> 15ms`), fail open and log an alert while falling back to a generous local per-pod limiter.

```mermaid
flowchart TD
    Req[Incoming API Request] --> CheckL1{Blocked in Local Deny Cache?}
    CheckL1 -- Yes --> Reject429[Return 429 Immediately]
    CheckL1 -- No --> CallRedis[Call Redis EVALSHA timeout=15ms]
    CallRedis -- Allowed --> Allow[Forward to Upstream]
    CallRedis -- Denied --> CacheDeny[Cache Local Deny for 200ms] --> Reject429
    CallRedis -- Redis Timeout --> Fallback[Log Metric + Local Emergency Limiter] --> Allow
```

### Java Gateway Integration Sketch

```java
public record RateLimitDecision(boolean allowed, long remaining) {}

public RateLimitDecision checkQuota(String apiKey, int capacity, double refillPerSec) {
    try {
        List<Long> result = redisTemplate.execute(
            tokenBucketScript,
            List.of("rl:" + apiKey),
            String.valueOf(capacity),
            String.valueOf(refillPerSec),
            "1"
        );
        if (result == null || result.size() < 2) {
            return new RateLimitDecision(true, capacity);
        }
        return new RateLimitDecision(result.get(0) == 1L, result.get(1));
    } catch (Exception ex) {
        meterRegistry.counter("ratelimiter.redis.fallback").increment();
        return new RateLimitDecision(true, 1);
    }
}
```

> [!TIP]
> Return standard `RateLimit-Limit`, `RateLimit-Remaining`, and `Retry-After` headers so well-behaved SDK clients back off cleanly instead of hammering your edge.
