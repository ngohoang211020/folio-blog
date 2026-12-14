---
title: "System Design Interview Roadmap (Part 3): Snowflake IDs, Consistent Hashing & Distributed Locks"
excerpt: "Three core building blocks for distributed systems: 64-bit Snowflake IDs you can sort by time, Consistent Hashing rings with virtual nodes, and safe Redis fencing tokens."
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
> **TL;DR:** **Snowflake IDs** create unique 64-bit integers in time order, with no central DB as a bottleneck. **Consistent Hashing** moves only $\approx 1/N$ of the keys when you add or remove a node. **Distributed Locks** need **fencing tokens** to stay safe during GC pauses.

## 1. Snowflake 64-Bit Distributed IDs

Random UUIDv4 keys fragment your B-Tree indexes, because every insert lands in a random spot. **Snowflake** fixes this. It packs three parts into one sortable `BIGINT` (`long`): a `41-bit` millisecond timestamp, a `10-bit` worker ID, and a `12-bit` sequence per millisecond. That gives you `4,096` IDs per ms on each node. (Another option is **UUIDv7**. It gives you sortable timestamps inside standard 128-bit UUIDs.)

## 2. Consistent Hashing Ring

With modulo hashing (`hash(key) % N`), almost every key moves to a new server when $N$ changes. **Consistent Hashing** fixes that. It places both servers and keys on a `[0, 2^32 - 1]` ring. Servers use **virtual nodes**, so the load stays even. Each key belongs to the first node you meet going clockwise. So when you add a node, only $\approx 1/N$ of the keys move.

```mermaid
flowchart LR
    LockSvc["Lock Service (etcd / ZooKeeper)"] -->|"1. Grant Lease + Monotonic Token = 33"| WorkerA["Worker A"]
    WorkerA -.->|"Long GC Pause -> Lease Expires"| Storage["Storage Server"]
    LockSvc -->|"2. Grant Lease + Token = 34"| WorkerB["Worker B"]
    WorkerB -->|"Write with Token 34 -> Accepted"| Storage
    WorkerA -->|"Stale Write with Token 33 -> REJECTED!"| Storage
```

## 3. Distributed Locks & Fencing Tokens

When correctness matters, never rely only on Redis `SET key val NX PX 10000` for mutual exclusion. Here's why. Worker A freezes in a 15-second GC pause. Its lock expires. Worker B takes the lock. Then Worker A wakes up and corrupts your storage! So always attach a **Fencing Token** that only goes up. The downstream database checks it on every write (`WHERE last_fence_token < :incoming`).

## Recommended Sources

- [Martin Kleppmann — How to Do Distributed Locking](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html)
- [ByteByteGo — Consistent Hashing Explained](https://bytebytego.com/)
