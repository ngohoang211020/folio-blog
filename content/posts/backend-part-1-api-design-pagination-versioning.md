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
> **TL;DR:** Follow **Google's API Design Guide**. Model your nouns as a resource hierarchy (`/v1/customers/{id}/orders`). For large feeds, paginate with opaque `pageToken` cursors, not `OFFSET`. And return structured RFC 9457 error objects.

## Resource-Oriented Design & Standard Methods

- **Resources over RPC Verbs**: Use `POST /v1/orders` and `POST /v1/orders/{id}:cancel`, not `/createOrder` or `/doCancelOrder`. Only add a custom method like `:cancel` when standard CRUD doesn't fit well.
- **Consistent Envelopes & RFC 9457 Errors**: Never return random string errors that look different each time. Use Spring Boot `ProblemDetail` instead. It gives you `type`, `title`, `status`, `detail`, `instance`, plus field errors.

```mermaid
flowchart LR
    Req["GET /v1/orders?pageSize=20&pageToken=eyJ..."] --> Decode["Decode Base64 Keyset Cursor"]
    Decode --> SQL["Keyset SQL: WHERE (created_at, id) < (?, ?) LIMIT 21"]
    SQL --> Page["Return 20 items + nextPageToken"]
```

## Cursor (`pageToken`) vs Offset Pagination

Why do we prefer cursors? Here is the comparison.

| Aspect | Offset (`?page=500&size=20`) | Cursor (`?pageToken=...&pageSize=20`) |
| :--- | :--- | :--- |
| **Deep page latency** | Gets slower as you go deeper ($O(N)$ rows scanned and skipped) | Always one index seek ($O(\log N)$) |
| **Live inserts/deletes** | Rows get duplicated or skipped between pages | The keyset position stays stable |
| **Random page jump** | Easy (`Jump to Page 42`) | Only next/previous moves |

```json
{
  "items": [{ "orderId": "ord_91", "totalCents": 4900 }],
  "nextPageToken": "MjAyNi0xMi0wNFQxMDowMDowMFp8b3JkXzkx"
}
```

## Safe API Versioning & Evolution

- **Additive changes are backward-compatible**: You can add optional response fields or optional request fields. Old clients keep working, so you never need a `/v2/` bump for this.
- **Breaking changes** need a new major version prefix (`/v2/orders`). Renaming or removing fields counts as breaking. So does making validation stricter. Send clear deprecation headers (`Sunset`, `Deprecation`) so clients know what is coming.

## Recommended Sources

- [Google Cloud API Design Guide](https://cloud.google.com/apis/design)
- [RFC 9457 — Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457)
