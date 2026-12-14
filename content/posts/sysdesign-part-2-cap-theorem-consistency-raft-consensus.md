---
title: "System Design Interview Roadmap (Part 2): CAP Theorem, PACELC, Quorums & Raft"
excerpt: "A clear look at CAP & PACELC trade-offs during partitions and normal operation, Dynamo-style quorums (W + R > N), and Raft leader election."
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
> **TL;DR:** In distributed systems, network partitions (**P**) will happen. You can't avoid them. So when a failure hits, a data store must choose **Consistency (CP)** or **Availability (AP)**. That's **CAP**. And during normal operation, it must trade **Latency** against **Consistency**. That's **PACELC**.

## CAP & PACELC Theorems

- **CP Systems** (`etcd`, `ZooKeeper`, `PostgreSQL` sync): They refuse writes on the minority side of a partition. They prefer that over returning stale or conflicting data.
- **AP Systems** (`Cassandra`, `DynamoDB` eventual): They accept writes on any node they can reach. Later, they fix conflicts with vector clocks or LWW (Last-Write-Wins).
- **PACELC**: Even when there is **no** partition (**E**lse), there is still a cost. Synchronous replication adds **L**atency to get **C**onsistency!

```mermaid
flowchart TD
    Part{"Network Partition (P)?"} -->|Yes| CP_AP{"Choose CP or AP"}
    CP_AP -- "Financial / Locks" --> CP["CP: Reject Minority Writes (etcd / Raft)"]
    CP_AP -- "Cart / Feeds" --> AP["AP: Stay Available + Reconcile Later"]
    Part -->|No Partition| LC{"Trade Latency vs Consistency"}
```

## Quorum Math & Raft Consensus

Think of a leaderless, Dynamo-style cluster. It has $N$ replicas, a write quorum $W$, and a read quorum $R$. You get a **strong read-your-write overlap** when:

$$
W + R > N
$$

(A common setting is $N=3, W=2, R=2$.) Consensus systems work differently. **etcd**, **Consul**, and **Kafka KRaft** use **Raft**. Raft splits time into numbered **terms**. In each term, nodes elect a single **Leader** by majority vote ($\lfloor N/2 \rfloor + 1$). The leader commits a log entry only after a majority of nodes have a copy of it.

## Recommended Sources

- [The Secret Lives of Data — Visual Raft Guide](https://thesecretlivesofdata.com/raft/)
- [Designing Data-Intensive Applications — Consistency & Consensus](https://dataintensive.net/)
