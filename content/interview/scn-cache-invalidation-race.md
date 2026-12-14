---
title: "Distributed cache invalidation: you update the DB and delete the Redis key, yet stale data ends up cached under high concurrency. Why, and how do you prevent it?"
topic: system-design
kind: concept
difficulty: hard
tags: [scenario, caching, redis, race-condition, cache-aside, cdc, consistency]
order: 60
spokenAnswer: >-
  This is the classic race in cache-aside. Thread A gets a cache miss and reads the old row from the database. Before A
  writes that value into Redis, thread B updates the row, commits, and deletes the key. Then A finally runs its SET. So
  the old value lands in the cache after the delete, and it stays there until the TTL expires. Reading from a replica
  makes the window much bigger, because of replication lag. A GC pause in A does the same. Updating first and deleting
  second is the right order. But it only narrows the race. It does not remove it. My defenses go from cheap to strong.
  First, every key gets a TTL with jitter, so staleness has a limit no matter what. Second, I make the cache write
  conditional. I can use a version column and a small Lua script that only accepts a newer version. Or I can use a lease
  token that a delete invalidates. That is the idea Facebook described for memcache. Third, for data that really
  matters, I drive invalidation from CDC. Debezium reads the WAL, so deletes happen after commit and in commit order.
  Delayed double delete is a cheap heuristic in between. And for hot keys, I add single-flight loading, so only one
  thread fills the cache again.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Cache-aside works like this. On read: miss, load from the DB, then SET. On write: UPDATE the DB, then DEL the key. The problem is that this is **not atomic across two systems**. A slow reader can load an old value *before* a write and store it *after* the write's delete. The delete has already happened, so nobody removes the stale entry. It lives until the TTL. Ordering alone cannot shrink the window to zero. You have three choices. You can **bound** staleness (TTL). You can **reject** stale writes (versions or leases). Or you can **serialize** invalidation behind the commit log (CDC). A senior answer explains the race precisely. It names the things that make it worse (replicas, GC pauses, slow loaders, hot keys). Then it picks a fix that matches how expensive stale data is for that particular key.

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

Why this is not just theory:

- **Read replicas.** Say A reads from a replica with 200 ms of lag. Then the "read old value" step can happen well after B committed. The window grows from microseconds to the full replication lag.
- **Stop-the-world pauses.** A young-generation pause of 20 to 50 ms, or a long safepoint, between the SELECT and the SET is enough.
- **Expensive loaders.** Say filling the entry takes three queries plus mapping. Then the window is the full loader time.
- **Hot keys.** With thousands of reads per second on one key, some reader is almost always in the middle of a load when a write happens.

### Why not "delete, then update"?

That order is worse. After B deletes, a reader misses. It reads v1, because B has not committed yet. Then it caches v1 *before* B's update lands. Now the stale value sits in the cache, and no further delete is coming. "Update the DB, then delete the cache" is the right order. It only fails in the rarer interleaving shown above.

### Why not "update the cache instead of deleting"?

Two writers can run at the same time. They may commit in the order W1, W2 but SET in the order W2, W1. Now W1's value stays cached forever (well, until the TTL). A delete is idempotent and does not care about order. That is why delete-on-write is the default. Write-through updates are only safe if writes are serialized per key, or if the SET is versioned.

## Mitigations compared

| Technique | How it works | Guarantee | Cost / caveat |
|---|---|---|---|
| TTL with jitter | Every key expires, for example 5 min plus up to 10% random | Staleness has an upper limit | Can still be wrong for up to the TTL |
| Delayed double delete | DEL after commit, then DEL again 0.5 to 1 s later | Probabilistic | The delay is a guess; very slow readers slip through |
| Versioned conditional SET | Store a version; Lua only writes if the new one is higher | Values only move forward, per key | Needs a version column |
| Lease / token (memcache style) | A miss gets a token; DEL invalidates it; SET needs a valid token | Stale SET is rejected | Custom protocol, more round trips |
| CDC invalidation | Debezium reads the WAL, a consumer DELs in commit order | Ordered, after commit | Kafka Connect infra, small lag |
| Read from primary on miss | The loader always reads the primary | Removes the replica-lag version of the race | More load on the primary |
| Single-flight loading | Only one loader per key at a time | Fewer loaders running at once | Does not close the race by itself |

## Versioned writes with Lua (strong and cheap)

Keep a version in the row that only goes up. JPA `@Version` works, or a DB-generated `updated_at`. The cache only accepts a value whose version is higher than the one it already holds. Here is the key part. The **writer also records the new version**, instead of only deleting. So a late reader that carries an older version gets rejected.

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

The empty payload is a tombstone. Readers treat it as a miss and reload. A reload with the same version as the tombstone is allowed to fill it (that is the `fillsTombstone` branch). A late reader with an older version is rejected. That single rule is what closes the race. So cover it with a unit test against a real Redis (Testcontainers).

## Leases (the memcache paper idea)

Facebook's "Scaling Memcache at Facebook" paper gives a **lease token** to a client on a miss. A delete on that key invalidates all open leases. So a SET that carries an old token is rejected. Leases also rate-limit loaders. Other clients that miss during an active lease are told to wait a moment and retry. They don't all stampede the database. In Redis you can get close with `SET lease:user:1 <uuid> NX PX 3000`. Add a Lua script that checks the token on SET and removes the lease on invalidation.

## CDC-driven invalidation

```mermaid
flowchart LR
  APP["Write service"] -->|"UPDATE + COMMIT"| PG[("PostgreSQL WAL")]
  PG --> DBZ["Debezium connector"]
  DBZ --> K[["Kafka topic users.cdc"]]
  K --> INV["Invalidator consumer"]
  INV -->|"DEL or versioned SET"| R[("Redis")]
```

The application stops deleting keys itself. Debezium reads the write-ahead log through a logical replication slot. So it only sees **committed** changes, and in commit order (per partition, when keyed by primary key). What you gain: a crashed app instance cannot "forget" to invalidate. And every other writer triggers invalidation too: batch jobs, migrations, a DBA's hotfix SQL, another service. What it costs: you run Kafka Connect, and you must monitor the slot (an abandoned slot keeps WAL around and can fill the disk). You also get invalidation lag of tens to hundreds of milliseconds. CDC alone does not close the slow-reader race. So combine it with versions or a second delayed delete.

## Production story

An e-commerce team cached product prices with a 1-hour TTL. During a flash sale they repriced 2,000 SKUs. Support tickets came in. Customers saw the old price on product pages but the new price at checkout, which read the database. The root cause: the catalog loader read from a replica that lagged 1 to 2 seconds under sale load. And the price keys were so hot that some reader was always mid-load during the update. The fix rolled out in three steps. Loaders for price keys switched to the primary. The TTL dropped to 5 minutes with jitter. And price entries moved to versioned SETs using the row version. The checkout path kept reading the source of truth. That is the real lesson: **never make money decisions from a cache**.

## Choosing per key

| Data | Acceptable staleness | Approach |
|---|---|---|
| Avatar, product description | Minutes | TTL + delete-on-write |
| Price shown on a page | Seconds | Versioned SET + primary reads + CDC |
| Inventory count | Near zero | Don't cache, or treat the cache only as a hint |
| Permissions / entitlements | Seconds, and it matters for security | Versioned + short TTL + explicit revoke event |

## Common follow-ups

- **"Why not a distributed lock around read-and-set?"** It serializes every miss for that key across the whole fleet. It adds a round trip. And it still fails if the lock lease expires during a GC pause. Versions give you the same safety without blocking.
- **"How long should the double-delete delay be?"** Longer than the p99 loader time plus replica lag. Usually that is 500 ms to a few seconds. It depends on tail latencies, and that is exactly why it is only a heuristic.
- **"Does Redis client-side caching help?"** RESP3 client tracking invalidates in-process near caches when Redis changes. It does not touch the DB-to-Redis race.
- **"Can MULTI/WATCH fix it?"** WATCH detects that the key changed between GET and SET inside Redis. So it helps if writers write tombstones. But the DB read still happens outside Redis.
- **"How would you detect stale entries?"** Sample keys on a schedule and compare them with the DB. Emit a mismatch metric. Also count the version rejections from the Lua script.

## Pitfalls

- Caching without any TTL "because we invalidate on write". One missed invalidation then lasts forever.
- Deleting the key inside the DB transaction, before commit. A reader reloads the old value before the commit is visible.
- Using the app's wall-clock time as the version. Clocks drift between nodes. Use a DB-generated version.
- Giving many keys the same TTL. They expire together and cause a stampede.
- Caching "not found" without a short TTL. Newly created entities then stay invisible.
- Forgetting writers that bypass the app (migrations, admin SQL). CDC would have caught them.
