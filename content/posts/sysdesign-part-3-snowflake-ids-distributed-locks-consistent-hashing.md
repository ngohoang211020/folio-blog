---
title: "System Design Interview Roadmap (Part 3): Snowflake IDs, Consistent Hashing & Distributed Locks"
excerpt: "Core distributed building blocks: 64-bit time-sortable Snowflake IDs, Consistent Hashing rings with virtual nodes, and safe Redis fencing tokens."
category: "system-design"
tags:
  - consistent-hashing
  - snowflake-id
  - distributed-locks
  - system-design
status: "published"
series: "System Design Interview Roadmap"
part: 3
createdAt: "2026-12-03T11:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** **Snowflake IDs** generate time-ordered unique 64-bit integers without a central DB bottleneck; **Consistent Hashing** moves only $\approx 1/N$ keys on node scaling; **Distributed Locks** require **fencing tokens** to stay safe under GC pauses.

## 1. Snowflake 64-Bit Distributed IDs

Random UUIDv4 keys fragment B-Tree indexes on insert. **Snowflake** packs a `41-bit` millisecond timestamp + `10-bit` worker ID + `12-bit` per-ms sequence (`4,096` IDs/ms per node) into a single sortable `BIGINT` (`long`). (Alternatively, **UUIDv7** achieves sortable timestamps in standard 128-bit UUIDs.)

## 2. Consistent Hashing Ring

Modulo hashing (`hash(key) % N`) remaps almost every key when $N$ changes. **Consistent Hashing** places servers (using **virtual nodes** for even balance) and keys onto a `[0, 2^32 - 1]` ring—each key belongs to the first node clockwise, so adding a node moves only $\approx 1/N$ of keys.

```mermaid
flowchart LR
    LockSvc["Lock Service (etcd / ZooKeeper)"] -->|"1. Grant Lease + Monotonic Token = 33"| WorkerA["Worker A"]
    WorkerA -.->|"Long GC Pause -> Lease Expires"| Storage["Storage Server"]
    LockSvc -->|"2. Grant Lease + Token = 34"| WorkerB["Worker B"]
    WorkerB -->|"Write with Token 34 -> Accepted"| Storage
    WorkerA -->|"Stale Write with Token 33 -> REJECTED!"| Storage
```

## 3. Distributed Locks & Fencing Tokens

Never rely purely on Redis `SET key val NX PX 10000` for correctness-critical mutual exclusion: if Worker A freezes in a 15-second GC pause, its lock expires, Worker B acquires the lock, and Worker A wakes up and corrupts storage! Always attach a monotonically increasing **Fencing Token** checked by the downstream database (`WHERE last_fence_token < :incoming`).

## Recommended Sources

- [Martin Kleppmann — How to Do Distributed Locking](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html)
- [ByteByteGo — Consistent Hashing Explained](https://bytebytego.com/)
