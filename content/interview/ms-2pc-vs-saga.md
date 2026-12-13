---
title: Distributed transactions — why not two-phase commit (2PC), and what do you use instead?
topic: microservices
kind: concept
difficulty: medium
tags: [2pc, xa, saga, distributed-transactions]
order: 130
spokenAnswer: >-
  Two-phase commit has a coordinator ask every participant to prepare, which means locking resources and promising to
  commit, and then tells them all to commit or abort. It gives atomicity, but it's a blocking protocol: participants hold
  locks for the whole round trip, throughput drops, and if the coordinator dies after prepare, participants stay blocked
  until it recovers. Many modern components, like Kafka, most NoSQL stores and third-party APIs, don't support XA at all,
  and it couples services' availability together. So in microservices I use sagas: a sequence of local transactions with
  compensating actions, plus the outbox for reliable messaging and idempotent steps. Other tools are reservations with
  try-confirm-cancel, which looks like 2PC at the business level with timeouts, and simply redesigning boundaries so the
  data that must change atomically lives in one service.
createdAt: 2026-12-13T00:00:00.000Z
---

| | 2PC / XA | Saga | TCC (Try-Confirm-Cancel) |
|---|---|---|---|
| Atomicity | yes (all or nothing) | eventual, via compensations | business-level reservation |
| Isolation | locks held during protocol | none (intermediate states visible) | reserved state |
| Availability | blocked if coordinator fails | high | high (timeouts release) |
| Latency | high | low per step | medium |
| Support | RDBMS, JMS; not Kafka/HTTP APIs | any | needs Try/Confirm/Cancel APIs |

## When 2PC is still OK
Two XA resources in one service on a reliable network (e.g. DB + JMS in a legacy app server), low throughput.

## Better first move
Redesign so the atomic unit lives in **one** service — the cheapest distributed transaction is the one you don't need.
