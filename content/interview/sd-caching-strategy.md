---
title: How do you design a caching layer? Discuss strategies, invalidation and failure modes.
topic: system-design
kind: concept
difficulty: medium
tags: [caching, redis, consistency, caffeine, cache-stampede, cdc]
order: 40
spokenAnswer: >-
  I start from the data, not the tool. How hot is it? How often does it change? And how stale is it allowed to be? A
  product description can be minutes stale. A stock level, only seconds. An account balance, not at all. My default
  pattern is cache-aside with Redis. I read the cache. On a miss, I load from the database and fill the cache with a
  TTL. On writes, I update the database first and then delete the key. I don't write the new value into the cache,
  because concurrent updates could leave an old value behind. For anything strict, I add CDC-based invalidation with
  Debezium. Then every committed change evicts the key, even if the app crashed in the middle of a write. Then I design
  for failure modes. Stampede is when a hot key expires and thousands of requests hit the database together. I solve it
  with single-flight loading per key and early refresh. Penetration is lookups for keys that don't exist. I handle it
  with short negative caching or a bloom filter. Avalanche is many keys expiring at once, or Redis dying. I handle it
  with TTL jitter, a small Caffeine L1 cache, and a circuit breaker, so the database doesn't get flattened. And I watch
  hit ratio, latency, and evictions. A cache that hits forty percent of the time is mostly cost.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A cache trades **consistency for lower latency and less load**. A good design says, for each data type, **how stale it may be**. It picks a **population pattern** (usually cache-aside). It picks an **invalidation mechanism** (TTL + delete-on-write, and maybe CDC). And it handles the three classic failure modes on purpose: **stampede, penetration, avalanche**. Hot keys and the "Redis is down" case are where senior answers stand out from junior ones.

## 1. Requirements to clarify

- Read/write ratio and QPS. Caching a write-heavy table rarely pays off.
- Staleness budget per entity. Catalog: minutes. Prices: seconds. Balances: zero (don't cache, or cache with versioning).
- Working set size. Does it fit in RAM? With Zipf-like access, 10-20% of keys often serve most reads.
- Consistency needs. Should the user who just edited something read their own write?
- Failure tolerance. Can the database survive a cold cache?

Here is an example. Product data gets 50k reads/s and 500 writes/s. There are 5M products × 2 KB = 10 GB. A target hit rate of 95% leaves 2.5k reads/s for the database. A Postgres primary plus replicas handles that easily. Without the cache, 50k/s would need serious read scaling.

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

| Layer | Latency | Scope | How hard to invalidate |
|---|---|---|---|
| HTTP / CDN | 0-30 ms near the user | Global | Purge APIs, short TTL, versioned URLs |
| L1 in-process | ~100 ns | One JVM | Hard to coordinate across N pods; keep the TTL short |
| L2 Redis | ~0.5-1 ms | Shared | Delete on write |
| DB buffer pool | Automatic | DB | Nothing needed |

## 3. Population and write patterns

| Pattern | Read path | Write path | Consistency | Risk |
|---|---|---|---|---|
| **Cache-aside** | The app reads the cache; on a miss it reads the DB and sets the key | Write the DB, then **delete** the key | Eventual, with a small window | A race when a miss and a write happen at the same time |
| Read-through | The cache library loads on a miss | Same as cache-aside | Same | Lock-in to the library |
| Write-through | The cache serves | Write the cache and the DB synchronously | Close to strong | Slower writes; caches cold data |
| Write-behind | The cache serves | Write the cache, flush to the DB async | Weak | **Data loss** if a cache node dies |
| Refresh-ahead | A background refresh runs before expiry | n/a | Staleness has a limit | Wasted work on cold keys |

### Why delete, not update, on write

Take two writers at the same time. A writes DB=1. B writes DB=2. B sets cache=2. Then A sets cache=1. Now the cache says 1 forever (until the TTL). Deleting avoids ordering problems on the write side. A smaller race is still there, though. A reader misses and reads the old value 1. A writer updates the DB to 2 and deletes the key. Then the reader puts 1 into the cache. Ways to handle it: a short TTL as a safety net. Or a **delayed double delete** (delete again about 500 ms later). Or **versioned values** (store the row version and only `SET` if it is newer, using Lua). Or CDC-driven invalidation.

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

Spring's `@Cacheable(sync = true)` gives you per-key single-flight inside one JVM, for providers that support it. That covers most simple cases. Across many pods, you still get one load per pod. For very hot keys, add a distributed lock (`SET lock:key NX PX 3000`). Or serve stale data while one pod refreshes.

## 5. Failure modes deep dive

| Problem | What happens | Mitigation |
|---|---|---|
| **Stampede** (thundering herd) | A hot key expires and 10k misses hit the DB at once | Single-flight per key, stale-while-revalidate, probabilistic early expiration (XFetch), or never expire hot keys and refresh them in the background |
| **Penetration** | Requests for IDs that don't exist skip the cache every time | Cache negative results with a short TTL, a bloom filter of valid IDs, input validation |
| **Avalanche** | Many keys share a TTL and expire together, or Redis restarts empty | TTL jitter, a warm-up job, an L1 cache, a DB-side bulkhead / circuit breaker |
| **Hot key** | One key gets 100k/s and saturates one Redis shard | L1 local cache, copy the key as `key#0..N`, read from replicas |
| **Big key** | A 5 MB value blocks Redis's single thread and the network | Split it, compress it, or store it in object storage |
| **Inconsistency** | Stale reads after writes | Delete after commit, CDC invalidation, versioned writes, short TTLs |

**Probabilistic early expiration**: each reader may recompute early. The chance goes up as expiry gets closer. Refresh if `now − delta × beta × ln(random()) >= expiry`, where delta is the cost of recomputing. One lucky request refreshes the value before the herd arrives.

## 6. CDC-driven invalidation

Deletes done by the application can get lost. That happens when the process crashes between commit and delete. It also happens when someone updates the database directly (migrations, admin scripts). Debezium reads the Postgres WAL or the MySQL binlog. It emits a change event for every committed row. An invalidator consumes the event and deletes the key. This gives you a guarantee: "every committed change evicts the key, sooner or later". The cost is extra infrastructure and a lag, usually tens to hundreds of milliseconds.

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

- Eviction policy: use `allkeys-lru` or `allkeys-lfu` for pure caches. Use `volatile-*` if you mix cache keys with persistent data (better: don't mix them).
- Redis runs commands on one main thread. Avoid `KEYS *`, big `HGETALL`, and unbounded `SMEMBERS`. Use `SCAN`, and use `UNLINK` for large deletes.
- Use Redis Cluster for sharding. Hash tags like `{user:42}` keep related keys on the same shard.
- Connection client: Lettuce (the Spring default) multiplexes. For caches, set command timeouts in the low milliseconds.

## 8. Production story

A pricing service cached prices with a fixed 1-hour TTL. A warm-up job loaded all of them at 09:00. So every day at 10:00, the whole key set expired within seconds. Postgres CPU hit 100%, and checkout timed out. The team added TTL jitter (±10 minutes), which spread the misses out. Single-flight loading cut duplicate queries per pod. And a switch to CDC invalidation allowed TTLs of 6 hours with correct freshness. The hit rate rose from 92% to 99.3%. Database load dropped by about 8x.

## Common follow-ups

- **"How do you get read-your-own-writes?"** Delete the key synchronously, in the same request, after commit. Or skip the cache for the writing user for a few seconds (a session flag). Or put the version in the response and reject older cached versions.
- **"Should you cache in the service or at the gateway?"** Use HTTP caching (ETag, Cache-Control) for public responses that are the same for every user. Use application caching for composed or per-user data.
- **"What do you measure?"** Hit ratio per cache, p99 latency, evictions, memory, key count, and DB QPS when the cache is cold. Caffeine `recordStats()` and Micrometer expose these.
- **"When would you not cache?"** For very volatile data that must be strongly consistent (balances, inventory decrements). For low-QPS data. Or when the DB is already fast enough. A cache adds a consistency problem.

## Pitfalls

- Updating the cache on write instead of deleting the key.
- Deleting the key before the transaction commits. A concurrent reader then caches the old value again.
- The same TTL for everything, which makes keys expire together.
- No timeout on Redis calls. A cache outage then becomes a full outage.
- Caching per-user data in a shared CDN, or under keys that leave out the tenant ID.
- Forgetting key versioning, and then deploying a new DTO shape that can't deserialize old values.
