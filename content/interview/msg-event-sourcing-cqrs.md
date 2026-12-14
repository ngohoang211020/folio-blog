---
title: Event Sourcing and CQRS — what are they, and when are they worth the complexity?
topic: messaging
kind: concept
difficulty: hard
tags: [event-sourcing, cqrs, read-models, projections, ddd, eventual-consistency]
order: 50
spokenAnswer: >-
  They are two separate ideas that people often use together. CQRS means command query responsibility segregation. It
  splits the write model, which enforces business rules, from one or more read models that are shaped for queries. A
  read model can be a denormalized table or a search index, kept up to date from events. Event sourcing is about
  storage. Instead of saving the current row, I append the facts that happened, like AccountOpened and MoneyDeposited.
  I rebuild an aggregate by replaying its events, and I add snapshots when streams get long. I handle concurrency with
  an expected version on append, so two writers cannot both extend the same stream. What I get is a perfect audit
  trail, time travel queries, and the option to build new read models later by replaying history. What I pay is
  eventual consistency between writes and reads. Events must stay readable forever, so I need versioning and upcasters.
  Ad hoc queries get harder, and the team faces a steep learning curve. So I use plain CQRS quite often, for example a
  reporting view fed by CDC. I keep full event sourcing for domains where the history is the business, like ledgers,
  payments, bookings or compliance heavy workflows. And I use it only inside that bounded context, not across the whole
  system.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **CQRS** (Command Query Responsibility Segregation) means the model you write through is not the model you read from. Commands go to a write model that guards the business rules (invariants). Queries hit read models built for each screen or API. CQRS does *not* need event sourcing, separate databases, or a message broker.
- **Event Sourcing (ES)** means the source of truth is an append-only log of domain events per aggregate. The current state is a fold (left reduce) over those events.
- The two fit together naturally. An event-sourced write model is terrible at queries like "find all accounts with balance > 1000". So you project events into read models, and that is CQRS.
- It is worth it when **history, auditability, or reasoning about time is a core requirement**. It is not worth it for CRUD.

## How event sourcing works

An aggregate (say `Account`) is stored as a stream called `account-42`:

| version | type | data |
|---|---|---|
| 1 | AccountOpened | owner=alice, currency=EUR |
| 2 | MoneyDeposited | amount=100 |
| 3 | MoneyWithdrawn | amount=30 |

To handle a command:

1. Load the stream and replay the events to rebuild the state (balance = 70, version = 3).
2. Run the decision logic. Is the withdrawal allowed?
3. Produce new events (not new state).
4. Append them with **expected version = 3**. If someone else appended version 4 in the meantime, the store rejects the write (optimistic concurrency). Then the command is retried, or it fails.

```mermaid
sequenceDiagram
    participant C as Client
    participant H as Command handler
    participant S as Event store
    participant P as Projector
    participant R as Read model
    C->>H: Withdraw(acc 42, 30)
    H->>S: read stream account-42
    S-->>H: events v1..v3
    H->>H: replay, check balance, decide
    H->>S: append MoneyWithdrawn expectedVersion=3
    S-->>H: ok v4
    H-->>C: 202 Accepted, version 4
    S-->>P: MoneyWithdrawn v4 (async)
    P->>R: update balance view
```

## A minimal Java 21 implementation

```java
// Events are immutable facts, named in the past tense.
sealed interface AccountEvent permits AccountOpened, MoneyDeposited, MoneyWithdrawn {}
record AccountOpened(String accountId, String owner) implements AccountEvent {}
record MoneyDeposited(String accountId, long cents) implements AccountEvent {}
record MoneyWithdrawn(String accountId, long cents) implements AccountEvent {}

// State is derived; it has no setters, only "apply".
record Account(String id, long balance, long version) {
    static Account empty() { return new Account(null, 0, 0); }

    Account apply(AccountEvent e) {
        return switch (e) {                       // exhaustive thanks to the sealed hierarchy
            case AccountOpened o  -> new Account(o.accountId(), 0, version + 1);
            case MoneyDeposited d -> new Account(id, balance + d.cents(), version + 1);
            case MoneyWithdrawn w -> new Account(id, balance - w.cents(), version + 1);
        };
    }

    // Decision function: command + current state -> new events (or an error)
    List<AccountEvent> withdraw(long cents) {
        if (cents <= 0) throw new IllegalArgumentException("amount must be positive");
        if (balance < cents) throw new InsufficientFunds(id, balance, cents);
        return List.of(new MoneyWithdrawn(id, cents));
    }
}

@Service
class WithdrawHandler {
    private final EventStore store;
    WithdrawHandler(EventStore store) { this.store = store; }

    long handle(String accountId, long cents) {
        List<AccountEvent> history = store.load("account-" + accountId);
        Account acc = Account.empty();
        for (AccountEvent e : history) acc = acc.apply(e);   // left fold over the stream
        List<AccountEvent> newEvents = acc.withdraw(cents);
        // throws ConcurrencyException if the stream moved past acc.version()
        return store.append("account-" + accountId, acc.version(), newEvents);
    }
}
```

A relational event store can be a single table. Its unique constraint gives you optimistic concurrency for free:

```sql
CREATE TABLE events (
  stream_id   text        NOT NULL,
  version     bigint      NOT NULL,
  type        text        NOT NULL,
  payload     jsonb       NOT NULL,
  global_pos  bigserial,               -- for projections that read "everything after X"
  occurred_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (stream_id, version)     -- a second writer at the same version fails
);
```

Dedicated options include EventStoreDB (now Kurrent), Axon Server, or Marten on Postgres. **Kafka is not a good primary event store** for aggregates. You cannot load "all events for aggregate 42" in an efficient way. And there is no optimistic concurrency per key on append. Kafka is great for *distributing* events after you store them.

## Projections and read models

A projector subscribes to the event log and keeps read models up to date. Examples: an `account_balance` table, an Elasticsearch index, a monthly statements table. The key properties:

- **Idempotent and position-tracked.** Store the last processed `global_pos` in the same transaction as the read-model update. Then a restart picks up cleanly.
- **Rebuildable.** Need a new report? Write a new projector and replay from position 0. Found a bug in a projection? Fix it, drop the data, and replay. This is the superpower of ES.
- **Eventually consistent.** The read model lags behind the write by milliseconds to seconds.

### Read-your-own-writes

The common UX complaint goes like this: "I deposited money and the balance didn't change." Your options:

| Technique | How |
|---|---|
| Return the result from the command | The command handler already knows the new state, so return it |
| Wait for version | The command returns version 4. The query waits (with a timeout) until the projection has processed v4 |
| Optimistic UI | The client updates locally and reconciles later |
| Synchronous projection | Update the critical read model in the same transaction as the append (you give up some decoupling) |

## Snapshots

Replaying 50,000 events per command is slow. So store a snapshot (state + version) every N events. Load the latest snapshot, then replay only the newer events. Snapshots are a cache. You can throw them away and rebuild them, so their schema can change freely. If aggregates need many snapshots, the aggregate boundary is often too big. A common fix is a "closing the books" event that starts a new stream for each period.

## Event versioning

Events are immutable and stored forever. So schema evolution is the long-term cost:

- **Additive changes** with defaults are cheap.
- **Upcasters** turn old event versions into the current shape when you read them (`MoneyDeposited_v1` without a currency becomes v2 with `currency = EUR`).
- **Never edit history.** To correct a mistake, append a compensating event (`DepositCorrected`). For GDPR erasure, use **crypto-shredding**. You encrypt personal data with a key per person, and then you delete the key.
- Keep **domain events** (internal, fine-grained) separate from **integration events** that you publish to other services. Then internal refactoring does not break consumers.

## CQRS only vs CQRS + ES

| | CQRS only | CQRS + Event Sourcing |
|---|---|---|
| Source of truth | current-state tables | the event log |
| Audit/history | extra work (audit tables, CDC) | built in |
| Rebuild read models | from the DB or CDC | replay events |
| Temporal queries ("balance on 1 March") | hard | natural |
| Complexity | moderate | high (versioning, snapshots, upcasters, tooling) |
| Good fit | reporting, cross-service views, read-heavy screens | ledgers, payments, bookings, compliance, collaborative domains |

```mermaid
flowchart LR
  CMD["Command: Withdraw"] --> AGG["Account aggregate"]
  AGG -->|"append"| ES[("Event store")]
  ES -->|"MoneyWithdrawn"| PROJ["Projectors"]
  PROJ --> RM1[("Balance view")]
  PROJ --> RM2[("Statement search index")]
  ES -->|"integration events via outbox"| K[["Kafka"]]
  Q["Queries"] --> RM1
  Q --> RM2
```

## Production story

A payments team built a wallet service with event sourcing. Two benefits paid off fast. First, they could explain a disputed transaction by replaying the exact sequence of events. Second, when finance asked for a new "daily settlement" report, the team wrote one projector and backfilled two years of data in an afternoon. The pain came from two places. At first, they published their internal events straight to Kafka. So a field rename broke three consumer teams, and they added an explicit integration-event contract. Also, one merchant account piled up millions of events. They added snapshots every 500 events and split streams per settlement period.

## Common follow-ups

- **How do you enforce uniqueness across aggregates, like a unique email?** ES does not help here. Use a separate reservation table with a unique constraint, or a dedicated "registry" aggregate. Check it before or inside the command.
- **Is CQRS the same as two databases?** No. Two models can live in the same database. Separate stores are an optimization.
- **How do projections handle out-of-order events?** Inside one stream, the version guarantees order. Across streams, process by global position, or make projections commutative.
- **Can you delete data?** Not by changing it. Use crypto-shredding, or archive the stream with a legal process.
- **How does this relate to sagas?** Sagas react to events and send commands across aggregates. They work with or without ES.

## Pitfalls

- Applying ES to the whole system instead of the one bounded context that needs it.
- Using Kafka as the aggregate event store.
- Events that are really CRUD in disguise (`AccountUpdated` with all fields). They lose the business intent that makes ES valuable.
- Side effects (emails, payments) inside `apply()`. A replay would send them again. Side effects belong in reactors, not in state rebuilding.
- Ignoring read-your-own-writes and confusing users.
- No plan for versioning on day one.
