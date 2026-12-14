---
title: SQL vs NoSQL — how do you pick a database for a new service?
topic: database
kind: concept
difficulty: medium
tags: [nosql, data-modeling, cap, pacelc, postgres, dynamodb, cassandra, polyglot-persistence]
order: 40
spokenAnswer: >-
  I don't start from the technology. I start from the workload. I write down the main entities. Then the read and
  write access patterns, with rough volumes. Then the consistency and transaction needs, the latency target, how the
  data will grow, and who will run it. Say the data is relational. It needs transactions across several entities,
  constraints, and ad hoc queries, like orders, payments, or accounts. Then I pick Postgres. It is my default, because
  it also handles JSONB and full text search for modest needs. And it scales vertically further than people expect. I
  move to a key value store like DynamoDB or Redis when access is almost always by key, at very high and spiky scale,
  with steady single digit millisecond latency. But then I must design the table around the queries up front, and new
  query patterns are expensive. Document stores fit aggregates that are read and written as one unit. Wide column
  stores like Cassandra fit huge write volumes, time series, and queries that always include the partition key. Search
  engines and analytical stores are secondary read models, fed by change data capture. They are not the source of
  truth. I also think about consistency in terms of PACELC, not just CAP, because the everyday trade off is latency
  versus consistency. And I weigh the cost of running it honestly. A well run Postgres usually beats a poorly run
  exotic database.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

"SQL vs NoSQL" is the wrong way to frame it. The real question is: **which data model, consistency model, and operational model fit this service's access patterns?** Default to **PostgreSQL** for transactional business data. It covers relational data, JSON, light search, and moderate scale, with strong guarantees. Pick a specialized store when a **specific, measurable requirement** calls for it. Think massive key-based throughput, write-heavy time series, full-text relevance, graph traversal, or analytics. And usually add it as an **extra** store, fed from the system of record. Don't use it as a replacement.

## The decision inputs

1. **Access patterns**: list the top queries and writes, with QPS, payload size, filters, and sorts. Do you know them up front, or are they ad hoc?
2. **Consistency and transactions**: do several entities need to change atomically? Are stale reads OK, and for how long?
3. **Scale and shape**: data size in 1 and 3 years, write vs read ratio, spikes, hot keys.
4. **Latency and availability targets**: p99 budget, multi-region needs, RPO/RTO.
5. **Query flexibility**: reporting, admin search, questions you can't predict yet.
6. **Operations**: is there a managed service? What are the team's skills? Think about backups, upgrades, on-call, and cost.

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
| Relational | PostgreSQL, MySQL | ACID, joins, constraints, flexible queries, mature tooling | scaling writes beyond one node needs sharding | orders, payments, accounts, most business services |
| Key-value | DynamoDB, Redis | steady low latency, near-unlimited scale (DynamoDB), simple | you must design queries up front; Redis is limited by memory | sessions, carts, idempotency keys, rate limits, user profiles by id |
| Document | MongoDB, Couchbase | aggregates as one document, flexible schema, secondary indexes | cross-document transactions cost more, limited joins | catalogs, content, per-user aggregates |
| Wide-column | Cassandra, ScyllaDB, Bigtable | linear write scaling, multi-DC, tunable consistency | queries only by partition key and clustering order, no joins, tombstones | events, IoT, messaging inboxes, time series |
| Search | OpenSearch, Elasticsearch | relevance ranking, fuzzy matching, facets, aggregations | not a primary store; eventual refresh (~1 s) | product search, log search |
| Graph | Neo4j, Neptune | multi-hop traversals | niche, hard to scale writes | fraud rings, recommendations |
| Columnar OLAP | ClickHouse, BigQuery | scans and aggregations over billions of rows | poor at point updates and OLTP | dashboards, analytics |

## Consistency: CAP and PACELC

**CAP**: during a network **P**artition, a distributed system must choose. Either **C**onsistency (linearizable reads) or **A**vailability (every node answers). **PACELC** adds the everyday trade-off. **E**lse, when there is no partition, you choose between **L**atency and **C**onsistency.

| System | PACELC (typical config) | Notes |
|---|---|---|
| PostgreSQL single primary | PC/EC | replicas are async, so reads from replicas are stale |
| DynamoDB | PA/EL by default | strongly consistent reads are optional (they cost twice the read capacity) |
| Cassandra | PA/EL, tunable | `QUORUM` reads + writes give strong consistency when `R + W > N` |
| MongoDB | PC/EC with majority write concern | tunable read/write concerns |
| Spanner, CockroachDB | PC/EC | distributed transactions, higher write latency |

Here is an example with Cassandra and a replication factor of N = 3. You write at `QUORUM` (W = 2) and read at `QUORUM` (R = 2). That gives R + W = 4 > 3. So every read overlaps at least one replica that holds the latest write.

## Modeling differs fundamentally

In a relational database, you model **entities** and normalize them. Then you write whatever queries you need. In DynamoDB or Cassandra, you model **queries**. You get one table (or partition) per access pattern, denormalized, often with duplicated data.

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

This query is fast at any scale. But what about "all orders over 500 euros last week, across customers"? That needs a new GSI or an export to analytics. In Postgres, it is one `WHERE` clause.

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

- Have one **system of record** for each piece of data. Derived stores are rebuilt from it.
- Feed derived stores via **CDC or an outbox**. Don't use dual writes from application code, because they drift apart on partial failures.
- Each extra store costs you backups, upgrades, monitoring, security reviews, and on-call knowledge. Justify it with a requirement, not curiosity.

## Production story

A team chose MongoDB for a new payments ledger because "schemas slow us down". Six months later, they needed atomic multi-document updates (debit and credit). They needed uniqueness across collections. And they needed finance reports with joins and group-bys. So they had written app-level two-phase updates and nightly export scripts. We moved the ledger to PostgreSQL. It got double-entry tables, constraints (`CHECK`, foreign keys, unique idempotency keys), and a JSONB column for provider-specific metadata. That kept the flexibility they wanted. The product catalog kept its document-friendly shape, but in Postgres JSONB with a GIN index. Product search moved to OpenSearch, fed by Debezium. Now there was one primary database to run instead of two. And the reconciliation incidents stopped.

## Common follow-ups

- **"Is NoSQL more scalable?"** Some NoSQL systems scale writes horizontally by design. The price is query flexibility, and often consistency. Most services never outgrow a single well-tuned relational node.
- **"Schemaless means no schema?"** No. The schema moves into application code, and every reader must handle every historical shape. Use schema validation where the database supports it.
- **"When is Redis the primary store?"** Rarely: rate limits, short-lived sessions, leaderboards. It has persistence options (AOF, RDB). But treat it as volatile unless proven otherwise.
- **"MongoDB has transactions now?"** Yes, multi-document ACID since 4.0. But if you use them heavily, your model is probably relational.
- **"NewSQL?"** CockroachDB, Spanner, and YugabyteDB give you SQL plus horizontal scale. The price is higher latency and cost per transaction. They are good for global, write-heavy relational workloads.

## Pitfalls

- Picking a database for its popularity or resume value instead of the access patterns.
- Modeling DynamoDB or Cassandra like a relational schema (scans, hot partitions).
- Dual writes from application code to two stores.
- Using a search engine as the source of truth.
- Ignoring the cost of operations and the team's expertise.
- Treating eventual consistency as free. Design the UX and reconciliation for it.
