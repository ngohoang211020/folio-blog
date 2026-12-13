---
title: Design a distributed rate limiter for an API gateway.
topic: system-design
kind: concept
difficulty: hard
tags: [rate-limiting, redis, gateway, token-bucket, lua, resilience]
order: 20
spokenAnswer: >-
  First I clarify what we're limiting and why: protecting backends from overload, enforcing paid plan quotas, or
  stopping abuse. That decides the key, per API key, per user, per IP or per tenant and route, and the limits, say a
  hundred requests a minute with bursts. For the algorithm I usually pick token bucket, since it allows short bursts
  while holding an average rate, and it needs just two numbers per key. Sliding window counter is my second choice when
  I want smooth minute-level quotas. With dozens of gateway instances the state has to be shared, so it lives in Redis,
  and the check-and-decrement runs as one Lua script so it is atomic without locks; that costs about a millisecond. Keys
  get a TTL so memory stays bounded. Over the limit, I return 429 with Retry-After and RateLimit headers. The limiter
  must never take the API down, so if Redis is slow or unavailable I fail open to a local in-memory bucket and alert.
  At very high volume I'd batch locally and sync to Redis periodically, accepting a few percent overshoot. In
  multi-region setups I usually enforce per-region limits rather than a strict global count.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A distributed rate limiter is a **counter with a time dimension, shared by many stateless gateway nodes**. Pick the algorithm (usually **token bucket**), keep state in **Redis** updated atomically with **Lua**, return **429 + `Retry-After`**, and design for failure: the limiter must **fail open** with a local fallback, because a limiter that takes down the API has inverted its purpose.

## 1. Requirements

**Functional**
- Limit requests per key: API key, user, tenant, IP, and optionally per route or per cost unit (an expensive search costs 10 tokens).
- Multiple rules at once: 10/s burst and 10,000/day quota.
- Configurable per plan (free, pro, enterprise) without redeploys.
- Clients learn their status via headers.

**Non-functional**
- Added latency p99 < 2 ms.
- Accurate within a few percent; exact precision rarely matters.
- Highly available; never a single point of failure.
- Scale: say 500k requests/s across 50 gateway nodes, 10M distinct keys.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Limiter checks | 500k/s (one Redis round trip each, or fewer with batching) |
| State per key (token bucket) | 2 fields (~50-100 B in a Redis hash with overhead) |
| Memory for 10M active keys | ~1 GB, so a small Redis Cluster |
| Redis ops capacity | ~100k+ simple ops/s per shard, Lua scripts somewhat less, so 6-10 shards with headroom |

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

Layers matter: coarse IP limits at the edge (CDN/WAF) stop floods cheaply, the gateway enforces per-identity quotas, and individual services may keep their own concurrency limits (bulkheads) as a last line of defence.

## 4. Algorithms

| Algorithm | State per key | Burst behaviour | Accuracy | Notes |
|---|---|---|---|---|
| Fixed window counter | 1 int | up to 2x limit at window edges | low | `INCR` + `EXPIRE`, simplest |
| Sliding window log | every timestamp | exact | exact | memory O(limit) per key, too costly at scale |
| **Sliding window counter** | 2 ints | smooth | ~approximate (weighted previous window) | great for per-minute quotas |
| **Token bucket** | tokens + last refill time | allows bursts up to capacity | exact for its model | AWS API Gateway, Stripe-style |
| Leaky bucket (queue) | queue | none, constant output | exact | adds latency; good for shaping outbound calls |
| GCRA | 1 timestamp | like token bucket | exact | elegant variant used by some libraries |

**Sliding window counter**: `estimate = current_count + previous_count × (1 − elapsed_fraction_of_current_window)`. If the limit is 100/min, 30 seconds into the window, with 80 last minute and 50 so far: 50 + 80 × 0.5 = 90, allowed.

**Token bucket**: capacity `B`, refill rate `r`. On each request, add `(now − last) × r` tokens capped at `B`, then take one if available. It is lazy: no background refill thread.

## 5. Atomic token bucket in Redis

The read-modify-write must be atomic, otherwise two gateway nodes read "1 token left" and both allow. Lua scripts run atomically on the Redis server.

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

Clock source: pass the gateway's time (needs NTP-synced nodes) or call `redis.call('TIME')` inside the script for a single clock. Using Redis time avoids skew between gateways.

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

The `RateLimit-*` headers follow the IETF draft; many APIs still use `X-RateLimit-*`. Pick one and document it.

## 7. Deep dives

### Latency and Redis load

Each check is one network round trip (~0.2-1 ms in-region). At 500k/s, options to cut Redis load:

- **Local pre-aggregation**: each node keeps a local bucket and periodically (every 100 ms) reconciles with Redis by consuming a batch of tokens. Overshoot is bounded by nodes × batch size.
- **Pipelining** many keys per round trip.
- **Local deny cache**: once a key is rejected with `Retry-After: 5`, reject locally for that time without asking Redis.

### Hot keys

One giant tenant sends 50k/s through one key, which lives on one Redis shard. Shard that tenant's bucket into N sub-buckets (`rl:{tenant}:0..N-1`) each with capacity/N, chosen by request hash. Slight unfairness, much better throughput.

### Failure modes

| Failure | Behaviour | Why |
|---|---|---|
| Redis timeout / down | fail open to local limiter, alert | availability of the API beats perfect quotas |
| Redis failover (replica promoted) | some counts lost (async replication) | a brief overshoot is acceptable |
| Config service down | keep last known rules cached | rules rarely change |
| Clock skew | use Redis `TIME` in the script | one clock |

Fail **closed** only for security-critical limits, like login attempts or OTP verification, where letting traffic through is worse than an outage of that one endpoint.

### Multi-region

A strict global limit needs cross-region coordination (~50-150 ms), which is unacceptable inline. Options: divide the limit per region (each region gets limit/regions, or weighted by traffic), or count locally and asynchronously gossip usage between regions, accepting overshoot during the sync interval.

## 8. Production story

A B2B API had per-tenant limits in a single Redis primary. During a Redis failover, the gateway's Lettuce client waited on its default command timeout (several seconds) for each check, so every API call stalled and the whole platform appeared down, even though backends were healthy. The fix: a 5 ms limiter timeout, a local Bucket4j fallback sized at limit / node-count, a circuit breaker around the Redis call, and a dashboard showing fallback rate. The next failover caused a 10-second window of slightly loose limits and zero customer impact.

## 9. Trade-offs

| Decision | Option A | Option B |
|---|---|---|
| Accuracy vs latency | central Redis per request (accurate, +1 ms) | local + periodic sync (fast, overshoot) |
| Failure policy | fail open (availability) | fail closed (protection) |
| Algorithm | token bucket (bursts OK) | sliding window (smooth, quota-like) |
| Scope | per region (simple, fast) | global (accurate, slow/complex) |

## Common follow-ups

- **"Why not just Nginx `limit_req` or a gateway plugin?"** Fine for per-node or per-IP limits; it doesn't share state across a fleet unless backed by a shared store.
- **"How do you limit by cost, not count?"** Pass `cost` to the script, for example tokens = estimated rows or LLM tokens; reconcile actual cost afterward.
- **"What about concurrency limits?"** Rate limits cap requests per time; concurrency limits (semaphores, bulkheads) cap in-flight work and protect against slow backends. You usually need both.
- **"How do clients behave well?"** Honor `Retry-After`, exponential backoff with jitter, and client-side token buckets in SDKs.

## Pitfalls

- Non-atomic `GET` then `SET` from the application, which over-admits under concurrency.
- No TTL on keys, so memory grows with every IP that ever called you.
- Fixed windows at minute boundaries letting 2x bursts through.
- Default multi-second Redis client timeouts making the limiter the outage.
- Limiting only by IP: NAT and mobile carriers put thousands of users behind one address.
