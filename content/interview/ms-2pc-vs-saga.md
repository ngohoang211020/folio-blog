---
title: Distributed transactions — why not two-phase commit (2PC), and what do you use instead?
topic: microservices
kind: concept
difficulty: medium
tags: [2pc, xa, saga, distributed-transactions, tcc, outbox, consistency]
order: 130
spokenAnswer: >-
  In two phase commit, a coordinator asks every participant to prepare. That means each one writes its changes
  durably, keeps its locks, and promises it can commit. If everyone votes yes, the coordinator logs the decision and
  tells them all to commit. Otherwise it tells them to abort. This gives real atomicity, but it is a blocking protocol.
  Participants hold row locks for the whole round trip, so throughput drops. And if the coordinator crashes after
  prepare, participants are stuck in doubt, still holding locks, until it comes back. On top of that, much of what we
  use in microservices does not speak XA at all. Think of Kafka, most NoSQL stores, and every third party HTTP API. 2PC
  also ties the availability of all services together. So in microservices I use sagas. A saga is a sequence of local
  transactions, where each step has a compensating action. I combine it with the transactional outbox, so events are
  never lost, and with idempotent consumers, so retries are safe. When I need reservations, I use try confirm cancel.
  There, the try step holds a resource with an expiry. And the first thing I check is the boundary itself. If two pieces
  of data must always change together, they probably belong in the same service and database. Then a plain local
  transaction does the job.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

2PC gives you **atomicity across resources**. The price is **blocking, held locks, and tied-together availability**. That trade is OK inside one application that talks to two XA-capable resources on a reliable network. It is almost never OK between microservices that deploy on their own. Between services, you replace atomicity with **eventual consistency you can reason about**. That means local transactions + transactional outbox + idempotent consumers + sagas (or TCC when you need reservations). The best distributed transaction is the one you design away, by putting the invariant inside one service.

## How 2PC actually works

There is one **coordinator**. This is a transaction manager such as Narayana, Atomikos, or an app server's JTA TM. There are also several **participants**. These are resource managers, like a PostgreSQL database or an IBM MQ queue.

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

Here is how it works:

1. **Phase 1 (prepare / vote).** Each participant writes its redo information durably and keeps its locks. Voting YES is a *promise*: "whatever happens, I can commit if you tell me to." After it votes YES, it may no longer abort on its own.
2. **Decision.** The coordinator force-writes COMMIT or ABORT to its own log. That write is the real commit point of the global transaction.
3. **Phase 2 (commit / abort).** Participants apply the decision and release their locks.

In PostgreSQL, this is `PREPARE TRANSACTION 'gid'` followed by `COMMIT PREPARED 'gid'`. It is off by default (`max_prepared_transactions = 0`). That tells you how often the PostgreSQL community expects people to use it. Prepared transactions survive a restart. They keep their locks until someone resolves them. You can see them in `pg_prepared_xacts`.

### The failure that makes 2PC "blocking"

Say the coordinator dies **after** participants voted YES, but **before** they heard the decision. Now they are *in doubt*. They can't commit, because maybe someone else voted NO. They can't abort, because maybe the coordinator already logged COMMIT. So they wait, holding row locks, until the coordinator recovers. Every other transaction that touches those rows queues up behind them. In production, this looks like "a few rows are locked forever after a deploy". Then someone has to run `ROLLBACK PREPARED` by hand at 3 a.m. That risks a heuristic outcome, where A committed and B rolled back.

Three-phase commit and consensus-based commit remove the single-coordinator blocking. Examples are Paxos Commit, or what Spanner does with Paxos groups as participants. But you can't just bolt these onto a set of Spring Boot services with different databases.

## Why it does not fit microservices

| Problem | Why it hurts |
|---|---|
| Lock duration | Locks span network round trips to every participant; the slowest participant's p99 becomes your lock hold time |
| Coupled availability | Availability is about the product of all participants' availability; one sick service blocks commits everywhere |
| Protocol support | Kafka transactions are not XA; MongoDB, DynamoDB, Redis, S3, Stripe and any REST API have no XA |
| Encapsulation | The coordinator needs direct access to every service's database, which breaks "each service owns its data" |
| Operations | Heuristic outcomes, in-doubt transactions, TM recovery logs to back up and monitor |
| Scale | Throughput is limited by the most contended row across all participants |

## What to use instead

### 1. Local transaction + transactional outbox

Make each service's state change atomic with its *intent to notify others*. The business row and the outbox row go into the same local transaction. A relay (Debezium CDC or a poller) then publishes to Kafka. You get "if it committed, the event will be published sooner or later", with no distributed protocol at all.

### 2. Saga

A saga is a business process written as a sequence of local transactions `T1..Tn`. Each one has a compensating transaction `C1..Cn-1`. If `Tk` fails, you run `Ck-1..C1`. Sagas give you **ACD without the I**. Other parts of the system can see the in-between states. So you add countermeasures, such as a `PENDING` status (a semantic lock).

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

TCC is a business-level 2PC that uses **timeouts instead of locks**. `Try` reserves a resource with an expiry. For example, it holds seats, authorizes a card, or moves stock into a `reserved` bucket. `Confirm` turns the reservation into the real thing. `Cancel`, or the expiry, releases it. Card authorization and capture is TCC in the real world. An authorization that is never captured simply expires after some days.

```sql
-- Try: reserve stock without overselling; holds no DB lock after commit
UPDATE stock
   SET available = available - :qty,
       reserved  = reserved  + :qty
 WHERE sku = :sku AND available >= :qty;     -- 0 rows updated = cannot reserve

INSERT INTO reservation(id, sku, qty, expires_at, status)
VALUES (:rid, :sku, :qty, now() + interval '15 minutes', 'HELD');
```

A sweeper job cancels `HELD` reservations that are past `expires_at`. Confirm and Cancel must be idempotent. Cancel must also cope with arriving *before* Try (the "empty rollback" case), because messages can arrive out of order.

### 4. Redesign the boundary

Say stock allocation must always be atomic with the order. Then maybe allocation belongs in the Order service. Or maybe you can relax the invariant ("we may oversell by a few units and backorder"). Ask the business what a short-lived inconsistency really costs. It is often less than the cost of distributed locking.

## Comparison

| | 2PC / XA | Saga | TCC |
|---|---|---|---|
| Atomicity | Yes, all or nothing | Eventual, via compensations | Business-level, via reservations |
| Isolation | Locks held during the protocol | None, in-between states visible | Reserved state is visible but explicit |
| Availability | Blocked if the coordinator fails | High | High, timeouts release |
| Latency | High, extra round trips and fsyncs | Low per step | Medium, two calls per participant |
| Works with Kafka / HTTP APIs | No | Yes | Yes, if participants expose the three operations |
| Complexity lives in | Infrastructure (TM, recovery) | Application (compensations, state) | Application (reservation model, sweepers) |
| Typical use | Legacy app server: DB + JMS | Checkout, onboarding, booking | Seats, inventory, payment auth/capture |

## When 2PC is still reasonable

- One service with two XA resources (a database + IBM MQ / ActiveMQ) in a legacy Jakarta EE stack, with modest throughput on a reliable LAN.
- Inside a distributed SQL database that runs 2PC internally (Spanner, CockroachDB, YugabyteDB). You get distributed atomicity. But the database runs the protocol on top of consensus replication, not you.
- Back-office batch jobs, where throughput does not matter and the simplicity of "all or nothing" wins.

Even then, think about "best-effort 1PC". Commit the database last, make the message consumer idempotent, and skip the TM completely.

## Production story

A travel platform booked flight + hotel through an XA transaction. It spanned two databases owned by two teams. During a database failover, the TM lost its connection after prepare. About 40 hotel inventory rows stayed locked in `pg_prepared_xacts` for 25 minutes. Every booking for those hotels timed out. The on-call engineer could not tell whether to commit or roll back. Here is what replaced it. A Booking service now orchestrates a saga. The hotel and flight services expose `hold / confirm / release` with a 15-minute hold. Every command carries an idempotency key. Events flow through outbox + Debezium. Lock time dropped from "the length of the slowest network call" to "one local transaction". And a failure now shows up as a visible `COMPENSATING` saga instance, not as invisible locks.

## Common follow-ups

- **"Is Kafka exactly-once a distributed transaction?"** Only inside Kafka. It covers consume-transform-produce across topics with a `transactional.id`. It does not include your database, so it does not replace the outbox.
- **"What if a compensation fails?"** Retry it with backoff. Compensations must be idempotent and built so they succeed in the end. If one truly cannot succeed, park the saga in a `NEEDS_ATTENTION` state and alert a human. Never drop it silently.
- **"What is a pivot transaction?"** It is the step after which the saga can no longer roll back (for example, the shipment left the warehouse). Steps after it can only be retried. So put the risky, compensatable steps before it.
- **"How do you keep step order if messages arrive out of order?"** The orchestrator saves its state and checks the expected step before it acts. It ignores duplicates and stale messages.
- **"Does Spring's `ChainedTransactionManager` solve this?"** No. It is best-effort 1PC (it commits in sequence), and it is deprecated. A crash between commits still leaves partial state.

## Pitfalls

- Calling another service over HTTP inside `@Transactional` and assuming it is part of the transaction. The remote side commits on its own.
- Designing compensations as "delete the row" instead of a semantic undo (refund, cancel, release). You lose the audit trail.
- No idempotency keys, so a retried `ChargePayment` charges twice.
- Ignoring the isolation gap: another saga reads stock that is reserved but not yet confirmed.
- Turning on `max_prepared_transactions` with no monitoring of `pg_prepared_xacts`.
- Splitting services so finely that a simple invariant now needs a saga.
