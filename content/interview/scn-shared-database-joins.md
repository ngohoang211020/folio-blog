---
title: "Shared Database vs Joins: after splitting the monolith, developers can't JOIN across domains for reports and complex API responses. How do you aggregate cross-service data?"
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, cqrs, api-composition, shared-database]
order: 100
spokenAnswer: >-
  Going back to a shared database would recouple the services, because any schema change breaks someone else, so I'd
  avoid it. There are two main patterns. For lightweight lookups, API composition: a BFF, gateway or aggregator calls the
  owning services in parallel and joins in memory, which is simple but adds latency and partial-failure handling. For
  complex queries, reporting or anything that needs filtering and sorting across domains, CQRS with a read model: each
  service publishes domain events, or I use CDC, and a dedicated query service builds a denormalized materialized view, in
  Postgres, Elasticsearch or a warehouse, optimized for exactly those queries. It's eventually consistent, so I'd agree on
  acceptable staleness with the business. For analytics, a data platform fed by CDC into a warehouse is the cleanest
  separation from operational services.
createdAt: 2026-12-13T00:00:00.000Z
---

## Options

| Approach | How | Good for | Cost |
|---|---|---|---|
| ~~Shared DB~~ | services read others' tables | — | schema coupling, no autonomy |
| **API composition** | aggregator/BFF calls services in parallel, joins in memory | detail pages, small result sets | latency, partial failures, N+1 calls |
| **CQRS read model** | events/CDC → denormalized view | search, lists with filters, dashboards | eventual consistency, extra storage |
| Data warehouse / lake | CDC → BigQuery/Snowflake/ClickHouse | BI & reporting | not real-time |
| Data duplication (local copies) | service keeps a projection of what it needs | frequent lookups | sync logic |

```mermaid
flowchart LR
  O[Order svc] -- OrderPlaced --> K[[Kafka]]
  C[Customer svc] -- CustomerUpdated --> K
  P[Payment svc] -- PaymentCaptured --> K
  K --> Q[Order-view projector] --> V[(order_view: denormalized)]
  API[Reporting API] --> V
```

**Talking point:** make staleness explicit ("dashboard is up to 5 s behind") and expose projection lag as a metric.
