---
title: SQL vs NoSQL — how do you pick a database for a new service?
topic: database
kind: concept
difficulty: medium
tags: [nosql, data-modeling, cap, pacelc, postgres, dynamodb, cassandra, polyglot-persistence]
order: 40
spokenAnswer: >-
  I don't start from the technology, I start from the workload. I write down the main entities, the read and write
  access patterns with rough volumes, the consistency and transaction needs, the latency target and how the data will
  grow, and then who will operate it. If the data is relational, needs transactions across several entities, constraints
  and ad hoc queries, like orders, payments or accounts, I pick Postgres. It is my default because it also handles JSONB,
  full text search for modest needs, and scales vertically further than people expect. I move to a key value store like
  DynamoDB or Redis when access is almost always by key, at very high and spiky scale, with predictable single digit
  millisecond latency, but then I have to design the table around the queries up front, and new query patterns are
  expensive. Document stores fit aggregates that are read and written as one unit. Wide column stores like Cassandra fit
  huge write volumes, time series and queries that always include the partition key. Search engines and analytical
  stores are secondary read models fed by change data capture, not the source of truth. I also think about consistency
  in terms of PACELC, not just CAP, because the everyday trade off is latency versus consistency. And I weigh operating
  cost honestly, because a well run Postgres usually beats a poorly run exotic database.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

"SQL vs NoSQL" is the wrong framing; the real question is **which data model, consistency model and operational model fit this service's access patterns**. Default to **PostgreSQL** for transactional business data: it covers relational, JSON, search-lite and moderate scale with strong guarantees. Choose a specialized store when a **specific, measurable requirement** demands it (massive key-based throughput, write-heavy time series, full-text relevance, graph traversal, analytics), and usually as an **additional** store fed from the system of record, not a replacement.

## The decision inputs

1. **Access patterns**: list the top queries and writes with QPS, payload size, filters and sorts. Are they known up front or ad hoc?
2. **Consistency and transactions**: do multiple entities need to change atomically? Are stale reads acceptable, and for how long?
3. **Scale and shape**: data size in 1 and 3 years, write vs read ratio, spikiness, hot keys.
4. **Latency and availability targets**: p99 budget, multi-region requirements, RPO/RTO.
5. **Query flexibility**: reporting, admin search, unknown future questions.
6. **Operations**: managed service available? Team skills? Backups, upgrades, on-call, cost.

```mermaid
flowchart TD
    A["New service data"] --> B{"Multi-entity transactions, constraints, ad hoc queries?"}
    B -->|yes| PG["PostgreSQL / MySQL"]
    B -->|no| C{"Access mostly by key at huge or spiky scale?"}
    C -->|yes| KV["DynamoDB / Redis / Cassandra"]
    C -->|no| D{"Dominant need?"}
    D -->|full text, facets| ES["OpenSearch / Elasticsearch as read model"]
    D -->|time series, heavy writes| TS["Cassandra / ScyllaDB / TimescaleDB"]
    D -->|analytics on large data| OLAP["ClickHouse / BigQuery / Snowflake"]
    D -->|relationship traversal| G["Neo4j"]
    D -->|aggregate documents| DOC["MongoDB or PostgreSQL JSONB"]
```

## The families

| Model | Examples | Strengths | Weaknesses | Typical fit |
|---|---|---|---|---|
| Relational | PostgreSQL, MySQL | ACID, joins, constraints, flexible queries, mature tooling | write scaling beyond one node needs sharding | orders, payments, accounts, most business services |
| Key-value | DynamoDB, Redis | predictable low latency, near-unlimited scale (DynamoDB), simple | queries must be designed up front; Redis is memory-bound | sessions, carts, idempotency keys, rate limits, user profiles by id |
| Document | MongoDB, Couchbase | aggregates as one document, flexible schema, secondary indexes | cross-document transactions costlier, joins limited | catalogs, content, per-user aggregates |
| Wide-column | Cassandra, ScyllaDB, Bigtable | linear write scaling, multi-DC, tunable consistency | queries only by partition key and clustering order, no joins, tombstones | events, IoT, messaging inboxes, time series |
| Search | OpenSearch, Elasticsearch | relevance ranking, fuzzy, facets, aggregations | not a primary store; eventual refresh (~1 s) | product search, log search |
| Graph | Neo4j, Neptune | multi-hop traversals | niche, scaling writes | fraud rings, recommendations |
| Columnar OLAP | ClickHouse, BigQuery | scans and aggregations over billions of rows | poor at point updates and OLTP | dashboards, analytics |

## Consistency: CAP and PACELC

**CAP**: during a network **P**artition, a distributed system must choose between **C**onsistency (linearizable reads) and **A**vailability (every node answers). **PACELC** adds the everyday trade-off: **E**lse, when there is no partition, choose between **L**atency and **C**onsistency.

| System | PACELC (typical config) | Notes |
|---|---|---|
| PostgreSQL single primary | PC/EC | replicas async: reads from replicas are stale |
| DynamoDB | PA/EL by default | strongly consistent reads optional (twice the read capacity cost) |
| Cassandra | PA/EL, tunable | `QUORUM` reads + writes give strong consistency when `R + W > N` |
| MongoDB | PC/EC with majority write concern | tunable read/write concerns |
| Spanner, CockroachDB | PC/EC | distributed transactions, higher write latency |

Example with Cassandra, replication factor N = 3: writing at `QUORUM` (W = 2) and reading at `QUORUM` (R = 2) gives R + W = 4 > 3, so every read overlaps at least one replica holding the latest write.

## Modeling differs fundamentally

In a relational database you model **entities** and normalize, then write whatever queries you need. In DynamoDB or Cassandra you model **queries**: one table (or partition) per access pattern, denormalized, often with duplicated data.

```java
// DynamoDB single-table style with the AWS SDK v2 enhanced client:
// PK = CUSTOMER#<id>, SK = ORDER#<createdAt>#<orderId> -> "orders of a customer, newest first"
@DynamoDbBean
public class OrderItem {
    private String pk;
    private String sk;
    private BigDecimal total;
    private String status;

    @DynamoDbPartitionKey public String getPk() { return pk; }
    public void setPk(String pk) { this.pk = pk; }

    @DynamoDbSortKey public String getSk() { return sk; }
    public void setSk(String sk) { this.sk = sk; }

    public BigDecimal getTotal() { return total; }
    public void setTotal(BigDecimal total) { this.total = total; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
}

List<OrderItem> recentOrders(DynamoDbTable<OrderItem> table, String customerId) {
    var query = QueryEnhancedRequest.builder()
            .queryConditional(QueryConditional.sortBeginsWith(
                    Key.builder().partitionValue("CUSTOMER#" + customerId).sortValue("ORDER#").build()))
            .scanIndexForward(false)                 // newest first
            .limit(20)
            .build();
    return table.query(query).items().stream().limit(20).toList();
}
```

This query is fast at any scale. But "all orders over 500 euros last week across customers" needs a new GSI or an export to analytics. In Postgres it is one `WHERE` clause.

PostgreSQL also covers many "NoSQL" needs:

```sql
CREATE TABLE product (
    id bigint PRIMARY KEY,
    sku text UNIQUE NOT NULL,
    attributes jsonb NOT NULL              -- flexible per-category attributes
);
CREATE INDEX idx_product_attrs ON product USING gin (attributes jsonb_path_ops);

SELECT id, sku FROM product WHERE attributes @> '{"color": "red", "size": "M"}';
```

## Polyglot persistence done right

```mermaid
flowchart LR
    APP["Orders service"] --> PG[("PostgreSQL: source of truth")]
    PG -->|"WAL via Debezium CDC"| K["Kafka"]
    K --> OS[("OpenSearch: search read model")]
    K --> CH[("ClickHouse: analytics")]
    APP --> R[("Redis: cache, idempotency keys")]
```

- One **system of record** per piece of data. Derived stores are rebuilt from it.
- Feed derived stores via **CDC or outbox**, not dual writes from application code (which drift on partial failures).
- Each extra store costs backups, upgrades, monitoring, security reviews, on-call knowledge. Justify it with a requirement, not curiosity.

## Production story

A team chose MongoDB for a new payments ledger because "schemas slow us down". Six months later they needed atomic multi-document updates (debit and credit), uniqueness across collections, and finance reports with joins and group-bys; they had written application-level two-phase updates and nightly export scripts. We migrated the ledger to PostgreSQL with double-entry tables, constraints (`CHECK`, foreign keys, unique idempotency keys) and a JSONB column for provider-specific metadata, which kept the flexibility they wanted. The product catalog stayed in a document-friendly shape, but in Postgres JSONB with a GIN index, and product search moved to OpenSearch fed by Debezium. One primary database to operate instead of two, and the reconciliation incidents stopped.

## Common follow-ups

- **"Is NoSQL more scalable?"** Some NoSQL systems scale writes horizontally by design, at the cost of query flexibility and often consistency. Most services never exceed what a single well-tuned relational node handles.
- **"Schemaless means no schema?"** No: the schema moves into application code, and every reader must handle every historical shape. Use schema validation where supported.
- **"When is Redis the primary store?"** Rarely: rate limits, ephemeral sessions, leaderboards. Persistence options (AOF, RDB) exist but treat it as volatile unless proven otherwise.
- **"MongoDB has transactions now?"** Yes, multi-document ACID since 4.0, but heavy use suggests the model is relational.
- **"NewSQL?"** CockroachDB, Spanner, YugabyteDB give SQL plus horizontal scale with higher per-transaction latency and cost; good for global, write-heavy relational workloads.

## Pitfalls

- Choosing a database by popularity or resume value rather than access patterns.
- Modeling DynamoDB or Cassandra like a relational schema (scans, hot partitions).
- Dual writes from application code to two stores.
- Using a search engine as the source of truth.
- Ignoring operational cost and team expertise.
- Treating eventual consistency as free: design the UX and reconciliation for it.
