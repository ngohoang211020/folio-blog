---
title: SQL vs NoSQL — how do you pick a database for a new service?
topic: database
kind: concept
difficulty: medium
tags: [nosql, data-modeling, cap]
order: 40
spokenAnswer: >-
  I start from the access patterns and consistency requirements, not from the technology. If the data is relational,
  needs transactions across entities and ad hoc queries, like orders and payments, I use Postgres; it's my default and
  handles JSON too. Key-value stores like Redis or DynamoDB fit simple lookups by key at very high scale with predictable
  latency, but you design the table around queries upfront. Document stores fit aggregates that are read and written
  together. Wide column stores like Cassandra fit huge write volumes and time-series data with partition-key queries.
  Search engines like Elasticsearch are for full text and analytics, usually as a secondary read model. I also weigh team
  experience and operational cost: a well-run Postgres beats a badly-run exotic database.
createdAt: 2026-12-13T00:00:00.000Z
---

| Need | Good choice |
|---|---|
| Transactions, joins, constraints, ad hoc queries | PostgreSQL / MySQL |
| Key lookups at massive scale, single-digit ms | DynamoDB, Redis |
| Aggregates read/written together, flexible schema | MongoDB |
| Heavy writes, time-series, partition-key access | Cassandra / ScyllaDB |
| Full-text search, faceting | Elasticsearch / OpenSearch |
| Graph traversals | Neo4j |
| Analytics | ClickHouse, BigQuery |

## CAP / PACELC
Under a partition choose **C** or **A**; otherwise trade **Latency** vs **Consistency** (PACELC). Dynamo-style stores: tunable consistency (`R + W > N` for strong reads).

**Senior signal:** polyglot persistence has an ops cost (backups, upgrades, on-call). Justify each new store; keep a single source of truth and feed others via CDC (Debezium).
