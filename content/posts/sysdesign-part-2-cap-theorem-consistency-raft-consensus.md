---
title: "System Design Interview Roadmap (Part 2): CAP Theorem, PACELC, Quorums & Raft"
excerpt: "Demystifying CAP & PACELC trade-offs during partitions and normal latency, Dynamo-style quorums (W + R > N), and Raft leader election."
category: "system-design"
tags:
  - cap-theorem
  - raft
  - consensus
  - distributed-systems
status: "published"
series: "System Design Interview Roadmap"
part: 2
createdAt: "2026-12-03T11:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Because network partitions (**P**) are inevitable in distributed systems, stores trade **Consistency (CP)** vs **Availability (AP)** under failure (**CAP**)—and under normal operation trade **Latency** vs **Consistency (PACELC)**.

## CAP & PACELC Theorems

- **CP Systems** (`etcd`, `ZooKeeper`, `PostgreSQL` sync): Refuse writes on minority partitions rather than returning stale/divergent data.
- **AP Systems** (`Cassandra`, `DynamoDB` eventual): Accept writes on reachable nodes and reconcile conflicts later via vector clocks or LWW (Last-Write-Wins).
- **PACELC**: Even when there is **no** partition (**E**lse), synchronous replication adds **L**atency to achieve **C**onsistency!

```mermaid
flowchart TD
    Part{"Network Partition (P)?"} -->|Yes| CP_AP{"Choose CP or AP"}
    CP_AP -- "Financial / Locks" --> CP["CP: Reject Minority Writes (etcd / Raft)"]
    CP_AP -- "Cart / Feeds" --> AP["AP: Stay Available + Reconcile Later"]
    Part -->|No Partition| LC{"Trade Latency vs Consistency"}
```

## Quorum Math & Raft Consensus

In leaderless Dynamo-style clusters with $N$ replicas, write quorum $W$, and read quorum $R$, **strong read-your-write overlap** holds when:

$$
W + R > N
$$

(Common setting: $N=3, W=2, R=2$). Meanwhile, consensus systems like **etcd**, **Consul**, and **Kafka KRaft** use **Raft**—splitting time into numbered **terms**, electing a single **Leader** via majority votes ($\lfloor N/2 \rfloor + 1$), and committing log entries only once replicated to a majority.

## Recommended Sources

- [The Secret Lives of Data — Visual Raft Guide](https://thesecretlivesofdata.com/raft/)
- [Designing Data-Intensive Applications — Consistency & Consensus](https://dataintensive.net/)
