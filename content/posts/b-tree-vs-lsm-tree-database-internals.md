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

Almost every OLTP database storage engine belongs to one of two families. The first is **in-place update B-Trees** (PostgreSQL, MySQL InnoDB). The second is **append-only Log-Structured Merge (LSM) Trees** (RocksDB, Pebble, Cassandra). Pick the wrong one, and you get unpredictable tail latency or extra SSD wear.

## Asymptotic Read & Write Complexity

Take a dataset of $N$ keys. Each page or block holds $B$ entries. The LSM tree has a size ratio $T$ between levels, and it has $L = \lceil \log_T(N / M) \rceil$ levels. Here $M$ is the size of the memory buffer. Then the point read costs look like this:

$$
\text{B-Tree Point Read} = O(\log_B N), \qquad \text{LSM Point Read (without Bloom Filter)} = O\left(\log_T \frac{N}{M} \cdot \log_B N\right)
$$

Now add **Bloom filters** to each SSTable, using $k$ bits per key. A Bloom filter tells you quickly if a key is *not* in a file. The chance of a wasted disk seek drops to the false-positive rate $p \approx e^{-k (\ln 2)^2}$. So in practice, a point read needs close to $O(1)$ SSTable checks.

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

Every write is appended to the Write-Ahead Log (WAL) on disk and added to an in-memory MemTable. Both steps are sequential. So LSM engines turn random writes into sequential disk I/O.

## Architectural Trade-Off Matrix

| Metric | B+Tree (PostgreSQL / InnoDB) | LSM-Tree (RocksDB / Cassandra) |
| :--- | :--- | :--- |
| Write pattern | Random overwrites of 4KB to 16KB pages, plus WAL | Sequential WAL, plus MemTable flush |
| Read predictability | High (tree height is bounded, e.g. 3 to 4 hops) | Varies if you have no Bloom filters or cache |
| Space amplification | Page fragmentation (about 30 to 50% overhead) | Lower, because sorted SSTables are dense |
| Background work | Page splits and vacuum / purge | Compaction (spikes in CPU and disk bandwidth) |

```sql
-- Observing B-Tree index depth and buffer cache hits in PostgreSQL
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email, created_at
FROM users
WHERE email = 'engineer@folio.dev';
```

> [!TIP]
> Is your workload write-heavy, like time-series telemetry or append-only event ingestion? Then LSM-Trees are a great fit. Do you need steady point-read latency, rich secondary indexes, and predictable range scans under heavy concurrency? Then B+Trees are still hard to beat.
