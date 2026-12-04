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
> **TL;DR:** Normalize OLTP writes (3NF) to prevent update anomalies, place **equality columns before range columns** in composite indexes, and choose PostgreSQL's B-Tree, GIN, GiST, or BRIN index to match the data access pattern.

## Normalization vs Selective Denormalization

- **3NF Normalization** eliminates duplicate state (each entity attribute depends solely on its primary key)—keep OLTP transactional tables normalized.
- **Selective Denormalization** (storing `order_total_cents` or read-model snapshots) speeds up read-heavy dashboards without multi-table joins, at the cost of syncing updates.

## PostgreSQL Index Types

| Index Type | Best For | Example Query |
| :--- | :--- | :--- |
| **B-Tree** (default) | Equality, ranges, sorting | `WHERE tenant_id = $1 AND created_at >= $2 ORDER BY created_at` |
| **GIN** | Multi-element values (`JSONB`, arrays, full-text `tsvector`) | `WHERE tags @> ARRAY['java']` |
| **GiST** | Geospatial (`PostGIS`), overlapping date/numeric ranges | `WHERE availability && daterange($1, $2)` |
| **BRIN** | Huge append-only tables correlated with physical disk order | `WHERE logged_at > now() - interval '1 day'` on 1B+ rows |

```mermaid
flowchart LR
    Idx["Composite Index (tenant_id, status, created_at)"] --> Eq["1. Equality Filters First (tenant_id, status)"]
    Eq --> Range["2. Range / Sort Column Last (created_at > X)"]
    Range --> Cover["3. INCLUDE (total_cents) -> Index-Only Scan"]
```

## Composite Index Leftmost-Prefix Rule

An index `CREATE INDEX idx_orders ON orders (tenant_id, status, created_at DESC) INCLUDE (total_cents)` serves queries filtering `(tenant_id)` or `(tenant_id, status)` efficiently—**not** queries filtering only on `created_at`.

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
