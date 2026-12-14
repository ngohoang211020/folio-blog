---
title: What is Change Data Capture (CDC)? How does Debezium work and what are its pitfalls?
topic: messaging
kind: concept
difficulty: hard
tags: [cdc, debezium, kafka-connect, outbox, postgres, wal, replication-slot]
order: 40
spokenAnswer: >-
  Change data capture means streaming every committed insert, update and delete out of a database as events. You do it
  by reading the database's own transaction log, the Postgres WAL or the MySQL binlog. You do not poll tables with an
  updated at column. Debezium is the most common tool for this. It runs as Kafka Connect source connectors, or
  embedded, or as Debezium Server. On first start, it takes a consistent snapshot. Then it follows the log through a
  replication slot. It publishes change events, with before and after images, to one Kafka topic per table. It stores
  the log position as its offset, so it resumes exactly where it stopped. Because it reads the log, it sees only
  committed data and never misses a change. And the source app does not change at all. I use it mainly for the
  transactional outbox without a poller, and to feed search indexes, caches and the warehouse. I always mention these
  pitfalls. Raw table events couple consumers to your schema, so I prefer the outbox event router. A Postgres
  replication slot keeps WAL while the connector is down, and it can fill the disk, so I monitor slot lag. Delivery is
  at least once, so consumers must be idempotent. And ordering is guaranteed per key, not globally.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

**Change Data Capture (CDC)** turns a database's transaction log into a stream of events. You do not ask the database "what changed since 10:05?" (that is polling). Instead, you read the log that the database already writes for crash recovery and replication. **Debezium** is an open-source set of CDC connectors for Postgres, MySQL/MariaDB, SQL Server, Oracle, MongoDB, Db2, and others. You usually deploy it on **Kafka Connect**. It turns log entries into structured change events on Kafka topics.

Here is the senior-level point. CDC is excellent plumbing. But **raw table-level events are an integration anti-pattern** when other teams consume them. Use CDC to ship *domain events* from an outbox table. Monitor the replication slot as if it were a production database, because it is one. And design consumers for at-least-once delivery.

## Why log-based CDC beats polling

| Approach | Captures deletes? | Sees every intermediate state? | Load on DB | Latency | Needs app changes? |
|---|---|---|---|---|---|
| Poll `WHERE updated_at > :last` | No (unless you soft delete) | No, only the latest | Repeated index scans | The poll interval | Needs `updated_at` everywhere |
| Database triggers that write to an audit table | Yes | Yes | An extra write per row, inside the tx | Low | Trigger DDL |
| Dual write (save to the DB, then send to Kafka) | Yes | Yes | None | Low | Yes, and it is **not atomic** |
| **Log-based CDC** | Yes | Yes | Reads the log, minimal | Under a second | None |

CDC exists to remove the dual-write trap. Say the DB commit succeeds and the Kafka send fails, or the pod dies between the two. Then the two systems drift apart, and nobody notices.

## How Debezium works under the hood (Postgres)

1. **Logical decoding.** Postgres writes every change to the WAL. With `wal_level = logical`, it can decode the WAL into row-level changes through an output plugin. Debezium uses the built-in `pgoutput` plugin, the same one that native logical replication uses. So you do not need to install anything on the server.
2. **Publication and replication slot.** Debezium creates (or uses) a `PUBLICATION` that lists the tables. It also creates a **logical replication slot**. The slot is a bookmark on the server. Postgres promises to **keep all WAL** from the slot's `confirmed_flush_lsn` onward, until the consumer acknowledges it.
3. **Snapshot.** On first start (`snapshot.mode=initial`), Debezium opens a repeatable-read transaction and records the LSN. It reads every captured table and emits `op: "r"` (read) events. Then it streams from the recorded LSN, so there is no gap and no overlap. Newer versions support **incremental snapshots**, driven by a signaling table. They read chunks by primary key while streaming continues. So you can re-snapshot a single table without stopping the pipeline.
4. **Streaming.** Changes arrive in commit order. Each one becomes a change event with `before`, `after`, `op` (`c`, `u`, `d`, `r`), `source` metadata (LSN, txId, table, timestamp), and `ts_ms`.
5. **Offsets.** Kafka Connect stores the last processed LSN in its offsets topic. Every so often, Debezium confirms that LSN back to Postgres. Then the slot can move forward, and old WAL can be recycled.
6. **Keys and topics.** By default, there is one topic per table (`server.schema.table`). The Kafka message key is the row's primary key. So all changes to one row land in the same partition and stay in order.

MySQL works in a similar way, but it reads the **binlog** (`binlog_format=ROW`, `binlog_row_image=FULL`). It tracks its position with GTIDs. It also keeps a **schema history topic**, because the binlog does not carry the full table schema.

```mermaid
flowchart LR
  APP["Order service"] -->|"one tx: orders row + outbox row"| PG[("Postgres")]
  PG -->|"WAL via pgoutput"| SLOT["Replication slot"]
  SLOT --> DBZ["Debezium on Kafka Connect"]
  DBZ -->|"EventRouter SMT"| K[["Kafka topics"]]
  DBZ -.->|"offsets LSN"| OFF[["connect-offsets"]]
  K --> ES["Search indexer"]
  K --> CACHE["Cache invalidator"]
  K --> DWH["Warehouse sink"]
```

## A change event

```json
{
  "before": { "id": 42, "status": "PENDING" },
  "after":  { "id": 42, "status": "PAID" },
  "op": "u",
  "source": { "connector": "postgresql", "table": "orders", "lsn": 2370384, "txId": 9812 },
  "ts_ms": 1765600000000
}
```

A note: in Postgres, the `before` image holds all columns only if the table has `REPLICA IDENTITY FULL`. With the default, it holds just the primary key. This surprises people who expect old values for auditing.

## The outbox pattern with Debezium

Do not expose the `orders` table. Instead, the service writes a business row **and** an outbox row in the same transaction. Debezium captures only the outbox table. The **Outbox Event Router** SMT reshapes each row into a clean event, routed by `aggregate_type`.

```java
// Spring Boot 3 / JPA. Both writes commit or neither does.
@Service
@RequiredArgsConstructor
public class OrderService {
    private final OrderRepository orders;
    private final OutboxRepository outbox;
    private final ObjectMapper json;

    @Transactional
    public Order markPaid(UUID orderId, String paymentRef) {
        Order order = orders.findById(orderId).orElseThrow();
        order.markPaid(paymentRef);                       // domain rule enforced here

        outbox.save(new OutboxEvent(
            UUID.randomUUID(),                            // event id, used for consumer dedup
            "Order",                                      // aggregate_type -> topic routing
            orderId.toString(),                           // aggregate_id   -> Kafka key (ordering)
            "OrderPaid",                                  // type header
            json.valueToTree(new OrderPaid(orderId, paymentRef, Instant.now()))
        ));
        return order;                                     // no Kafka call in the request path
    }
}
```

Here is the connector configuration (shortened):

```json
{
  "connector.class": "io.debezium.connector.postgresql.PostgresConnector",
  "plugin.name": "pgoutput",
  "slot.name": "orders_outbox",
  "publication.name": "orders_outbox_pub",
  "table.include.list": "public.outbox_event",
  "topic.prefix": "orders",
  "heartbeat.interval.ms": "10000",
  "transforms": "outbox",
  "transforms.outbox.type": "io.debezium.transforms.outbox.EventRouter",
  "transforms.outbox.route.by.field": "aggregate_type"
}
```

You can clean the outbox table aggressively. You can even delete rows right after the insert, in the same transaction. Debezium reads the WAL, not the table.

## Consuming idempotently

```java
@KafkaListener(topics = "outbox.event.Order", groupId = "search-indexer")
public void on(ConsumerRecord<String, String> rec) {
    String eventId = new String(rec.headers().lastHeader("id").value(), StandardCharsets.UTF_8);
    // INSERT ... ON CONFLICT DO NOTHING returns 0 rows if we already processed it
    if (processed.markIfNew(eventId)) {
        indexer.apply(rec.value());
    }
}
```

## Production story

A team ran Debezium for an outbox on a mostly quiet Postgres database. Another, busy database on the **same server** produced lots of WAL. The captured tables rarely changed, so Debezium had nothing to confirm. The slot's `restart_lsn` never moved. WAL piled up to hundreds of gigabytes, until the disk alarm fired. The fix had two parts. First, they turned on `heartbeat.interval.ms` with a `heartbeat.action.query` that writes to a tiny heartbeat table, so the slot moves forward. Second, they added an alert on the retained WAL size from `pg_replication_slots`. On Postgres 13+, they also set `max_slot_wal_keep_size` as a safety valve. They accepted that if this limit is hit, the slot is invalidated and a re-snapshot is needed. That is far better than the primary going down.

```sql
SELECT slot_name, active,
       pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn)) AS retained_wal
FROM pg_replication_slots;
```

## Delivery guarantees

- **At least once** by default. After a crash, Connect restarts from the last committed offset, so a few events go out again. Kafka Connect supports exactly-once for source connectors (KIP-618, Kafka 3.3+), and recent Debezium versions support it for several connectors. But consumers should still be idempotent, because downstream side effects are not covered.
- **Ordering** is per Kafka partition, so per primary key (or per `aggregate_id` with the outbox). There is no global order across tables or keys.
- **Transactions** are not kept as units by default. A multi-row transaction becomes many events. Debezium can emit transaction metadata (BEGIN/END markers with event counts) if a consumer needs to put them back together.

## Common follow-ups

- **Why not just publish to Kafka from the service after the commit?** That is a dual write. A crash between the commit and the send loses the event. Sending before the commit can publish something that later rolls back.
- **What happens on a schema change?** Postgres pgoutput sends relation metadata, so new columns show up in events. Use Avro or Protobuf with a schema registry, and follow compatible evolution (add optional fields, never rename in place). With the outbox, your payload schema is separate from the table anyway.
- **How do you handle deletes for compacted topics?** Debezium emits a delete event and then a **tombstone** (the key with a null value). Then log compaction can drop the key.
- **Failover?** In the past, logical slots were not copied to standbys. So after a primary failover, the slot was gone. Postgres 17 adds failover slots that sync to standbys. On older versions, plan for a re-snapshot, or use your cloud provider's mechanism.
- **CDC vs Kafka Streams/Flink?** CDC gets data out of the database. Stream processors transform and join it. People often combine them.

## Pitfalls

- Exposing raw table events to other teams. Your column rename becomes their outage. Publish domain events through an outbox.
- Not monitoring replication slots. Retained WAL can fill the primary's disk. Alert on lag and on `active = false`.
- Forgetting `REPLICA IDENTITY FULL` when you need old values. Or turning it on everywhere and bloating the WAL.
- Large initial snapshots on huge tables without incremental snapshots, which block the pipeline for hours.
- Assuming exactly-once or global ordering downstream.
- Leaving an abandoned slot after you retire a connector. Drop it explicitly with `pg_drop_replication_slot`.
- Running the connector as a superuser. Grant only `REPLICATION` and `SELECT` on the captured tables, and create the publication ahead of time.
