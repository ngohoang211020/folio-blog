---
title: "Database Engineering Fundamentals (Part 1): Modeling, Normalization & Indexing"
excerpt: "Balancing 3NF normalization vs selective denormalization, composite index leftmost-prefix rules, and PostgreSQL B-Tree, GIN, GiST & BRIN indexes."
category: "database"
tags:
  - postgresql
  - indexing
  - b-tree
  - sql
  - schema-design
status: "published"
series: "Database Engineering Fundamentals"
part: 1
createdAt: "2026-12-03T07:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Normalize your OLTP write tables (3NF) to avoid update anomalies. In composite indexes, put **equality columns before range columns**. And pick the PostgreSQL index type (B-Tree, GIN, GiST, or BRIN) that matches how you read the data.

## Normalization vs Selective Denormalization

- **3NF Normalization** removes duplicate state. Each attribute of an entity depends only on its primary key. Keep your OLTP transactional tables normalized.
- **Selective Denormalization** means you store some derived data on purpose, like `order_total_cents` or read-model snapshots. This makes read-heavy dashboards faster, because they skip multi-table joins. The cost is that you must keep these copies in sync on every update.

## PostgreSQL Index Types

| Index Type | Best For | Example Query |
| :--- | :--- | :--- |
| **B-Tree** (default) | Equality, ranges, sorting | `WHERE tenant_id = $1 AND created_at >= $2 ORDER BY created_at` |
| **GIN** | Values with many elements (`JSONB`, arrays, full-text `tsvector`) | `WHERE tags @> ARRAY['java']` |
| **GiST** | Geospatial (`PostGIS`), overlapping date or number ranges | `WHERE availability && daterange($1, $2)` |
| **BRIN** | Huge append-only tables where values follow the physical disk order | `WHERE logged_at > now() - interval '1 day'` on 1B+ rows |

```mermaid
flowchart LR
    Idx["Composite Index (tenant_id, status, created_at)"] --> Eq["1. Equality Filters First (tenant_id, status)"]
    Eq --> Range["2. Range / Sort Column Last (created_at > X)"]
    Range --> Cover["3. INCLUDE (total_cents) -> Index-Only Scan"]
```

## Composite Index Leftmost-Prefix Rule

Take this index: `CREATE INDEX idx_orders ON orders (tenant_id, status, created_at DESC) INCLUDE (total_cents)`. It works well for queries that filter on `(tenant_id)` or on `(tenant_id, status)`. It does **not** help queries that filter only on `created_at`. The index is sorted by the leftmost column first, so you can only use it from the left.

```sql
-- Partial covering index: only indexes active pending rows, saving RAM & disk!
CREATE INDEX idx_orders_active_queue
    ON orders (tenant_id, created_at DESC)
    INCLUDE (total_cents)
    WHERE status = 'PENDING';
```

## Recommended Sources

- [PostgreSQL Official Docs — Index Types](https://www.postgresql.org/docs/current/indexes-types.html)
- [Use The Index, Luke — Composite & Covering Indexes](https://use-the-index-luke.com/)
