---
title: What is Change Data Capture (CDC)? How does Debezium work and what are its pitfalls?
topic: messaging
kind: concept
difficulty: hard
tags: [cdc, debezium, kafka-connect, outbox]
order: 40
spokenAnswer: >-
  Change data capture streams every committed insert, update and delete from a database as events, by reading the
  database's transaction log, the Postgres WAL or MySQL binlog, rather than polling tables. Debezium is a set of Kafka
  Connect source connectors that do this: they take an initial snapshot, then tail the log and publish change events with
  before and after images to Kafka topics, tracking their position so they resume after restarts. Uses: the outbox pattern
  without polling, feeding search indexes, caches and data warehouses, and migrating from a monolith. Pitfalls: you couple
  consumers to your table schema unless you use the outbox event router, schema changes need care, replication slots can
  fill the disk if the connector is down, delivery is at least once so consumers must be idempotent, and ordering is only
  guaranteed per key.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
flowchart LR
  APP[Service] -->|tx: business row + outbox row| PG[(Postgres)]
  PG -->|WAL / logical replication slot| DBZ[Debezium connector · Kafka Connect]
  DBZ --> K[[Kafka topics]]
  K --> ES[Search indexer] & CACHE[Cache updater] & DWH[Data warehouse] & SVC[Other services]
```

## Change event (simplified)
```json
{ "op": "u", "before": {"id": 42, "status": "PENDING"}, "after": {"id": 42, "status": "PAID"},
  "source": {"lsn": 2370384, "table": "orders"}, "ts_ms": 1765600000000 }
```

## Pitfalls & mitigations
| Pitfall | Mitigation |
|---|---|
| Leaking internal schema to consumers | Outbox + `EventRouter` SMT → publish domain events, not rows |
| Replication slot growth when connector is down (Postgres) | monitor slot lag; heartbeat; alert |
| Duplicates after restart | idempotent consumers (event id / LSN) |
| Big initial snapshot | incremental snapshots |
| Schema evolution | Avro/Protobuf + schema registry |
| Deletes | tombstones for compacted topics |
