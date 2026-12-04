---
title: "Backend Engineering Essentials (Part 1): API Design, Cursor Pagination & Versioning"
excerpt: "Applying the Google Cloud API Design Guide: resource modeling, opaque cursor pagination, RFC 9457 ProblemDetail errors, and safe API versioning."
category: "backend"
tags:
  - api-design
  - rest
  - pagination
  - google-api-guide
status: "published"
series: "Backend Engineering Essentials"
part: 1
createdAt: "2026-12-03T10:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Follow **Google's API Design Guide**: model nouns as resource hierarchies (`/v1/customers/{id}/orders`), paginate large feeds with opaque `pageToken` cursors instead of `OFFSET`, and return structured RFC 9457 error objects.

## Resource-Oriented Design & Standard Methods

- **Resources over RPC Verbs**: Prefer `POST /v1/orders` and `POST /v1/orders/{id}:cancel` (custom method only when standard CRUD doesn't fit cleanly) over `/createOrder` or `/doCancelOrder`.
- **Consistent Envelopes & RFC 9457 Errors**: Never return inconsistent string errors—use Spring Boot `ProblemDetail` (`type`, `title`, `status`, `detail`, `instance`, plus field errors).

```mermaid
flowchart LR
    Req["GET /v1/orders?pageSize=20&pageToken=eyJ..."] --> Decode["Decode Base64 Keyset Cursor"]
    Decode --> SQL["Keyset SQL: WHERE (created_at, id) < (?, ?) LIMIT 21"]
    SQL --> Page["Return 20 items + nextPageToken"]
```

## Cursor (`pageToken`) vs Offset Pagination

| Aspect | Offset (`?page=500&size=20`) | Cursor (`?pageToken=...&pageSize=20`) |
| :--- | :--- | :--- |
| **Deep page latency** | Degrades linearly ($O(N)$ rows scanned & skipped) | Constant index seek ($O(\log N)$) |
| **Live inserts/deletes** | Causes duplicate or skipped rows across pages | Stable keyset position |
| **Random page jump** | Easy (`Jump to Page 42`) | Next/Prev traversal only |

```json
{
  "items": [{ "orderId": "ord_91", "totalCents": 4900 }],
  "nextPageToken": "MjAyNi0xMi0wNFQxMDowMDowMFp8b3JkXzkx"
}
```

## Safe API Versioning & Evolution

- **Additive changes are backward-compatible**: Adding optional response fields or optional request fields never needs a `/v2/` bump.
- **Breaking changes** (renaming/removing fields, tightening validation) require a major version prefix (`/v2/orders`) with clear deprecation headers (`Sunset`, `Deprecation`).

## Recommended Sources

- [Google Cloud API Design Guide](https://cloud.google.com/apis/design)
- [RFC 9457 — Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457)
