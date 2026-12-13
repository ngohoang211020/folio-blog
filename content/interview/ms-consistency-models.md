---
title: Strong vs eventual consistency — how do you ensure data consistency across microservices?
topic: microservices
kind: concept
difficulty: hard
tags: [consistency, cap, eventual-consistency]
order: 120
spokenAnswer: >-
  Inside one service and one database I get strong consistency with ACID transactions, and I keep invariants that must
  never break inside one aggregate and one transaction. Across services there's no shared transaction, so I accept
  eventual consistency and make it safe: changes are published reliably with the outbox, consumers are idempotent and
  handle out-of-order events using versions or timestamps, and multi-step business processes use sagas with compensation.
  The user experience has to reflect it, for example showing an order as pending until payment confirms. Where the
  business truly needs strong guarantees, like not overselling the last item or double-spending, I keep that decision in a
  single owner service, use conditional updates or reservations, or route the check synchronously to the owner. And I run
  reconciliation jobs to detect and repair drift, because eventually consistent systems need a safety net.
createdAt: 2026-12-13T00:00:00.000Z
---

## Toolkit

| Need | Technique |
|---|---|
| Invariant must always hold | keep it in **one aggregate / one service / one tx** |
| Propagate changes reliably | transactional outbox + CDC |
| Duplicates & retries | idempotent consumers (event id, upserts) |
| Out-of-order events | version numbers, `updated_at` comparisons, per-key partitioning |
| Multi-service business process | saga (orchestration) + compensations |
| Concurrency on shared resource | reservations, conditional updates, optimistic locking |
| Drift detection | reconciliation jobs, audits, dashboards |
| UX | explicit states: `PENDING → CONFIRMED`, "processing" screens |

## Consistency spectrum
Linearizable → sequential → causal → read-your-writes → monotonic reads → eventual. Mention that many UIs only need **read-your-writes** (route the user's reads to the primary or wait for a projection version).

**CAP/PACELC in one line:** during a network partition choose availability or consistency; otherwise trade latency vs consistency.
