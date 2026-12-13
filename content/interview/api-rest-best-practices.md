---
title: What makes a good REST API? Walk through your design guidelines.
topic: api
kind: concept
difficulty: medium
tags: [rest, http, api-design]
order: 10
spokenAnswer: >-
  I model resources as nouns with plural paths, like slash orders slash id, and use HTTP methods with their real
  semantics: GET is safe, PUT and DELETE are idempotent, POST creates, PATCH partially updates. Status codes should be
  precise: 201 with a Location header on create, 400 for validation, 401 versus 403, 404, 409 for conflicts, 422 for
  business rule violations, and 429 for rate limits, with a consistent error body like RFC 9457 Problem Details. Lists are
  always paginated, preferably cursor-based, with filtering and sorting through query params. I version from day one, keep
  changes backward compatible, support idempotency keys on POST for payments, and document with OpenAPI, ideally
  contract-first. Security basics: authentication on everything, authorization per resource to avoid IDOR, and rate limits.
createdAt: 2026-12-13T00:00:00.000Z
---

## Checklist

| Area | Guideline |
|---|---|
| Resources | `/customers/{id}/orders`, nouns, plural, max 2 levels of nesting |
| Methods | GET safe · PUT/DELETE idempotent · POST create/actions · PATCH partial (JSON Merge Patch) |
| Status codes | 200/201(+`Location`)/204 · 400/401/403/404/409/422/429 · 500/503 |
| Errors | `application/problem+json` (RFC 9457) with `type`, `title`, `detail`, `traceId` |
| Pagination | cursor (`?after=…&limit=50`) for large/real-time data; return `next` link |
| Filtering/sort | `?status=PAID&sort=-createdAt` |
| Versioning | URI `/v1` or header; additive changes don't need a new version |
| Idempotency | `Idempotency-Key` header for non-idempotent POSTs |
| Caching | `ETag` + `If-None-Match`, `Cache-Control` |
| Concurrency | `If-Match` with ETag → 412 on conflict (optimistic locking over HTTP) |
| Docs | OpenAPI 3, examples, generated clients |

```http
POST /v1/orders
Idempotency-Key: 6f1c…
→ 201 Created
Location: /v1/orders/ord_123
```
