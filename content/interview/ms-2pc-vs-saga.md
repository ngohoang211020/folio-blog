---
title: Distributed transactions — why not two-phase commit (2PC), and what do you use instead?
topic: microservices
kind: concept
difficulty: medium
tags: [2pc, xa, saga, distributed-transactions, tcc, outbox, consistency]
order: 130
spokenAnswer: >-
  Two-phase commit has a coordinator ask every participant to prepare, which means each one writes its changes durably,
  keeps its locks and promises it can commit. If everyone votes yes, the coordinator logs the decision and tells them all
  to commit, otherwise to abort. It gives real atomicity, but it is a blocking protocol. Participants hold row locks for
  the whole round trip, so throughput drops, and if the coordinator crashes after prepare, participants are stuck in
  doubt, still holding locks, until it comes back. On top of that, much of what we use in microservices, like Kafka, most
  NoSQL stores and every third-party HTTP API, does not speak XA at all, and 2PC couples the availability of all services
  together. So in microservices I use sagas, a sequence of local transactions where each step has a compensating action,
  combined with the transactional outbox so events are never lost and idempotent consumers so retries are safe. When I
  need reservations I use try-confirm-cancel, where the try step holds a resource with an expiry. And the first thing I
  check is the boundary itself: if two pieces of data must always change atomically, they probably belong in the same
  service and database, and then a plain local transaction does the job.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

2PC buys you **atomicity across resources** at the price of **blocking, lock holding and coupled availability**. That trade is acceptable inside one application talking to two XA-capable resources on a reliable network, and almost never acceptable between independently deployed microservices. Between services you replace atomicity with **eventual consistency you can reason about**: local transactions + transactional outbox + idempotent consumers + sagas (or TCC when you need reservations). The best distributed transaction is the one you design away by putting the invariant inside one service.

## How 2PC actually works

There is a **coordinator** (transaction manager such as Narayana, Atomikos, or an app server's JTA TM) and several **participants** (resource managers: a PostgreSQL database, an IBM MQ queue, and so on).

```mermaid
sequenceDiagram
    participant TM as Coordinator
    participant A as DB A
    participant B as DB B
    TM->>A: PREPARE
    TM->>B: PREPARE
    A-->>TM: vote YES, changes durable, locks held
    B-->>TM: vote YES, changes durable, locks held
    Note over TM: force-write COMMIT decision to its log
    TM->>A: COMMIT
    TM->>B: COMMIT
    A-->>TM: ack, locks released
    B-->>TM: ack, locks released
```

Key mechanics:

1. **Phase 1 (prepare / vote).** Each participant writes its redo information durably and keeps its locks. Voting YES is a *promise*: "whatever happens, I can commit if you tell me to." After voting YES it may no longer abort on its own.
2. **Decision.** The coordinator force-writes COMMIT or ABORT to its own log. That write is the real commit point of the global transaction.
3. **Phase 2 (commit / abort).** Participants apply the decision and release locks.

In PostgreSQL this is `PREPARE TRANSACTION 'gid'` followed by `COMMIT PREPARED 'gid'`. It is disabled by default (`max_prepared_transactions = 0`), which tells you how often the PostgreSQL community expects it to be used. Prepared transactions survive a restart and keep their locks until someone resolves them; you can see them in `pg_prepared_xacts`.

### The failure that makes 2PC "blocking"

If the coordinator dies **after** participants voted YES but **before** they heard the decision, they are *in doubt*. They cannot commit (maybe someone else voted NO) and cannot abort (maybe the coordinator already logged COMMIT). So they wait, holding row locks, until the coordinator recovers. Every other transaction touching those rows queues behind them. In production this shows up as "a few rows are locked forever after a deploy" and someone manually running `ROLLBACK PREPARED` at 3 a.m., risking a heuristic outcome where A committed and B rolled back.

Three-phase commit and consensus-based commit (Paxos Commit, or what Spanner does with Paxos groups as participants) remove the single-coordinator blocking, but they are not something you bolt onto a set of Spring Boot services with different databases.

## Why it does not fit microservices

| Problem | Why it hurts |
|---|---|
| Lock duration | Locks span network round trips to every participant; the slowest participant's p99 becomes your lock hold time |
| Coupled availability | Availability is roughly the product of all participants' availability; one sick service blocks commits everywhere |
| Protocol support | Kafka transactions are not XA; MongoDB, DynamoDB, Redis, S3, Stripe and any REST API have no XA |
| Encapsulation | The coordinator needs direct access to every service's database, which breaks "each service owns its data" |
| Operations | Heuristic outcomes, in-doubt transactions, TM recovery logs to back up and monitor |
| Scale | Throughput limited by the most contended row across all participants |

## What to use instead

### 1. Local transaction + transactional outbox

Make each service's state change atomic with the *intent to notify others*. The business row and outbox row go into the same local transaction; a relay (Debezium CDC or a poller) publishes to Kafka. You get "if it committed, the event will eventually be published" without any distributed protocol.

### 2. Saga

A business process expressed as a sequence of local transactions `T1..Tn`, each with a compensating transaction `C1..Cn-1`. If `Tk` fails, run `Ck-1..C1`. Sagas give you **ACD without I**: intermediate states are visible, so you add countermeasures such as a `PENDING` status (a semantic lock).

```java
// Orchestrated saga step, Spring Boot 3 style. State is persisted per saga instance.
@Service
@RequiredArgsConstructor
class CheckoutSaga {
    private final SagaRepository sagas;

    @Transactional
    public void onInventoryReserved(UUID sagaId) {
        Saga saga = sagas.findByIdForUpdate(sagaId).orElseThrow();
        if (saga.step() != Step.RESERVING) return;        // duplicate or late event: ignore
        saga.moveTo(Step.CHARGING);
        // the command goes to the outbox in the same tx, never sent directly to the broker
        saga.enqueue(new ChargePayment(saga.orderId(), saga.amount(), saga.idempotencyKey()));
    }

    @Transactional
    public void onPaymentFailed(UUID sagaId, String reason) {
        Saga saga = sagas.findByIdForUpdate(sagaId).orElseThrow();
        if (saga.step() != Step.CHARGING) return;
        saga.moveTo(Step.COMPENSATING);
        saga.enqueue(new ReleaseInventory(saga.orderId()));  // compensation C1
    }
}
```

### 3. TCC (Try-Confirm-Cancel)

A business-level 2PC with **timeouts instead of locks**. `Try` reserves a resource (hold seats, authorize a card, move stock into a `reserved` bucket) with an expiry. `Confirm` turns the reservation into the real thing; `Cancel` or expiry releases it. Card authorization and capture is TCC in the wild: an authorization that is never captured simply expires after some days.

```sql
-- Try: reserve stock without overselling; holds no DB lock after commit
UPDATE stock
   SET available = available - :qty,
       reserved  = reserved  + :qty
 WHERE sku = :sku AND available >= :qty;     -- 0 rows updated = cannot reserve

INSERT INTO reservation(id, sku, qty, expires_at, status)
VALUES (:rid, :sku, :qty, now() + interval '15 minutes', 'HELD');
```

A sweeper job cancels `HELD` reservations past `expires_at`. Confirm and Cancel must be idempotent, and Cancel must tolerate arriving *before* Try (the "empty rollback" case) because messages can reorder.

### 4. Redesign the boundary

If stock allocation must always be atomic with the order, maybe allocation belongs in the Order service, or the invariant can be relaxed ("we may oversell by a few units and backorder"). Ask the business what a temporary inconsistency really costs; it is often lower than the cost of distributed locking.

## Comparison

| | 2PC / XA | Saga | TCC |
|---|---|---|---|
| Atomicity | Yes, all or nothing | Eventual, via compensations | Business-level, via reservations |
| Isolation | Locks held during protocol | None, intermediate states visible | Reserved state is visible but explicit |
| Availability | Blocked if coordinator fails | High | High, timeouts release |
| Latency | High, extra round trips and fsyncs | Low per step | Medium, two calls per participant |
| Works with Kafka / HTTP APIs | No | Yes | Yes, if participants expose the three operations |
| Complexity lives in | Infrastructure (TM, recovery) | Application (compensations, state) | Application (reservation model, sweepers) |
| Typical use | Legacy app server: DB + JMS | Checkout, onboarding, booking | Seats, inventory, payment auth/capture |

## When 2PC is still reasonable

- One service, two XA resources (database + IBM MQ / ActiveMQ) in a legacy Jakarta EE stack, modest throughput, reliable LAN.
- Inside a distributed SQL database that implements it internally (Spanner, CockroachDB, YugabyteDB). You get distributed atomicity, but the database runs the protocol on top of consensus replication, not you.
- Back-office batch jobs where throughput does not matter and "all or nothing" simplicity wins.

Even then, consider "best-effort 1PC": commit the database last, make the message consumer idempotent, and skip the TM entirely.

## Production story

A travel platform booked flight + hotel through an XA transaction spanning two databases owned by two teams. During a database failover the TM lost its connection after prepare. Around 40 hotel inventory rows stayed locked in `pg_prepared_xacts` for 25 minutes; every booking for those hotels timed out, and the on-call engineer could not tell whether to commit or roll back. The replacement: a Booking service orchestrates a saga, hotel and flight services expose `hold / confirm / release` with a 15-minute hold, every command carries an idempotency key, and events flow via outbox + Debezium. Lock time dropped from "duration of the slowest network call" to "one local transaction", and a failure now produces a visible `COMPENSATING` saga instance instead of invisible locks.

## Common follow-ups

- **"Is Kafka exactly-once a distributed transaction?"** Only within Kafka: consume-transform-produce across topics with a `transactional.id`. It does not include your database, so it does not replace the outbox.
- **"What if a compensation fails?"** Retry it with backoff; compensations must be idempotent and designed to eventually succeed. If they truly cannot, park the saga in a `NEEDS_ATTENTION` state and alert a human. Never silently drop it.
- **"What is a pivot transaction?"** The step after which the saga can no longer be rolled back (the shipment left the warehouse). Steps after it are retry-only; put risky, compensatable steps before it.
- **"How do you keep step order if messages reorder?"** The orchestrator persists state and checks the expected step before acting; duplicates and stale messages are ignored.
- **"Does Spring's `ChainedTransactionManager` solve this?"** No. It is best-effort 1PC (commit in sequence) and is deprecated. A crash between commits still leaves partial state.

## Pitfalls

- Calling another service over HTTP inside `@Transactional` and assuming it is part of the transaction. The remote side commits independently.
- Compensations designed as "delete the row" instead of a semantic undo (refund, cancel, release), losing the audit trail.
- No idempotency keys, so a retried `ChargePayment` charges twice.
- Ignoring the isolation gap: another saga reads stock that is reserved but not yet confirmed.
- Enabling `max_prepared_transactions` with no monitoring of `pg_prepared_xacts`.
- Over-splitting services so that a simple invariant now needs a saga.
