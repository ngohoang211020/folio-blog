---
title: Event Sourcing and CQRS — what are they, and when are they worth the complexity?
topic: messaging
kind: concept
difficulty: hard
tags: [event-sourcing, cqrs, read-models]
order: 50
spokenAnswer: >-
  CQRS separates the write model, which enforces business rules, from one or more read models optimized for queries, like a
  denormalized table or a search index updated from events. Event sourcing goes further: instead of storing current state,
  you store the sequence of events, like AccountOpened, MoneyDeposited, and rebuild state by replaying them, often with
  snapshots for speed. You get a full audit log, temporal queries, and the ability to build new read models from history.
  The costs are real: eventual consistency between write and read sides, event schema versioning forever, harder queries,
  and a learning curve. I'd use CQRS alone quite often, for example for reporting across services. Full event sourcing I'd
  reserve for domains where history is the business, like ledgers, payments or compliance-heavy workflows.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
flowchart LR
  CMD[Command: Withdraw] --> AGG[Account aggregate]
  AGG -->|append| ES[(Event store)]
  ES -->|MoneyWithdrawn| PROJ[Projections]
  PROJ --> RM1[(Balance view)]
  PROJ --> RM2[(Statement / search index)]
  Q[Queries] --> RM1 & RM2
```

| | CQRS only | CQRS + Event Sourcing |
|---|---|---|
| Source of truth | current-state tables | event log |
| Audit/history | extra work | built in |
| Rebuild read models | from DB/CDC | replay events |
| Complexity | moderate | high (versioning, snapshots, upcasters) |
| Good fit | reporting, cross-service views, heavy reads | ledgers, payments, compliance, collaborative domains |

## Pitfalls
- Read-your-own-writes: return the new state from the command or wait for projection version.
- Event versioning: never edit past events; upcast old versions.
- Don't use the event store as a message bus for other services; publish integration events separately.
