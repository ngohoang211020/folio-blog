---
title: "Distributed cache invalidation: you update the DB and delete the Redis key, yet stale data ends up cached under high concurrency. Why, and how do you prevent it?"
topic: system-design
kind: concept
difficulty: hard
tags: [scenario, caching, redis, race-condition, cache-aside, cdc, consistency]
order: 60
spokenAnswer: >-
  This is the classic race in cache-aside. Thread A gets a cache miss and reads the old row from the database. Before A
  writes that value into Redis, thread B updates the row, commits and deletes the key. Then A finally runs its SET, so
  the old value lands in the cache after the delete and stays there until the TTL expires. Reading from a replica makes
  the window much bigger because of replication lag, and so does a GC pause in A. Updating first and deleting second is
  the right order, but it only narrows the race, it does not remove it. My defenses go from cheap to strong. First, every
  key gets a TTL with jitter, so staleness is bounded no matter what. Second, I make the cache write conditional, either
  with a version column and a small Lua script that only accepts a newer version, or with a lease token that a delete
  invalidates, which is the idea Facebook described for memcache. Third, for data that really matters I drive
  invalidation from CDC, Debezium reading the WAL, so deletes happen after commit and in commit order. Delayed double
  delete is a cheap heuristic in between. And for hot keys I add single-flight loading so only one thread repopulates.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Cache-aside ("read: miss, load from DB, SET; write: UPDATE DB, then DEL key") is **not atomic across two systems**. A slow reader can load an old value *before* a write and store it *after* the write's delete. The delete has already happened, so nobody removes the stale entry; it lives until the TTL. Ordering alone cannot make the window zero. You either **bound** staleness (TTL), **reject** stale writes (versions or leases), or **serialize** invalidation behind the commit log (CDC). A senior answer explains the race precisely, names the amplifiers (replicas, GC pauses, slow loaders, hot keys), and picks a mitigation proportional to how expensive stale data is for that particular key.

## The race, step by step

```mermaid
sequenceDiagram
  participant A as Thread A (reader)
  participant B as Thread B (writer)
  participant DB as PostgreSQL
  participant R as Redis
  A->>R: GET user:1 (miss)
  A->>DB: SELECT returns v1
  Note over A: GC pause or slow mapping
  B->>DB: UPDATE to v2, COMMIT
  B->>R: DEL user:1
  A->>R: SET user:1 = v1
  Note over R: stale v1 cached until TTL
```

Why this is not just theoretical:

- **Read replicas.** If A reads from a replica with 200 ms of lag, the "read old value" step can happen well after B committed. The window grows from microseconds to the replication lag.
- **Stop-the-world pauses.** A 20 to 50 ms young-generation pause or a long safepoint between the SELECT and the SET is enough.
- **Expensive loaders.** If populating the entry means three queries plus mapping, the window is the full loader duration.
- **Hot keys.** Thousands of reads per second on one key means a reader is almost always mid-load when a write happens.

### Why not "delete, then update"?

That ordering is worse. After B deletes, a reader misses, reads v1 (B has not committed yet), and caches v1 *before* B's update lands. Now the stale value is there and no further delete is coming. "Update DB, then delete cache" is the right order; it only fails in the rarer interleaving above.

### Why not "update the cache instead of deleting"?

Two concurrent writers can commit in order W1, W2 but SET in order W2, W1, leaving W1's value cached forever (until TTL). Delete is idempotent and order-insensitive, which is why delete-on-write is the default. Write-through updates are only safe if writes are serialized per key, or the SET is versioned.

## Mitigations compared

| Technique | How it works | Guarantee | Cost / caveat |
|---|---|---|---|
| TTL with jitter | Every key expires, e.g. 5 min plus up to 10% random | Bounded staleness | Still wrong for up to TTL |
| Delayed double delete | DEL after commit, DEL again 0.5 to 1 s later | Probabilistic | Heuristic delay; misses very slow readers |
| Versioned conditional SET | Store a version; Lua only writes if newer | Monotonic per key | Needs a version column |
| Lease / token (memcache style) | Miss gets a token; DEL invalidates it; SET needs a valid token | Stale SET rejected | Custom protocol, more round trips |
| CDC invalidation | Debezium reads WAL, consumer DELs in commit order | Ordered, after-commit | Kafka Connect infra, small lag |
| Read from primary on miss | Loader always reads the primary | Removes replica-lag variant | More primary load |
| Single-flight loading | One loader per key at a time | Fewer concurrent loaders | Doesn't close the race alone |

## Versioned writes with Lua (strong and cheap)

Keep a monotonically increasing version in the row (JPA `@Version` or a DB-generated `updated_at`). The cache only accepts a value whose version is higher than the one it already holds. Crucially, the **writer also records the new version** rather than only deleting, so a late reader carrying an older version is rejected.

```lua
-- KEYS[1] = cache key, ARGV[1] = version, ARGV[2] = payload, ARGV[3] = ttl ms
local cur  = redis.call('HGET', KEYS[1], 'v')
local data = redis.call('HGET', KEYS[1], 'data')
local newer = (not cur) or tonumber(ARGV[1]) > tonumber(cur)
-- a real value with the SAME version may replace a tombstone (empty data)
local fillsTombstone = cur and data == '' and ARGV[2] ~= '' and tonumber(ARGV[1]) == tonumber(cur)
if newer or fillsTombstone then
  redis.call('HSET', KEYS[1], 'v', ARGV[1], 'data', ARGV[2])
  redis.call('PEXPIRE', KEYS[1], ARGV[3])
  return 1
end
return 0
```

```java
@Service
@RequiredArgsConstructor
public class UserCache {
    private static final RedisScript<Long> SET_IF_NEWER =
            RedisScript.of(new ClassPathResource("lua/set-if-newer.lua"), Long.class);

    private final StringRedisTemplate redis;
    private final UserRepository repo;       // routed to the PRIMARY datasource
    private final ObjectMapper json;

    public UserView get(long id) {
        String key = "user:" + id;
        Object cached = redis.opsForHash().get(key, "data");
        if (cached != null && !cached.toString().isEmpty()) return read(cached.toString());

        User u = repo.findById(id).orElseThrow();
        UserView view = UserView.from(u);
        putIfNewer(key, u.getVersion(), write(view));
        return view;
    }

    /** Runs after commit, e.g. from @TransactionalEventListener(phase = AFTER_COMMIT). */
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onUserUpdated(UserUpdated evt) {
        // Write a tombstone carrying the NEW version instead of a plain DEL:
        // a late reader with an older version can no longer overwrite it.
        putIfNewer("user:" + evt.id(), evt.version(), "");
    }

    private void putIfNewer(String key, long version, String payload) {
        long ttlMs = Duration.ofMinutes(5).toMillis()
                + ThreadLocalRandom.current().nextLong(30_000);   // jitter avoids mass expiry
        redis.execute(SET_IF_NEWER, List.of(key),
                Long.toString(version), payload, Long.toString(ttlMs));
    }
    // read()/write() wrap the ObjectMapper
}
```

The empty payload is a tombstone: readers treat it as a miss and reload. A reload carrying the same version as the tombstone is allowed to fill it (that is the `fillsTombstone` branch), while a late reader carrying an older version is rejected. That single rule is what closes the race, so cover it with a unit test against a real Redis (Testcontainers).

## Leases (the memcache paper idea)

Facebook's "Scaling Memcache at Facebook" paper hands a **lease token** to a client on a miss. A delete on that key invalidates outstanding leases, so a SET carrying an old token is rejected. Leases also rate-limit loaders: other clients missing during an active lease are told to wait briefly and retry instead of stampeding the database. In Redis you can approximate it with `SET lease:user:1 <uuid> NX PX 3000` and a Lua script that checks the token on SET and removes the lease on invalidation.

## CDC-driven invalidation

```mermaid
flowchart LR
  APP["Write service"] -->|"UPDATE + COMMIT"| PG[("PostgreSQL WAL")]
  PG --> DBZ["Debezium connector"]
  DBZ --> K[["Kafka topic users.cdc"]]
  K --> INV["Invalidator consumer"]
  INV -->|"DEL or versioned SET"| R[("Redis")]
```

The application stops deleting keys itself. Debezium reads the write-ahead log through a logical replication slot, so it only sees **committed** changes, in commit order (per partition when keyed by primary key). Benefits: a crashed app instance cannot "forget" to invalidate, and every other writer (batch jobs, migrations, a DBA's hotfix SQL, another service) triggers invalidation too. Costs: Kafka Connect to run, slot monitoring (an abandoned slot retains WAL and can fill the disk), and invalidation lag of tens to hundreds of milliseconds. CDC alone does not close the slow-reader race, so combine it with versions or a second delayed delete.

## Production story

An e-commerce team cached product prices with a 1-hour TTL. During a flash sale they repriced 2,000 SKUs; support tickets showed customers seeing the old price on product pages but the new price at checkout, which read the database. Root cause: the catalog loader read from a replica lagging 1 to 2 seconds under sale load, and the price keys were so hot that some reader was always mid-load during the update. The fix was rolled out in three steps: loaders for price keys switched to the primary, the TTL dropped to 5 minutes with jitter, and price entries moved to versioned SETs using the row version. The checkout path kept reading the source of truth, which is the real lesson: **never make money decisions from a cache**.

## Choosing per key

| Data | Acceptable staleness | Approach |
|---|---|---|
| Avatar, product description | minutes | TTL + delete-on-write |
| Price displayed on a page | seconds | Versioned SET + primary reads + CDC |
| Inventory count | near zero | Don't cache, or treat cache as a hint only |
| Permissions / entitlements | seconds, security-relevant | Versioned + short TTL + explicit revoke event |

## Common follow-ups

- **"Why not a distributed lock around read-and-set?"** It serializes every miss for that key across the fleet, adds a round trip, and still fails if the lock lease expires during a GC pause. Versions give the same safety without blocking.
- **"How long should the double-delete delay be?"** Longer than p99 loader time plus replica lag, usually 500 ms to a few seconds. That dependence on tails is exactly why it is only a heuristic.
- **"Does Redis client-side caching help?"** RESP3 client tracking invalidates in-process near caches when Redis changes; it does not address the DB-to-Redis race.
- **"Can MULTI/WATCH fix it?"** WATCH detects that the key changed between GET and SET inside Redis, so it helps if writers write tombstones, but the DB read still happens outside Redis.
- **"How would you detect stale entries?"** Sample keys and compare with the DB on a schedule, emit a mismatch metric, and count version rejections from the Lua script.

## Pitfalls

- Caching without any TTL "because we invalidate on write". One missed invalidation becomes permanent.
- Deleting the key inside the DB transaction, before commit. A reader reloads the old value before the commit is visible.
- Using application wall-clock time as the version; clocks skew between nodes. Use a DB-generated version.
- Identical TTLs on many keys, causing synchronized expiry and a stampede.
- Caching "not found" without a short TTL, so newly created entities stay invisible.
- Forgetting writers that bypass the app (migrations, admin SQL), which CDC would have caught.
