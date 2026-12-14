---
title: How do you design DynamoDB partition and sort keys? What is a hot partition?
topic: aws
kind: concept
difficulty: hard
tags: [aws, dynamodb, nosql, data-modeling, single-table-design, gsi]
order: 40
spokenAnswer: >-
  With DynamoDB, I design backwards from the access patterns. There are no joins and no ad hoc queries at scale. First,
  I write down every query the application needs, with its frequency and latency target. Then I choose the partition
  key. DynamoDB hashes it to decide which physical partition stores the item. So it needs high cardinality and evenly
  spread traffic, like a customer ID or an order ID. The sort key orders items inside that partition and enables range
  queries. So I use timestamps or typed prefixes, such as ORDER hash date. With single table design, related entities
  share a partition key. Then one Query returns a customer and their recent orders together. The remaining access
  patterns get global secondary indexes. Those are eventually consistent and cost extra writes. A hot partition is when
  one key value gets far more than its share of traffic. Each partition can serve about three thousand read units and
  one thousand write units per second. So a viral product, or a date used as a partition key, gets throttled even when
  the table's total capacity looks fine. Adaptive capacity helps. But the real fixes are better keys, write sharding
  with a suffix and scatter gather reads, or caching hot reads with DAX.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

DynamoDB is a **distributed hash table with sorted ranges inside each hash bucket**. The **partition key** decides *where* an item lives, and so how the load spreads. The **sort key** decides the *order* inside the partition, and so which range queries you can run. You design keys from a written list of **access patterns**. Put related items under the same partition key when you read them together. Add **GSIs** for other patterns. And avoid **hot partitions** by choosing high-cardinality keys (keys with many distinct values) or by sharding writes.

## How it works under the hood

- Each table is split into **partitions**. These are storage units on SSD, copied across 3 AZs. DynamoDB hashes the partition key to pick a partition.
- Each partition is limited to about **3,000 RCU and 1,000 WCU per second** and about **10 GB** of data. When a partition grows past its size or throughput, DynamoDB **splits** it automatically.
- 1 RCU = one strongly consistent read of up to 4 KB per second (or two eventually consistent reads). 1 WCU = one write of up to 1 KB per second. Transactional operations cost double.
- **The item size limit is 400 KB**, including attribute names.
- **Adaptive capacity** moves throughput to hot partitions. It can even put very hot items on their own partitions. But **a single partition key value can never go past the per-partition limits**.
- `Query` reads items of **one partition key**. You can add a sort-key condition (`=`, `<`, `between`, `begins_with`). It returns up to 1 MB per page. `Scan` reads everything and should not be on the hot path.
- `FilterExpression` runs **after** the read. So you still pay for the items it filters out.

```mermaid
flowchart LR
  REQ["PutItem PK=USER#42"] --> H["hash(USER#42)"]
  H --> P1["Partition A: USER#17, USER#42 ..."]
  H -.-> P2["Partition B"]
  H -.-> P3["Partition C"]
  P1 --> SORT["Items sorted by SK: ORDER#2026-11-30, ORDER#2026-12-01, PROFILE"]
```

## The design process

1. **List the access patterns** with their expected volume.
2. Identify the **entities and relationships**.
3. Choose PK/SK for the **main access patterns**. Put items you read together in the same place.
4. Add **GSIs** (or LSIs, rarely) for the rest. Think about sparse indexes.
5. Estimate **item sizes and RCU/WCU for each pattern**. Check for hot keys.
6. Validate with a load test that uses realistic key distributions.

### Worked example: orders

| # | Access pattern | Volume |
|---|---|---|
| AP1 | Get the customer profile | high |
| AP2 | List a customer's orders, newest first, by date range | high |
| AP3 | Get an order with its line items | high |
| AP4 | List orders by status for ops (for example, all `PENDING` older than 1h) | low |
| AP5 | Find an order by its external payment reference | medium |

**Single-table design**

| PK | SK | Attributes | GSI1PK | GSI1SK |
|---|---|---|---|---|
| `CUST#42` | `PROFILE` | name, email | | |
| `CUST#42` | `ORDER#2026-12-01T10:15Z#o981` | status, total | `STATUS#PENDING#3` | `2026-12-01T10:15Z` |
| `ORDER#o981` | `META` | customerId, total, paymentRef | | |
| `ORDER#o981` | `ITEM#001` | sku, qty, price | | |
| `ORDER#o981` | `ITEM#002` | sku, qty, price | | |
| `PAYREF#pi_abc` | `ORDER#o981` | | | |

- AP1: `GetItem(PK=CUST#42, SK=PROFILE)`.
- AP2: `Query(PK=CUST#42, SK between ORDER#2026-11-01 and ORDER#2026-12-31~, ScanIndexForward=false)`.
- AP3: `Query(PK=ORDER#o981)` returns META + all ITEMs in one request.
- AP4: GSI1 on `STATUS#PENDING#<shard>`. This is a **sparse** index. Only items that have `GSI1PK` set show up in it. We remove the attribute when the order completes, so the index stays small. The `#3` suffix is a shard (0-9), so there is no single hot `PENDING` key.
- AP5: a lookup item `PAYREF#...` (or a GSI on `paymentRef`).

The order summary under `CUST#42` copies some order data. Denormalization is normal in DynamoDB. Keep the copies consistent with `TransactWriteItems` or through DynamoDB Streams.

## Java (AWS SDK v2, enhanced client)

```java
@DynamoDbBean
public class OrderItem {
    private String pk, sk, status, gsi1pk, gsi1sk;
    private long totalMinor;

    @DynamoDbPartitionKey @DynamoDbAttribute("PK") public String getPk() { return pk; }
    @DynamoDbSortKey      @DynamoDbAttribute("SK") public String getSk() { return sk; }
    @DynamoDbSecondaryPartitionKey(indexNames = "GSI1") public String getGsi1pk() { return gsi1pk; }
    @DynamoDbSecondarySortKey(indexNames = "GSI1")      public String getGsi1sk() { return gsi1sk; }
    // other getters/setters omitted
}

public List<OrderItem> recentOrders(String customerId, Instant from, Instant to) {
    var table = enhanced.table("app", TableSchema.fromBean(OrderItem.class));
    var cond = QueryConditional.sortBetween(
        Key.builder().partitionValue("CUST#" + customerId).sortValue("ORDER#" + from).build(),
        Key.builder().partitionValue("CUST#" + customerId).sortValue("ORDER#" + to + "~").build());
    return table.query(r -> r.queryConditional(cond).scanIndexForward(false).limit(50))
                .items().stream().limit(50).toList();     // paginates lazily under the hood
}

// Conditional write: create only if absent (idempotent create, optimistic concurrency)
table.putItem(PutItemEnhancedRequest.builder(OrderItem.class).item(item)
    .conditionExpression(Expression.builder().expression("attribute_not_exists(PK)").build())
    .build());
```

## Hot partitions

A hot partition happens when traffic for one partition key value (or a few) is more than one partition can serve. You get `ProvisionedThroughputExceededException` and throttling, **even though most of the table-level capacity is unused**.

| Cause | Example | Fix |
|---|---|---|
| Low-cardinality PK | `PK = status` or `PK = 2026-12-13` | add a high-cardinality part; shard |
| Viral item | one product page read 50k/s | DAX or ElastiCache in front, a CDN for public data |
| Write-heavy aggregate | global counter, leaderboard | write sharding + aggregation from time to time |
| Time-ordered writes on one key | an IoT device stream under one PK | `DEVICE#id#yyyyMMddHH` buckets |
| Big partitions with LSIs | item collection > 10 GB | avoid LSIs (they cap item collections at 10 GB) |

### Write sharding

```java
// Spread writes for a hot logical key over N physical keys
int shard = ThreadLocalRandom.current().nextInt(10);            // or hash(orderId) % 10 for deterministic reads
String pk = "LEADERBOARD#2026-12-13#" + shard;

// Reads: scatter-gather over all shards in parallel, then merge
List<CompletableFuture<List<Score>>> parts = IntStream.range(0, 10)
    .mapToObj(s -> CompletableFuture.supplyAsync(() -> queryTop("LEADERBOARD#2026-12-13#" + s, 100), vexec))
    .toList();
List<Score> top = parts.stream().flatMap(f -> f.join().stream())
    .sorted(Comparator.comparingLong(Score::points).reversed()).limit(100).toList();
```

Use a **random suffix** when you only need aggregated reads. Use a **calculated suffix** (`hash(id) % N`) when you need to fetch one specific item without scatter-gather.

## Other key considerations

| Topic | Guidance |
|---|---|
| GSIs | eventually consistent, with their own throughput; a GSI with too little capacity throttles writes to the base table |
| LSIs | offer a strongly consistent option, but you must create them with the table; 10 GB item collection limit |
| Capacity mode | on-demand for spiky or unknown load, provisioned + auto scaling for steady load (cheaper) |
| Transactions | up to 100 items, ~2x cost; use them for invariants, not for everything |
| TTL | free expiry for sessions and idempotency keys; deletion is not instant (it can lag) |
| Streams | CDC for projections, search indexing, cache invalidation (24h retention) |
| Pagination | turn `LastEvaluatedKey` into an opaque cursor for your API |

## Production story

An analytics team used `PK = eventDate` so they could "query a day's events easily". At launch, the table had plenty of provisioned WCU. Yet writes throttled heavily. Why? All of today's events hit one partition key, capped at about 1,000 WCU. They changed to `PK = eventDate#shard(0..19)`, with a deterministic shard from `hash(userId)`. That spread writes over 20 keys, and the throttling went away. The daily batch job then queried 20 partitions in parallel. Later, they moved the analytical queries to S3 export + Athena. That is what they should have used from the start for ad-hoc aggregation.

## Common follow-ups

- **"Single-table or multi-table?"** Single-table means fewer round trips for related data. Multi-table is easier to reason about, and it's fine when you rarely read entities together. Don't force single-table everywhere.
- **"How do you handle new access patterns later?"** Add a GSI (it backfills online). Or build a projection fed by Streams into another table or OpenSearch.
- **"Strong vs eventual consistency?"** Reads on the base table can be strongly consistent (2x RCU). GSI reads are always eventually consistent.
- **"When is DynamoDB the wrong choice?"** Ad-hoc analytics, complex joins, relational queries that keep changing, or many-to-many reporting. Use Postgres/Aurora or a warehouse for those.

## Pitfalls

- Designing tables like a relational schema, then running `Scan` with filters.
- Low-cardinality partition keys (status, type, date).
- Using `FilterExpression` to narrow results, and paying for everything it read.
- Large items near 400 KB. Store blobs in S3 and keep a pointer.
- Forgetting GSI capacity, which throttles writes on the base table.
- Treating adaptive capacity as a replacement for good key design.
