---
title: Strong vs eventual consistency — how do you ensure data consistency across microservices?
topic: microservices
kind: concept
difficulty: hard
tags: [consistency, cap, pacelc, eventual-consistency, read-your-writes, outbox, saga, reconciliation]
order: 120
spokenAnswer: >-
  Inside one service and one database, I get strong consistency from ACID transactions. So I keep any invariant that
  must never break inside one aggregate and one transaction. An example is an account balance that can never go below
  zero. Across services there is no shared transaction. So I accept eventual consistency and build it to be safe.
  Changes are published reliably with the transactional outbox. Consumers are idempotent, so duplicates do nothing.
  They handle events that arrive out of order with version numbers, and by partitioning on the aggregate id. Business
  processes with many steps run as sagas with compensations. The user experience has to be honest about this. For
  example, show an order as pending until payment confirms. And give the user read your writes, so they see their own
  change right away. Sometimes the business truly needs a strong guarantee, like not overselling the last ticket. Then I
  keep that decision in a single owner service. I use a conditional update or a reservation, or I call the owner
  synchronously. And I always add a reconciliation job. It compares sources of truth and repairs drift. Eventually
  consistent systems need a safety net, and a way to prove they actually converged.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Consistency is not a single on/off switch. You pick **where** you need strong guarantees. Usually that is a handful of invariants: money, stock, uniqueness. You keep those inside **one service, one aggregate, one local transaction**. Everything that crosses a service boundary is **eventually consistent by design**. You make that safe with four tools: reliable publishing (outbox), idempotent consumers that handle ordering, sagas for multi-step processes, and reconciliation to catch what slips through. Then you make the UX show what is really going on (`PENDING`, read-your-writes).

## The consistency spectrum

Here they are from strongest to weakest, with what each one means for a client:

| Model | Guarantee | Where you meet it |
|---|---|---|
| Linearizable | Every operation seems to take effect at one instant between call and return; reads see the latest write | Single-leader DB on the primary, etcd/ZooKeeper, Spanner |
| Sequential | All clients see the same order of operations, but not always in real time | Some replicated logs |
| Causal | If A caused B, everyone sees A before B | Causal+ stores, carefully keyed Kafka partitions |
| Read-your-writes | A client always sees its own writes | Reading from the primary after a write, session tokens |
| Monotonic reads | A client never sees time go backwards | Sticky routing to one replica |
| Eventual | If writes stop, replicas converge | Async replicas, event-driven read models, caches |

Interviewers look for two points:

- **ACID "C" is not CAP "C".** ACID consistency means your invariants hold after a transaction. CAP consistency means linearizability.
- **Most user-facing flows only need read-your-writes and monotonic reads**, not global linearizability. Those are much cheaper to provide.

### CAP and PACELC

CAP says that during a network **P**artition, you choose **A**vailability or **C**onsistency. PACELC adds the part that matters 99.9% of the time. **E**lse, when there is no partition, you trade **L**atency against **C**onsistency. A synchronous replica in another region gives you stronger consistency, but it adds tens of milliseconds to every commit. An async replica is fast, but it may lag behind.

## Strong consistency inside a boundary

An aggregate is the unit of consistency. Invariants that must never break live in one place:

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

For hot rows, a single conditional statement is even stronger, and cheaper than read-modify-write:

```sql
UPDATE ticket_stock
   SET remaining = remaining - 1
 WHERE event_id = :id AND remaining > 0;   -- 1 row = sold, 0 rows = sold out
```

No other service may write to `ticket_stock`. Other services ask the owner (with a sync call or a command), or they react to its events.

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

Never dual-write (`save()` then `kafka.send()`). Write an outbox row in the same transaction, and let a relay publish it. Delivery becomes at-least-once, and no events get lost.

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

Use the aggregate id as the Kafka key. That gives you ordering per aggregate, because Kafka only guarantees order within a partition. Version checks protect you when ordering breaks anyway (replays, multiple producers, rebalances).

### 3. Sagas for business processes

"Place order → reserve stock → charge card → confirm" is a saga. Each step is a local transaction with a compensation. Other parts of the system can see the in-between states. So mark them clearly (`PENDING_PAYMENT`), and make other flows respect them.

### 4. Reconcile

Even with all of the above, bugs, manual fixes, and replays cause drift. A reconciliation job compares two sources of truth. For example: orders vs payments vs the payment provider's settlement file. It reports mismatches as a metric. Then it either repairs them on its own or opens a ticket. This is how you *prove* that the system converges.

## UX patterns for eventual consistency

| Situation | Pattern |
|---|---|
| User just submitted something | Return `202 Accepted` + resource id, show "processing", poll or push via WebSocket/SSE |
| User reloads and must see their change | Read-your-writes: read from the owner/primary for N seconds after a write, or pass a version token and wait until the read model catches up |
| List pages built from projections | Accept lag, show "last updated", optimistic UI updates |
| Money or stock shown to the user | Read from the owner service, not a cache |

Here is a neat trick for read-your-writes with CQRS. The command returns the new `version`. The query endpoint accepts `?minVersion=`. It waits briefly (or returns 409/retry) until the projection reaches that version.

## Choosing per use case

| Data | Consistency needed | Technique |
|---|---|---|
| Account balance, ticket stock | Strong, single writer | One service, conditional update or optimistic lock |
| Unique username / email | Strong | Unique constraint in the owner DB |
| Order status shown to buyer | Read-your-writes | Read from owner or version-aware query |
| Product search, recommendations | Eventual (seconds to minutes) | Event-fed read model |
| Analytics, reporting | Eventual (minutes to hours) | CDC into a warehouse |
| Cross-service totals (order paid = payment captured) | Eventual + verified | Saga + reconciliation |

## Production story

An e-commerce team had Order and Payment services. After commit, Payment sent `PaymentCaptured` with a direct `kafkaTemplate.send()`. During a rolling restart of the brokers, a few hundred sends failed. They were only logged. Customers were charged, but their orders stayed `PENDING_PAYMENT`. Support found out from complaints two days later. The fix had three parts. First, an outbox in Payment, so no more lost events. Second, version-checked idempotent consumers in Order, so replays became safe. Third, a reconciliation job every 15 minutes that compared captured payments with order status and emitted `reconciliation_mismatch_total`. The first run found 312 old mismatches. Since then, the metric sits at zero. When it doesn't, someone gets paged before customers notice.

## Common follow-ups

- **"How do you handle a consumer that is an hour behind?"** Lag is a metric with an alert. The UX must tolerate it. Idempotent consumers let you scale out by partitions and catch up safely.
- **"Can't you just use a distributed transaction?"** 2PC blocks and ties availability together. Kafka and most APIs don't support it. Sagas + outbox are the practical answer.
- **"What about two services writing the same entity?"** Avoid it. Each piece of data has one owner. Everyone else sends commands or keeps a read-only copy.
- **"Can you get causal consistency with Kafka?"** Per key, yes: same key, same partition, one producer per key. Across keys, you need explicit causality metadata (versions, vector clocks) or a single partition.
- **"How do you test eventual consistency?"** Use contract tests for event schemas. Use integration tests with Testcontainers that assert convergence with Awaitility. And use chaos tests that drop or duplicate messages.

## Pitfalls

- Dual writes to the DB and the broker without an outbox.
- "Last write wins" by wall-clock timestamp across machines. Clock skew silently loses updates. Use versions from the owner instead.
- Caching data that needs strong consistency (balances, stock) and reading it to make decisions.
- Read replicas behind a "save, then redirect to view" flow. This leads to "my change disappeared" bug reports.
- No reconciliation, so customers are the ones who discover drift.
- Treating "eventual" as "someone will notice eventually". Define and measure a convergence SLO (for example, 99% of events applied within 5 seconds).
