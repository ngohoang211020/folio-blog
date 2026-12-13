---
title: "Distributed cache invalidation: you update the DB and delete the Redis key, yet stale data ends up cached under high concurrency. Why, and how do you prevent it?"
topic: system-design
kind: concept
difficulty: hard
tags: [scenario, caching, redis, race-condition]
order: 60
spokenAnswer: >-
  It's a race in cache-aside. Thread A has a cache miss and reads the old value from the database. Before A writes it to
  Redis, thread B updates the database and deletes the cache key. Then A finally writes the stale value into the cache, and
  it stays there until the TTL expires. Replication lag makes it worse if A read from a replica. Fixes, from simple to
  strong: always set a TTL so staleness is bounded; delayed double delete, where B deletes the key again a short time after
  the commit, longer than a typical read; versioned writes, where the cache only accepts a value with a newer version, for
  example using a Lua script comparing versions; or drive invalidation from CDC on the database log, so deletes happen
  after the commit in order. For hot keys I also add single-flight loading so only one thread repopulates.
createdAt: 2026-12-13T00:00:00.000Z
---

## The race (cache-aside)

```mermaid
sequenceDiagram
  participant A as Thread A (reader)
  participant B as Thread B (writer)
  participant DB
  participant R as Redis
  A->>R: GET user:1 (miss)
  A->>DB: SELECT → v1 (old)
  B->>DB: UPDATE → v2, commit
  B->>R: DEL user:1
  A->>R: SET user:1 = v1   ⚠ stale until TTL
```

## Mitigations

| Technique | How | Trade-off |
|---|---|---|
| TTL (+ jitter) | bounds staleness | still stale for TTL |
| Delayed double delete | `DEL` after commit, then again after ~500 ms | heuristic; extra ops |
| Versioned values | store `version`; Lua: only `SET` if newer | needs version column |
| CDC-driven invalidation | Debezium → consumer deletes/updates key in commit order | infra, small lag |
| Read from primary on miss | avoids replica-lag variant | more primary load |
| Lease / single-flight | only the lease holder may populate | complexity (Facebook "leases" idea) |

```lua
-- SET only if incoming version is newer
local cur = redis.call('HGET', KEYS[1], 'v')
if (not cur) or tonumber(ARGV[1]) > tonumber(cur) then
  redis.call('HSET', KEYS[1], 'v', ARGV[1], 'data', ARGV[2])
  redis.call('PEXPIRE', KEYS[1], ARGV[3])
  return 1
end
return 0
```
