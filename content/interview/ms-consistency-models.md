---
title: Strong vs eventual consistency — how do you ensure data consistency across microservices?
topic: microservices
kind: concept
difficulty: hard
tags: [consistency, cap, pacelc, eventual-consistency, read-your-writes, outbox, saga, reconciliation]
order: 120
spokenAnswer: >-
  Inside one service and one database I get strong consistency from ACID transactions, so I keep any invariant that must
  never break inside one aggregate and one transaction, for example an account balance that can never go negative. Across
  services there is no shared transaction, so I accept eventual consistency and engineer it to be safe. Changes are
  published reliably with the transactional outbox, consumers are idempotent so duplicates do nothing, and they handle
  out-of-order events with version numbers and by partitioning on the aggregate id. Multi-step business processes run
  as sagas with compensations. The user experience has to be honest about it, for example showing an order as pending
  until payment confirms, and giving the user read-your-writes so they see their own change immediately. Where the
  business truly needs a strong guarantee, like not overselling the last ticket, I keep that decision in a single owner
  service and use a conditional update or a reservation, or I call the owner synchronously. And I always add a
  reconciliation job that compares sources of truth and repairs drift, because eventually consistent systems need a
  safety net and a way to prove they actually converged.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Consistency is not a single switch. You pick **where** you need strong guarantees (usually a handful of invariants: money, stock, uniqueness) and keep those inside **one service, one aggregate, one local transaction**. Everything that crosses a service boundary is **eventually consistent by design**, and you make that safe with four mechanisms: reliable publication (outbox), idempotent and order-aware consumers, sagas for multi-step processes, and reconciliation to catch what slips through. Then you make the UX reflect reality (`PENDING`, read-your-writes).

## The consistency spectrum

Strongest to weakest, with what each means for a client:

| Model | Guarantee | Where you meet it |
|---|---|---|
| Linearizable | Every operation appears to take effect at one instant between call and return; reads see the latest write | Single-leader DB on the primary, etcd/ZooKeeper, Spanner |
| Sequential | All clients see the same order of operations, not necessarily real-time | Some replicated logs |
| Causal | If A caused B, everyone sees A before B | Causal+ stores, carefully keyed Kafka partitions |
| Read-your-writes | A client always sees its own writes | Reading from primary after a write, session tokens |
| Monotonic reads | A client never sees time go backwards | Sticky routing to one replica |
| Eventual | If writes stop, replicas converge | Async replicas, event-driven read models, caches |

Two points interviewers look for:

- **ACID "C" is not CAP "C".** ACID consistency means your invariants hold after a transaction; CAP consistency means linearizability.
- **Most user-facing flows only need read-your-writes and monotonic reads**, not global linearizability. That is much cheaper to provide.

### CAP and PACELC

CAP says that during a network **P**artition you choose **A**vailability or **C**onsistency. PACELC adds the part that matters 99.9% of the time: **E**lse (no partition) you trade **L**atency against **C**onsistency. A synchronous replica in another region gives you stronger consistency and adds tens of milliseconds to every commit; an async replica is fast and may lag.

## Strong consistency inside a boundary

An aggregate is the unit of consistency. Invariants that must never break go in one place:

```java
@Entity
class Account {
    @Id UUID id;
    long balanceCents;
    @Version long version;            // optimistic lock: concurrent updates conflict

    void withdraw(long amount) {
        if (amount > balanceCents) throw new InsufficientFunds(id);
        balanceCents -= amount;
    }
}
```

For hot rows, a single conditional statement is even stronger and cheaper than read-modify-write:

```sql
UPDATE ticket_stock
   SET remaining = remaining - 1
 WHERE event_id = :id AND remaining > 0;   -- 1 row = sold, 0 rows = sold out
```

No other service may write `ticket_stock`. Others ask the owner (sync call or command) or react to its events.

## Eventual consistency across boundaries, done safely

```mermaid
flowchart LR
    A["Order service<br/>local tx: order + outbox"] --> R["Relay<br/>Debezium / poller"]
    R --> K["Kafka topic<br/>key = orderId"]
    K --> B["Billing consumer<br/>idempotent, versioned"]
    K --> C["Search read model<br/>upsert if newer"]
    B --> REC["Nightly reconciliation"]
    A --> REC
```

### 1. Publish reliably

Never dual-write (`save()` then `kafka.send()`). Write an outbox row in the same transaction; a relay publishes it. Delivery becomes at-least-once with no lost events.

### 2. Consume idempotently and in order

```java
@KafkaListener(topics = "orders")
@Transactional
public void on(OrderEvent e) {
    // 1. dedupe: insert fails silently if we've seen this event id
    if (inbox.insertIfAbsent(e.eventId()) == 0) return;
    // 2. ignore stale versions (out-of-order delivery after retries or replays)
    int updated = jdbc.update("""
        UPDATE order_view SET status = ?, version = ?
         WHERE order_id = ? AND version < ?""",
        e.status().name(), e.version(), e.orderId(), e.version());
    if (updated == 0) {
        jdbc.update("""
            INSERT INTO order_view(order_id, status, version) VALUES (?, ?, ?)
            ON CONFLICT (order_id) DO NOTHING""",
            e.orderId(), e.status().name(), e.version());
    }
}
```

Using the aggregate id as the Kafka key gives per-aggregate ordering, because ordering is only guaranteed within a partition. Version checks protect you when ordering is violated anyway (replays, multiple producers, rebalances).

### 3. Sagas for business processes

"Place order → reserve stock → charge card → confirm" is a saga. Each step is a local transaction with a compensation. Intermediate states are visible, so mark them explicitly (`PENDING_PAYMENT`) and make other flows respect them.

### 4. Reconcile

Even with all of the above, bugs, manual fixes and replays cause drift. A reconciliation job compares two sources of truth (orders vs payments vs the payment provider's settlement file), reports mismatches as a metric, and either auto-repairs or opens a ticket. This is how you *prove* the system converges.

## UX patterns for eventual consistency

| Situation | Pattern |
|---|---|
| User just submitted something | Return `202 Accepted` + resource id, show "processing", poll or push via WebSocket/SSE |
| User reloads and must see their change | Read-your-writes: read from the owner/primary for N seconds after a write, or pass a version token and wait until the read model has caught up |
| List pages built from projections | Accept lag, show "last updated", optimistic UI updates |
| Money or stock shown to user | Read from the owner service, not a cache |

A neat trick for read-your-writes with CQRS: the command returns the new `version`; the query endpoint accepts `?minVersion=` and waits briefly (or returns 409/retry) until the projection reaches it.

## Choosing per use case

| Data | Consistency needed | Technique |
|---|---|---|
| Account balance, ticket stock | Strong, single writer | One service, conditional update or optimistic lock |
| Unique username / email | Strong | Unique constraint in the owner DB |
| Order status shown to buyer | Read-your-writes | Read from owner or version-aware query |
| Product search, recommendations | Eventual (seconds to minutes) | Event-fed read model |
| Analytics, reporting | Eventual (minutes to hours) | CDC into warehouse |
| Cross-service totals (order paid = payment captured) | Eventual + verified | Saga + reconciliation |

## Production story

An e-commerce team had Order and Payment services. Payment emitted `PaymentCaptured` with a direct `kafkaTemplate.send()` after commit. During a broker rolling restart, a few hundred sends failed and were only logged. Customers were charged but orders stayed `PENDING_PAYMENT`, and support found out from complaints two days later. The fix had three parts: an outbox in Payment (no more lost events), version-checked idempotent consumers in Order (replays became safe), and a reconciliation job every 15 minutes comparing captured payments with order status, emitting `reconciliation_mismatch_total`. The first run found 312 historical mismatches; since then the metric sits at zero, and when it is not, someone is paged before customers notice.

## Common follow-ups

- **"How do you handle a consumer that is behind for an hour?"** Lag is a metric with an alert; UX must tolerate it; idempotent consumers let you scale out by partitions and catch up safely.
- **"Can't you just use a distributed transaction?"** 2PC blocks, couples availability and is unsupported by Kafka and most APIs. Sagas + outbox are the practical answer.
- **"What about two services writing the same entity?"** Avoid it. One owner per piece of data; everyone else sends commands or keeps a read-only copy.
- **"Is causal consistency achievable with Kafka?"** Per key, yes: same key, same partition, single producer per key. Across keys you need explicit causality metadata (versions, vector clocks) or a single partition.
- **"How do you test eventual consistency?"** Contract tests for event schemas, integration tests with Testcontainers that assert convergence with Awaitility, and chaos tests that drop or duplicate messages.

## Pitfalls

- Dual writes to DB and broker without an outbox.
- "Last write wins" by wall-clock timestamp across machines; clock skew silently loses updates. Use versions from the owner.
- Caching data that needs strong consistency (balances, stock) and reading it for decisions.
- Read replicas behind a "save then redirect to view" flow, producing "my change disappeared" bug reports.
- No reconciliation, so drift is discovered by customers.
- Treating "eventual" as "eventually someone will notice"; define and measure a convergence SLO (for example 99% of events applied within 5 seconds).
