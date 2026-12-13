---
title: How do you design DynamoDB partition and sort keys? What is a hot partition?
topic: aws
kind: concept
difficulty: hard
tags: [aws, dynamodb, nosql, data-modeling]
order: 40
spokenAnswer: >-
  In DynamoDB you design the table around access patterns, not entities. I list every query first, then choose a
  partition key with high cardinality that spreads traffic evenly, like user id or order id, and a sort key that supports
  range queries within that partition, like a timestamp or a typed prefix such as ORDER hash date. Single-table design
  stores related entities together so one query fetches an aggregate. Global secondary indexes cover other access
  patterns. A hot partition happens when one key gets disproportionate traffic, like a celebrity user or a date as the
  partition key, which throttles requests even if total capacity is fine. Fixes are write sharding by adding a random
  suffix to the key, caching with DAX, or rethinking the key. Transactions and strong consistency exist but cost more.
createdAt: 2026-12-13T00:00:00.000Z
---

## Process
1. List access patterns (e.g. "get user's orders in last 30 days", "get order by id").
2. Pick **PK** for even distribution, **SK** for ranges/hierarchies.
3. Add GSIs for remaining patterns (GSIs are eventually consistent).

| PK | SK | Item |
|---|---|---|
| `USER#42` | `PROFILE` | user profile |
| `USER#42` | `ORDER#2026-12-01#o-981` | order summary |
| `ORDER#o-981` | `ITEM#1` | order line |

```text
Query PK = "USER#42" AND begins_with(SK, "ORDER#2026-12")
```

## Hot partitions
- Causes: low-cardinality PK (`status`, `date`), viral item.
- Fixes: write sharding `PK = "LEADERBOARD#" + (hash % 10)` + scatter-gather reads, DAX/ElastiCache, adaptive capacity helps but isn't magic.

**Limits to know:** item 400 KB, partition ~3,000 RCU / 1,000 WCU, transactions up to 100 items.
