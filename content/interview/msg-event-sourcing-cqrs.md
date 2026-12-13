---
title: Event Sourcing and CQRS — what are they, and when are they worth the complexity?
topic: messaging
kind: concept
difficulty: hard
tags: [event-sourcing, cqrs, read-models, projections, ddd, eventual-consistency]
order: 50
spokenAnswer: >-
  They are two separate ideas that are often used together. CQRS, command query responsibility segregation, splits the
  write model that enforces business rules from one or more read models that are shaped for queries, like a denormalized
  table or a search index kept up to date from events. Event sourcing is about storage. Instead of saving the current row,
  I append the facts that happened, like AccountOpened and MoneyDeposited, and rebuild an aggregate by replaying its events,
  with snapshots when streams get long. Concurrency is handled with an expected version on append, so two writers cannot
  both extend the same stream. What I get is a perfect audit trail, time travel queries, and the ability to build new read
  models later by replaying history. What I pay is eventual consistency between writes and reads, events that must stay
  readable forever so I need versioning and upcasters, harder ad hoc queries, and a steep learning curve for the team. So
  I use plain CQRS quite often, for example a reporting view fed by CDC. Full event sourcing I keep for domains where the
  history is the business, like ledgers, payments, bookings or compliance heavy workflows, and only inside that bounded
  context, not across the whole system.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **CQRS** (Command Query Responsibility Segregation) means the model you write through is not the model you read from. Commands go to a write model that guards invariants; queries hit read models optimized for each screen or API. It does *not* require event sourcing, separate databases or a message broker.
- **Event Sourcing (ES)** means the source of truth is an append-only log of domain events per aggregate. Current state is a fold (left reduce) over those events.
- They pair naturally: an event-sourced write model is terrible at queries ("find all accounts with balance > 1000"), so you project events into read models, which is CQRS.
- Worth it when **history, auditability or temporal reasoning is a core requirement**. Not worth it for CRUD.

## How event sourcing works

An aggregate (say `Account`) is stored as a stream `account-42`:

| version | type | data |
|---|---|---|
| 1 | AccountOpened | owner=alice, currency=EUR |
| 2 | MoneyDeposited | amount=100 |
| 3 | MoneyWithdrawn | amount=30 |

To handle a command:

1. Load the stream and replay events to rebuild state (balance = 70, version = 3).
2. Run the decision logic: is the withdrawal allowed?
3. Produce new events (not state).
4. Append them with **expected version = 3**. If someone else appended version 4 meanwhile, the store rejects the write (optimistic concurrency) and the command is retried or fails.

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

A relational event store can be a single table with a unique constraint that implements optimistic concurrency for free:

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

Dedicated options include EventStoreDB (now Kurrent), Axon Server, or Marten on Postgres. **Kafka is not a good primary event store** for aggregates: you cannot efficiently load "all events for aggregate 42", and there is no per-key optimistic concurrency on append. Kafka is great for *distributing* events after they are stored.

## Projections and read models

A projector subscribes to the event log and maintains read models: a `account_balance` table, an Elasticsearch index, a monthly statements table. Key properties:

- **Idempotent and position-tracked.** Store the last processed `global_pos` in the same transaction as the read-model update, so a restart resumes cleanly.
- **Rebuildable.** Need a new report? Write a new projector and replay from position 0. Bug in a projection? Fix, drop, replay. This is the superpower of ES.
- **Eventually consistent.** The read model lags the write by milliseconds to seconds.

### Read-your-own-writes

The common UX complaint: "I deposited money and the balance didn't change." Options:

| Technique | How |
|---|---|
| Return the result from the command | The command handler already knows the new state; return it |
| Wait for version | Command returns version 4; the query waits (with timeout) until the projection has processed v4 |
| Optimistic UI | Client updates locally and reconciles later |
| Synchronous projection | Update the critical read model in the same transaction as the append (gives up some decoupling) |

## Snapshots

Replaying 50,000 events per command is slow. Store a snapshot (state + version) every N events, load the latest snapshot, then replay only newer events. Snapshots are a cache: they can be thrown away and rebuilt, so their schema can change freely. If aggregates need many snapshots, it is often a sign that the aggregate boundary is too big (a "closing the books" event that starts a new stream per period is a common fix).

## Event versioning

Events are immutable and stored forever, so schema evolution is the long-term cost:

- **Additive changes** with defaults are cheap.
- **Upcasters** transform old event versions into the current shape when reading (`MoneyDeposited_v1` without currency becomes v2 with `currency = EUR`).
- **Never edit history.** To correct a mistake, append a compensating event (`DepositCorrected`). For GDPR erasure, use **crypto-shredding**: encrypt personal data with a per-subject key and delete the key.
- Separate **domain events** (internal, fine-grained) from **integration events** published to other services, so internal refactoring does not break consumers.

## CQRS only vs CQRS + ES

| | CQRS only | CQRS + Event Sourcing |
|---|---|---|
| Source of truth | current-state tables | event log |
| Audit/history | extra work (audit tables, CDC) | built in |
| Rebuild read models | from DB or CDC | replay events |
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

A payments team built a wallet service with event sourcing. Two benefits paid off quickly: a disputed transaction could be explained by replaying the exact sequence of events, and when finance asked for a new "daily settlement" report, the team wrote one projector and backfilled two years of data in an afternoon. The pain came from two places. First, they initially published their internal events straight to Kafka, so a field rename broke three consumer teams; they introduced an explicit integration-event contract. Second, one merchant account accumulated millions of events; they added snapshots every 500 events and split streams per settlement period.

## Common follow-ups

- **How do you enforce uniqueness, like unique email, across aggregates?** ES does not help here. Use a separate reservation table with a unique constraint, or a dedicated "registry" aggregate, checked before or within the command.
- **Is CQRS the same as two databases?** No. Two models can live in the same database; separate stores are an optimization.
- **How do projections handle out-of-order events?** Within one stream, order is guaranteed by version. Across streams, process by global position or make projections commutative.
- **Can you delete data?** Not by mutation. Use crypto-shredding or stream archival with a legal process.
- **Relationship to sagas?** Sagas react to events and issue commands across aggregates; they work with or without ES.

## Pitfalls

- Applying ES to the whole system instead of the one bounded context that needs it.
- Using Kafka as the aggregate event store.
- Events that are really CRUD in disguise (`AccountUpdated` with all fields) lose the business intent that makes ES valuable.
- Side effects (emails, payments) inside `apply()`; replay would send them again. Side effects belong in reactors, not state rebuilding.
- Ignoring read-your-own-writes and confusing users.
- No plan for versioning on day one.
