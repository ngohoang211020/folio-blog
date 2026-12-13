---
title: How do you design a caching layer? Discuss strategies, invalidation and failure modes.
topic: system-design
kind: concept
difficulty: medium
tags: [caching, redis, consistency, caffeine, cache-stampede, cdc]
order: 40
spokenAnswer: >-
  I start from the data, not the tool: how hot is it, how often does it change, and how stale is it allowed to be. A
  product description can be minutes stale, a stock level only seconds, an account balance not at all. My default
  pattern is cache-aside with Redis: read the cache, on a miss load from the database and populate with a TTL. On writes
  I update the database first and then delete the key, rather than writing the new value into the cache, because
  concurrent updates can otherwise leave an old value behind. For anything strict I add CDC-based invalidation with
  Debezium, so every committed change evicts the key even if the app crashed mid-write. Then I design for failure modes.
  Stampede, when a hot key expires and thousands of requests hit the database together, I solve with single-flight
  loading per key and early refresh. Penetration, lookups for keys that don't exist, with short negative caching or a
  bloom filter. Avalanche, many keys expiring at once or Redis dying, with TTL jitter, a small Caffeine L1 cache, and a
  circuit breaker so the database isn't flattened. And I watch hit ratio, latency and evictions, because a cache that
  hits forty percent is mostly cost.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A cache trades **consistency for latency and load reduction**. A good design states, per data type, **how stale it may be**, picks a **population pattern** (usually cache-aside), an **invalidation mechanism** (TTL + delete-on-write, optionally CDC), and explicitly handles the three classic failure modes: **stampede, penetration, avalanche**. Hot keys and the "Redis is down" scenario are where senior answers differ from junior ones.

## 1. Requirements to clarify

- Read/write ratio and QPS (caching a write-heavy table rarely pays off).
- Staleness budget per entity: catalog minutes, prices seconds, balances zero (do not cache, or cache with versioning).
- Working set size: does it fit in RAM? Zipf-like access means 10-20% of keys often serve most reads.
- Consistency expectations: read-your-own-writes for the user who just edited?
- Failure tolerance: can the database survive a cold cache?

Example: 50k reads/s, 500 writes/s on product data, 5M products × 2 KB = 10 GB. Target 95% hit rate leaves 2.5k reads/s for the database, which a Postgres primary plus replicas handles easily. Without the cache, 50k/s would need serious read scaling.

## 2. Caching layers

```mermaid
flowchart LR
  U[Client] --> B["Browser cache (Cache-Control, ETag)"]
  B --> CDN["CDN edge"]
  CDN --> APP[Service instance]
  APP --> L1["L1 in-process (Caffeine)"]
  L1 --> L2[(L2 Redis cluster)]
  L2 --> DB[(Database)]
  DB -. CDC events .-> INV[Invalidator]
  INV -. delete keys .-> L2
  INV -. pub/sub evict .-> L1
```

| Layer | Latency | Scope | Invalidation difficulty |
|---|---|---|---|
| HTTP / CDN | 0-30 ms near user | global | purge APIs, short TTL, versioned URLs |
| L1 in-process | ~100 ns | one JVM | hard to coordinate across N pods; keep TTL short |
| L2 Redis | ~0.5-1 ms | shared | delete on write |
| DB buffer pool | automatic | DB | none needed |

## 3. Population and write patterns

| Pattern | Read path | Write path | Consistency | Risk |
|---|---|---|---|---|
| **Cache-aside** | app reads cache, on miss reads DB and sets | write DB, **delete** key | eventual, small window | race on concurrent miss + write |
| Read-through | cache library loads on miss | same as aside | same | library lock-in |
| Write-through | cache serves | write cache and DB synchronously | strong-ish | slower writes, caches cold data |
| Write-behind | cache serves | write cache, flush to DB async | weak | **data loss** if cache node dies |
| Refresh-ahead | background refresh before expiry | n/a | bounded staleness | wasted work on cold keys |

### Why delete, not update, on write

Two concurrent writers: A writes DB=1, B writes DB=2, B sets cache=2, A sets cache=1. Cache now says 1 forever (until TTL). Deleting avoids ordering problems on the write side. A smaller race remains: a reader misses, reads old value 1, a writer updates DB to 2 and deletes the key, then the reader puts 1 into the cache. Mitigations: short TTL as a safety net, **delayed double delete** (delete again ~500 ms later), or **versioned values** (store the row version and only `SET` if newer, via Lua), or CDC-driven invalidation.

## 4. Java implementation

```java
@Service
public class ProductCache {
    private final StringRedisTemplate redis;
    private final ProductRepository repo;
    private final ObjectMapper json;
    // L1: small, short TTL, protects Redis from hot keys
    private final Cache<Long, Optional<ProductView>> l1 = Caffeine.newBuilder()
            .maximumSize(50_000)
            .expireAfterWrite(Duration.ofSeconds(10))
            .recordStats()
            .build();
    public Optional<ProductView> get(long id) {
        // Caffeine's get(key, loader) is atomic per key: concurrent callers for the same id
        // wait for one load instead of all hitting Redis/DB (single-flight within this JVM)
        return l1.get(id, this::loadFromL2OrDb);
    }

    private Optional<ProductView> loadFromL2OrDb(long id) {
        String key = "product:v3:" + id;                       // versioned prefix: bump on schema change
        try {
            String cached = redis.opsForValue().get(key);
            if (cached != null) return cached.equals("NULL") ? Optional.empty() : Optional.of(read(cached));
        } catch (RedisConnectionFailureException e) {
            // Redis down: fall through to DB; a circuit breaker should cap DB load
        }
        Optional<ProductView> v = repo.findView(id);           // ideally behind a circuit breaker / bulkhead
        Duration ttl = Duration.ofMinutes(10).plusSeconds(ThreadLocalRandom.current().nextInt(0, 120)); // jitter
        redis.opsForValue().set(key, v.map(this::write).orElse("NULL"),
                                v.isPresent() ? ttl : Duration.ofSeconds(30));              // negative caching
        return v;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onProductChanged(ProductChanged evt) {
        redis.delete("product:v3:" + evt.id());                // delete after commit, never before
        l1.invalidate(evt.id());                               // other pods: Redis pub/sub or short L1 TTL
    }
    // read/write helpers omitted
}
```

Spring's `@Cacheable(sync = true)` gives per-key single-flight within one JVM for providers that support it, which covers most simple cases. Across many pods you still get one load per pod; for very hot keys, add a distributed lock (`SET lock:key NX PX 3000`) or serve stale while one pod refreshes.

## 5. Failure modes deep dive

| Problem | What happens | Mitigation |
|---|---|---|
| **Stampede** (thundering herd) | hot key expires, 10k concurrent misses hit DB | single-flight per key, stale-while-revalidate, probabilistic early expiration (XFetch), never expire hot keys and refresh in background |
| **Penetration** | requests for IDs that don't exist bypass cache every time | cache negative results with short TTL, bloom filter of valid IDs, input validation |
| **Avalanche** | many keys share a TTL and expire together, or Redis restarts empty | TTL jitter, warm-up job, L1 cache, DB-side bulkhead / circuit breaker |
| **Hot key** | one key gets 100k/s, saturating one Redis shard | L1 local cache, replicate key as `key#0..N`, read from replicas |
| **Big key** | 5 MB value blocks Redis's single thread and network | split, compress, store in object storage |
| **Inconsistency** | stale reads after writes | delete after commit, CDC invalidation, versioned writes, short TTLs |

**Probabilistic early expiration**: each reader recomputes early with probability rising as expiry approaches: refresh if `now − delta × beta × ln(random()) >= expiry`, where delta is the recompute cost. One lucky request refreshes before the herd arrives.

## 6. CDC-driven invalidation

Application-level deletes are lost when the process crashes between commit and delete, or when someone updates the database directly (migrations, admin scripts). Debezium reads the Postgres WAL / MySQL binlog and emits a change event for every committed row; an invalidator consumes it and deletes the key. That gives you "every committed change eventually evicts" as a guarantee, at the cost of extra infrastructure and a lag of typically tens to hundreds of milliseconds.

```mermaid
sequenceDiagram
  participant App
  participant DB as Postgres
  participant Dbz as Debezium
  participant K as Kafka
  participant Inv as Invalidator
  participant R as Redis
  App->>DB: UPDATE product SET price=...
  DB-->>App: commit ok
  DB->>Dbz: WAL record
  Dbz->>K: product change event
  K->>Inv: consume
  Inv->>R: DEL product:v3:42
```

## 7. Redis specifics worth knowing

- Eviction policy: `allkeys-lru` or `allkeys-lfu` for pure caches; `volatile-*` if you mix cache keys with persistent data (better: don't mix).
- Redis executes commands on one main thread; avoid `KEYS *`, big `HGETALL`, unbounded `SMEMBERS`. Use `SCAN` and `UNLINK` for large deletes.
- Use Redis Cluster for sharding; hash tags `{user:42}` co-locate related keys.
- Connection client: Lettuce (Spring default) multiplexes; set command timeouts in the low milliseconds for caches.

## 8. Production story

A pricing service cached prices with a fixed 1-hour TTL, all loaded by a warm-up job at 09:00. Every day at 10:00 the entire key set expired within seconds and Postgres CPU went to 100%, timing out checkout. Adding TTL jitter (±10 minutes) spread the misses, single-flight loading cut duplicate queries per pod, and switching to CDC invalidation allowed TTLs of 6 hours with correct freshness. Hit rate rose from 92% to 99.3%, and database load dropped by roughly 8x.

## Common follow-ups

- **"How do you get read-your-own-writes?"** Delete the key synchronously in the same request after commit, or bypass cache for the writing user for a few seconds (session flag), or include the version in the response and reject older cached versions.
- **"Should you cache in the service or at the gateway?"** HTTP caching (ETag, Cache-Control) for public, user-independent responses; application caching for composed or per-user data.
- **"What do you measure?"** Hit ratio per cache, p99 latency, evictions, memory, key count, and DB QPS when the cache is cold. Caffeine `recordStats()` and Micrometer expose these.
- **"When would you not cache?"** Highly volatile, strongly consistent data (balances, inventory decrements), low-QPS data, or when the DB is already fast enough; a cache adds a consistency problem.

## Pitfalls

- Updating the cache on write instead of deleting it.
- Deleting the key before the transaction commits, so a concurrent reader re-caches the old value.
- Same TTL for everything, causing synchronized expiry.
- No timeout on Redis calls, turning a cache outage into a full outage.
- Caching per-user data in a shared CDN or under keys that forget the tenant ID.
- Forgetting key versioning, then deploying a new DTO shape that fails to deserialize old values.
