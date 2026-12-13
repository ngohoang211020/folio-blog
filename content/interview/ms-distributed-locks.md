---
title: How do you implement a distributed lock, and why are Redis locks risky without fencing tokens?
topic: microservices
kind: concept
difficulty: hard
tags: [distributed-lock, redis, fencing-token, zookeeper]
order: 140
spokenAnswer: >-
  The simple version is Redis SET with NX and an expiry, plus a unique value so only the owner can release it with a
  compare-and-delete Lua script. The danger is that a lock with a timeout isn't safe on its own: if the holder pauses, for a
  long GC or a network stall, the lock expires, another process acquires it, and now two processes think they own it. The
  fix is fencing tokens: the lock service hands out a monotonically increasing number with each lock, and the protected
  resource, like the database, rejects writes with an older token. Redis Redlock improves availability but still doesn't
  give fencing, so for correctness-critical cases I prefer ZooKeeper or etcd, or better, avoid the distributed lock
  entirely by using the database: a unique constraint, a conditional update, or SELECT FOR UPDATE SKIP LOCKED.
createdAt: 2026-12-13T00:00:00.000Z
---

```text
SET lock:order:42 <uuid> NX PX 30000          # acquire with TTL
-- release only if we still own it
if redis.call("GET", KEYS[1]) == ARGV[1] then return redis.call("DEL", KEYS[1]) else return 0 end
```

## Why TTL locks break

```mermaid
sequenceDiagram
  participant C1 as Client 1
  participant L as Lock (TTL 30s)
  participant C2 as Client 2
  participant DB as Storage
  C1->>L: acquire (token 33)
  Note over C1: GC pause 40s…
  L-->>L: TTL expires
  C2->>L: acquire (token 34)
  C2->>DB: write (token 34) ✓
  C1->>DB: write (token 33) ✗ rejected by fencing
```

| Option | Use when |
|---|---|
| DB constraint / conditional `UPDATE` | the protected resource is the DB — usually best |
| `SELECT … FOR UPDATE SKIP LOCKED` | job queues in DB |
| Redis `SET NX PX` (Redisson) | efficiency locks (avoid duplicate work), not correctness |
| ZooKeeper / etcd (+ fencing) | correctness-critical coordination, leader election |
| ShedLock | scheduled jobs across replicas |
