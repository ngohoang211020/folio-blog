---
title: "B-Tree vs LSM-Tree Storage Engines: Write Amplification & Read Latency"
excerpt: "Comparing page-oriented B+Trees (PostgreSQL, InnoDB) against append-only Log-Structured Merge Trees (RocksDB, Cassandra) with complexity math and write-path diagrams."
category: "database"
tags:
  - database
  - storage-engine
  - b-tree
  - lsm-tree
status: "published"
createdAt: "2026-11-16T08:45:00.000Z"
updatedAt: "2026-11-18T12:00:00.000Z"
---

Almost every OLTP database storage engine falls into one of two families: **in-place update B-Trees** (PostgreSQL, MySQL InnoDB) or **append-only Log-Structured Merge (LSM) Trees** (RocksDB, Pebble, Cassandra). Choosing the wrong storage model manifests directly as unpredictable tail latency or SSD wear.

## Asymptotic Read & Write Complexity

For a dataset of $N$ keys with page/block capacity $B$ and LSM size ratio $T$ across $L = \lceil \log_T(N / M) \rceil$ levels (where $M$ is memory buffer size):

$$
\text{B-Tree Point Read} = O(\log_B N), \qquad \text{LSM Point Read (without Bloom Filter)} = O\left(\log_T \frac{N}{M} \cdot \log_B N\right)
$$

With per-SSTable **Bloom filters** using $k$ bits per key, unnecessary disk seeks drop to false-positive probability $p \approx e^{-k (\ln 2)^2}$, bringing expected point reads close to $O(1)$ SSTable check.

## LSM-Tree Write & Compaction Pipeline

```mermaid
flowchart LR
    Write[Client PUT / DELETE] --> WAL[Append-Only WAL on Disk]
    Write --> MemTable[In-Memory SkipList MemTable]
    MemTable -->|Threshold Reached| Imm[Immutable MemTable]
    Imm -->|Flush Sequentially| L0[SSTable Level 0]
    L0 -->|Background Compaction| L1[SSTable Level 1]
    L1 -->|Leveled Merge Sort| L2[SSTable Level 2]
```

Because writes go sequentially to the Write-Ahead Log (WAL) and an in-memory MemTable, LSM engines convert random writes into sequential disk I/O.

## Architectural Trade-Off Matrix

| Metric | B+Tree (PostgreSQL / InnoDB) | LSM-Tree (RocksDB / Cassandra) |
| :--- | :--- | :--- |
| Write pattern | Random 4KB–16KB page overwrites + WAL | Sequential WAL + MemTable flush |
| Read predictability | High (bounded tree height, e.g. 3–4 hops) | Variable without Bloom filters / cache |
| Space amplification | Page fragmentation (~30–50% overhead) | Lower due to dense sorted SSTables |
| Background work | Page splits & vacuum / purge | Compaction (CPU + disk bandwidth spikes) |

```sql
-- Observing B-Tree index depth and buffer cache hits in PostgreSQL
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email, created_at
FROM users
WHERE email = 'engineer@folio.dev';
```

> [!TIP]
> If your workload is write-heavy time-series telemetry or append-only event ingestion, LSM-Trees shine. If you need consistent point-read latency, rich secondary indexes, and predictable range scans under heavy concurrency, B+Trees remain hard to beat.
