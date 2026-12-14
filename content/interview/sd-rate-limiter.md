---
title: Design a distributed rate limiter for an API gateway.
topic: system-design
kind: concept
difficulty: hard
tags: [rate-limiting, redis, gateway, token-bucket, lua, resilience]
order: 20
spokenAnswer: >-
  First I clarify what we are limiting and why. Is it to protect backends from overload, to enforce paid plan quotas,
  or to stop abuse? That decides the key. It could be per API key, per user, per IP, or per tenant and route. It also
  decides the limits, say a hundred requests a minute with bursts. For the algorithm, I usually pick token bucket. It
  allows short bursts while it holds an average rate, and it needs just two numbers per key. Sliding window counter is
  my second choice, when I want smooth quotas at the minute level. With dozens of gateway instances, the state has to
  be shared. So it lives in Redis. The check and decrement runs as one Lua script, so it is atomic without locks. That
  costs about a millisecond. Keys get a TTL, so memory stays bounded. When a client is over the limit, I return 429
  with Retry After and RateLimit headers. The limiter must never take the API down. So if Redis is slow or down, I
  fail open to a local in memory bucket and send an alert. At very high volume, I would batch locally and sync to
  Redis from time to time, and accept a few percent of overshoot. In multi region setups, I usually enforce limits per
  region instead of a strict global count.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A distributed rate limiter is a **counter with a time dimension, shared by many stateless gateway nodes**. Pick the algorithm (usually **token bucket**). Keep the state in **Redis** and update it atomically with **Lua**. Return **429 + `Retry-After`**. And design for failure. The limiter must **fail open** with a local fallback. A limiter that takes down the API does the opposite of its job.

## 1. Requirements

**Functional**
- Limit requests per key: API key, user, tenant, or IP. Optionally also per route or per cost unit (an expensive search costs 10 tokens).
- Support several rules at once: a 10/s burst and a 10,000/day quota.
- Make limits configurable per plan (free, pro, enterprise) without a redeploy.
- Let clients learn their status through headers.

**Non-functional**
- Added latency p99 < 2 ms.
- Accurate within a few percent. Exact precision rarely matters.
- Highly available. It must never be a single point of failure.
- Scale: say 500k requests/s across 50 gateway nodes, with 10M distinct keys.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Limiter checks | 500k/s (one Redis round trip each, or fewer with batching) |
| State per key (token bucket) | 2 fields (~50-100 B in a Redis hash, with overhead) |
| Memory for 10M active keys | ~1 GB, so a small Redis Cluster is enough |
| Redis ops capacity | ~100k+ simple ops/s per shard, a bit less for Lua scripts, so 6-10 shards with headroom |

## 3. Where the limiter lives

```mermaid
flowchart LR
  C[Clients] --> E["Edge / WAF (coarse IP limits)"]
  E --> G1[Gateway node 1]
  E --> G2[Gateway node N]
  G1 --> L1["Local bucket (fallback + pre-check)"]
  G1 --> RL[(Redis Cluster: limiter state)]
  G2 --> RL
  CFG[(Rules config)] -. push .-> G1
  CFG -. push .-> G2
  G1 --> S[Backend services]
  G2 --> S
```

Layers matter. Coarse IP limits at the edge (CDN/WAF) stop floods cheaply. The gateway enforces per-identity quotas. And single services may keep their own concurrency limits (bulkheads) as a last line of defense.

## 4. Algorithms

| Algorithm | State per key | Burst behavior | Accuracy | Notes |
|---|---|---|---|---|
| Fixed window counter | 1 int | up to 2x the limit at window edges | low | `INCR` + `EXPIRE`, the simplest |
| Sliding window log | every timestamp | exact | exact | memory O(limit) per key, too costly at scale |
| **Sliding window counter** | 2 ints | smooth | ~approximate (weighted previous window) | great for per-minute quotas |
| **Token bucket** | tokens + last refill time | allows bursts up to capacity | exact for its model | AWS API Gateway, Stripe-style |
| Leaky bucket (queue) | queue | none, constant output | exact | adds latency; good for shaping outbound calls |
| GCRA | 1 timestamp | like token bucket | exact | a neat variant that some libraries use |

**Sliding window counter**: `estimate = current_count + previous_count × (1 − elapsed_fraction_of_current_window)`. Here is an example. The limit is 100/min. You are 30 seconds into the window. Last minute had 80 requests, and this one has 50 so far. So 50 + 80 × 0.5 = 90, and the request is allowed.

**Token bucket**: it has capacity `B` and refill rate `r`. On each request, add `(now − last) × r` tokens, capped at `B`. Then take one token if one is available. It is lazy, so there is no background refill thread.

## 5. Atomic token bucket in Redis

The read-modify-write must be atomic. Otherwise two gateway nodes both read "1 token left" and both allow the request. Lua scripts run atomically on the Redis server.

```lua
-- KEYS[1] = bucket key; ARGV: capacity, refill_per_sec, now_ms, cost
local cap  = tonumber(ARGV[1])
local rate = tonumber(ARGV[2])
local now  = tonumber(ARGV[3])
local cost = tonumber(ARGV[4])
local b = redis.call('HMGET', KEYS[1], 'tokens', 'ts')
local tokens = tonumber(b[1]) or cap
local ts     = tonumber(b[2]) or now
tokens = math.min(cap, tokens + math.max(0, now - ts) / 1000 * rate)
local allowed = 0
local retry_ms = 0
if tokens >= cost then
  tokens = tokens - cost
  allowed = 1
else
  retry_ms = math.ceil((cost - tokens) / rate * 1000)
end
redis.call('HSET', KEYS[1], 'tokens', tokens, 'ts', now)
redis.call('PEXPIRE', KEYS[1], math.ceil(cap / rate * 1000) + 1000)
return { allowed, math.floor(tokens), retry_ms }
```

Clock source: you can pass the gateway's time (the nodes then need NTP sync). Or you can call `redis.call('TIME')` inside the script, so there is a single clock. Redis time avoids clock skew between gateways.

## 6. Java integration (Spring Cloud Gateway style)

```java
@Component
public class RateLimitFilter implements GlobalFilter, Ordered {
    private final ReactiveStringRedisTemplate redis;
    private final RedisScript<List<Long>> script;            // the Lua above
    private final RuleResolver rules;                          // plan → capacity, rate
    private final LocalLimiter fallback;                       // in-memory token buckets (e.g. Bucket4j)
    private final MeterRegistry metrics;

    @Override
    public Mono<Void> filter(ServerWebExchange ex, GatewayFilterChain chain) {
        String apiKey = ex.getRequest().getHeaders().getFirst("X-Api-Key");
        Rule rule = rules.resolve(apiKey, ex.getRequest().getPath().value());
        String key = "rl:{" + apiKey + "}:" + rule.id();       // hash tag keeps related keys on one shard
        List<String> args = List.of(String.valueOf(rule.capacity()), String.valueOf(rule.ratePerSec()),
                                    String.valueOf(System.currentTimeMillis()), "1");

        return redis.execute(script, List.of(key), args).next()
            .timeout(Duration.ofMillis(5))                       // limiter must be fast or skipped
            .map(r -> new Decision(r.get(0) == 1L, r.get(1), r.get(2)))
            .onErrorResume(e -> {                                // fail open with local approximation
                metrics.counter("ratelimit.fallback").increment();
                return Mono.just(fallback.tryConsume(key, rule));
            })
            .flatMap(d -> {
                var h = ex.getResponse().getHeaders();
                h.add("RateLimit-Limit", String.valueOf(rule.capacity()));
                h.add("RateLimit-Remaining", String.valueOf(d.remaining()));
                if (d.allowed()) return chain.filter(ex);
                ex.getResponse().setStatusCode(HttpStatus.TOO_MANY_REQUESTS);
                h.add(HttpHeaders.RETRY_AFTER, String.valueOf(Math.max(1, d.retryMs() / 1000)));
                return ex.getResponse().setComplete();
            });
    }

    @Override public int getOrder() { return -100; }           // run before routing
    record Decision(boolean allowed, long remaining, long retryMs) {}
}
```

The `RateLimit-*` headers follow the IETF draft. Many APIs still use `X-RateLimit-*`. Pick one and document it.

## 7. Deep dives

### Latency and Redis load

Each check is one network round trip (~0.2-1 ms in the same region). At 500k/s, here are ways to cut the load on Redis:

- **Local pre-aggregation**: each node keeps a local bucket. Every 100 ms or so, it syncs with Redis by consuming a batch of tokens. The overshoot is at most nodes × batch size.
- **Pipelining**: send many keys in one round trip.
- **Local deny cache**: once a key is rejected with `Retry-After: 5`, reject it locally for that time. Don't ask Redis.

### Hot keys

Say one giant tenant sends 50k/s through one key. That key lives on one Redis shard. Split that tenant's bucket into N sub-buckets (`rl:{tenant}:0..N-1`), each with capacity/N. Pick the sub-bucket by request hash. It is slightly unfair, but throughput is much better.

### Failure modes

| Failure | Behavior | Why |
|---|---|---|
| Redis timeout / down | fail open to the local limiter, and alert | API availability beats perfect quotas |
| Redis failover (replica promoted) | some counts are lost (async replication) | a short overshoot is acceptable |
| Config service down | keep the last known rules cached | rules rarely change |
| Clock skew | use Redis `TIME` in the script | one clock |

Fail **closed** only for security-critical limits, like login attempts or OTP checks. There, letting traffic through is worse than an outage of that one endpoint.

### Multi-region

A strict global limit needs coordination across regions (~50-150 ms). That is too slow to do inline. You have two options. Split the limit per region (each region gets limit/regions, or a share weighted by traffic). Or count locally and share usage between regions asynchronously (gossip). Then you accept some overshoot during the sync interval.

## 8. Production story

A B2B API kept its per-tenant limits in a single Redis primary. During a Redis failover, the gateway's Lettuce client waited for its default command timeout (several seconds) on every check. So every API call stalled. The whole platform looked down, even though the backends were healthy. The fix had four parts: a 5 ms limiter timeout, a local Bucket4j fallback sized at limit / node-count, a circuit breaker around the Redis call, and a dashboard that shows the fallback rate. The next failover caused a 10-second window of slightly loose limits. Customers saw no impact.

## 9. Trade-offs

| Decision | Option A | Option B |
|---|---|---|
| Accuracy vs latency | central Redis per request (accurate, +1 ms) | local + periodic sync (fast, some overshoot) |
| Failure policy | fail open (availability) | fail closed (protection) |
| Algorithm | token bucket (bursts OK) | sliding window (smooth, quota-like) |
| Scope | per region (simple, fast) | global (accurate, slow and complex) |

## Common follow-ups

- **"Why not just Nginx `limit_req` or a gateway plugin?"** That is fine for per-node or per-IP limits. But it doesn't share state across a fleet unless a shared store backs it.
- **"How do you limit by cost, not count?"** Pass `cost` to the script. For example, tokens = estimated rows or LLM tokens. Reconcile the actual cost afterward.
- **"What about concurrency limits?"** Rate limits cap requests per unit of time. Concurrency limits (semaphores, bulkheads) cap in-flight work and protect you from slow backends. You usually need both.
- **"How do clients behave well?"** They honor `Retry-After`, use exponential backoff with jitter, and use client-side token buckets in SDKs.

## Pitfalls

- A non-atomic `GET` then `SET` from the application. It lets in too many requests under concurrency.
- No TTL on keys, so memory grows with every IP that ever called you.
- Fixed windows at minute boundaries that let 2x bursts through.
- Default multi-second Redis client timeouts, which turn the limiter into the outage.
- Limiting only by IP. NAT and mobile carriers put thousands of users behind one address.
