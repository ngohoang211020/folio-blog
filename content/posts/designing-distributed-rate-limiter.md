---
title: "Designing a Distributed Rate Limiter with Redis Lua & Token Buckets"
excerpt: "How to protect multi-region APIs from traffic bursts and race conditions. We use atomic Redis Lua scripts, sliding windows, and fail-open circuit breakers."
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

Rate limiting looks simple on one server. You keep an in-memory counter for each IP or API key. Then you reject requests above the limit. But now imagine traffic spread across dozens of API gateway pods behind a load balancer. Each pod has its own local counter, so the counts drift apart. And if you try a naive `GET` and then a `SET` in Redis, you get race conditions.

![Distributed API Gateway and Redis Topology](/api/media/images/system-architecture-sample.svg)

## Why Naive Read-Modify-Write Breaks Under Concurrency

Say two gateway pods read `remaining = 1` in the exact same millisecond. Both pods allow the request. Both decrement the value to `0`. So two requests got through when only one should have. During load spikes, one key can easily go 5 to 10 times over its quota.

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

Here's the fix. Redis runs Lua scripts atomically, on a single thread. No other command can run in the middle of your script. We also compute the token refill inside Lua with `redis.call('TIME')`. This way, every gateway pod uses the same clock source. There is no clock skew between pods.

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
> Never let a Redis timeout become a global outage for every customer. A rate limiter is defensive infrastructure. When Redis latency goes over your budget (for example, `> 15ms`), fail open. That means you let the request through. Log an alert, and fall back to a generous local limiter on each pod.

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
> Return the standard `RateLimit-Limit`, `RateLimit-Remaining`, and `Retry-After` headers. Well-behaved SDK clients can then back off cleanly. They won't keep hammering your edge.
