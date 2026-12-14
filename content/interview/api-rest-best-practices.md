---
title: What makes a good REST API? Walk through your design guidelines.
topic: api
kind: concept
difficulty: medium
tags: [rest, http, api-design, openapi, pagination, problem-details]
order: 10
spokenAnswer: >-
  For me, a good REST API is predictable. Once you have used one endpoint, you can guess the others. I model resources
  as plural nouns, like slash orders slash id, with at most one or two levels of nesting. I use HTTP methods with their
  real meaning. GET is safe and cacheable. PUT and DELETE are idempotent. PATCH is a partial update. POST creates things
  or triggers actions, and it takes an Idempotency-Key header when it moves money. Status codes are precise. I use 201
  with a Location header on create, and 204 for no content. I use 400 for malformed input, 401 versus 403, and 404. I
  use 409 for state conflicts, 422 for business rule failures, and 429 with Retry-After. Errors always have one shape,
  RFC 9457 Problem Details, with a trace ID. Every collection is paginated. I use cursors for large or changing data,
  with a hard max page size. Filtering and sorting go in query parameters. For concurrency, I return ETags and accept
  If-Match, so lost updates turn into 412s. I version from day one, but I evolve by adding things. I write the OpenAPI
  contract first, so clients, mocks, and tests come from it. And security is part of the design. That means
  authentication everywhere, ownership checks on every object to avoid IDOR, and rate limits.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A good REST API is **consistent, predictable, and hard to misuse**. Use **resources and HTTP semantics** properly. Give **precise status codes** and **one error format** (RFC 9457). **Paginate everything**. Support **conditional requests** (ETag) for caching and optimistic locking. Make unsafe operations **safe to retry** (Idempotency-Key). **Evolve by adding**, not by breaking. And ship an **OpenAPI contract** as the source of truth. Consistency across endpoints matters more than any single rule.

## 1. Resource modelling

| Do | Avoid |
|---|---|
| `GET /customers/{id}/orders` | `GET /getOrdersForCustomer?id=` |
| plural nouns: `/orders`, `/orders/{id}` | verbs in paths for CRUD |
| at most 2 levels: `/orders/{id}/items` | `/customers/{c}/orders/{o}/items/{i}/notes` |
| opaque, stable IDs: `ord_01J...` (UUIDv7, ULID) | sequential DB ids, which leak your volume and invite enumeration |
| actions as sub-resources: `POST /orders/{id}/cancellation` | `POST /cancelOrder` |

Some actions don't map to CRUD. For those, `POST /orders/{id}:cancel` (Google AIP style) or a sub-resource are both fine. Just pick one convention for the whole API.

## 2. HTTP methods and their guarantees

| Method | Safe | Idempotent | Typical response |
|---|---|---|---|
| GET | yes | yes | 200, 304 |
| HEAD | yes | yes | 200 without body |
| POST | no | **no** (a key makes it idempotent) | 201 + `Location`, 202 for async |
| PUT | no | yes | 200 / 204, 201 if it created |
| PATCH | no | not guaranteed | 200 / 204 |
| DELETE | no | yes | 204 (second call: 204 or 404, both are fine) |

There are two PATCH formats. `application/merge-patch+json` (RFC 7396) is simple, and `null` means delete. `application/json-patch+json` (RFC 6902) is a list of operations. Merge Patch covers 90% of needs.

## 3. Status codes that carry meaning

| Code | Use for |
|---|---|
| 200 / 201 / 202 / 204 | ok / created (+`Location`) / accepted for async work (+status URL) / no body |
| 304 | conditional GET, nothing changed |
| 400 | malformed syntax, invalid field format |
| 401 | not authenticated (missing or expired token) |
| 403 | authenticated but not allowed |
| 404 | not found, **or** it exists but the caller must not know that |
| 409 | conflict with the current state (duplicate, invalid transition) |
| 412 | `If-Match` precondition failed (stale ETag) |
| 415 / 406 | unsupported content type / cannot produce the requested type |
| 422 | well-formed, but breaks business rules |
| 429 | rate limited, with `Retry-After` |
| 500 / 502 / 503 / 504 | bug / bad upstream / overloaded or in maintenance (+`Retry-After`) / upstream timeout |

Never return 200 with `{"success": false}`. It breaks every retry, monitoring, and caching layer that relies on status codes.

## 4. Errors: RFC 9457 Problem Details

```http
HTTP/1.1 422 Unprocessable Content
Content-Type: application/problem+json

{
  "type": "https://api.example.com/problems/insufficient-funds",
  "title": "Insufficient funds",
  "status": 422,
  "detail": "Balance 30.00 EUR is lower than the requested 50.00 EUR.",
  "instance": "/v1/transfers/tr_123",
  "traceId": "4bf92f3577b34da6a3ce929d0e0e4736",
  "errors": [ { "field": "amount", "code": "exceeds_balance" } ]
}
```

Spring Boot 3 supports this out of the box. You get `ProblemDetail`, `ErrorResponseException`, and `spring.mvc.problemdetails.enabled=true` for built-in exceptions.

```java
@RestControllerAdvice
class ApiErrors extends ResponseEntityExceptionHandler {
    @ExceptionHandler(InsufficientFundsException.class)
    ProblemDetail insufficientFunds(InsufficientFundsException ex) {
        ProblemDetail pd = ProblemDetail.forStatusAndDetail(HttpStatus.UNPROCESSABLE_ENTITY, ex.getMessage());
        pd.setType(URI.create("https://api.example.com/problems/insufficient-funds"));
        pd.setTitle("Insufficient funds");
        pd.setProperty("traceId", Span.current().getSpanContext().getTraceId());
        return pd;                                     // never leak stack traces or SQL
    }
}
```

## 5. Pagination, filtering, sorting

| Style | Pros | Cons |
|---|---|---|
| Offset `?page=40&size=50` | simple, you can jump to page N | `OFFSET` gets slow on deep pages (the DB scans and throws away rows); items shift when new rows are inserted |
| **Cursor / keyset** `?after=eyJpZCI6...&limit=50` | O(log n) per page through an index, stable when rows are inserted | no random page access |

```java
@GetMapping("/v1/orders")
Page<OrderView> list(@RequestParam(required = false) String after,
                     @RequestParam(defaultValue = "50") @Max(200) int limit,   // hard cap
                     @RequestParam(required = false) OrderStatus status,
                     @AuthenticationPrincipal Jwt jwt) {
    Cursor c = Cursor.decode(after);                    // base64 of (createdAt, id): opaque to clients
    List<OrderView> rows = repo.findPage(jwt.getSubject(), status, c, limit + 1);  // keyset: WHERE (created_at, id) < (?, ?)
    boolean more = rows.size() > limit;
    List<OrderView> page = more ? rows.subList(0, limit) : rows;
    String next = more ? Cursor.encode(page.getLast()) : null;   // Java 21 SequencedCollection
    return new Page<>(page, next);
}
```

Filtering looks like `?status=PAID&createdAfter=2026-12-01T00:00:00Z`. Sorting looks like `?sort=-createdAt,id`. If payloads are big, offer sparse fields: `?fields=id,status,total`. Always check these against an allow-list. Never pass sort fields into SQL without checking them.

## 6. Caching and concurrency with ETags

```mermaid
sequenceDiagram
  participant A as Client A
  participant API
  participant B as Client B
  A->>API: GET /orders/1
  API-->>A: 200 ETag "v7"
  B->>API: GET /orders/1
  API-->>B: 200 ETag "v7"
  A->>API: PATCH /orders/1 If-Match "v7"
  API-->>A: 200 ETag "v8"
  B->>API: PATCH /orders/1 If-Match "v7"
  API-->>B: 412 Precondition Failed
```

The ETag can be the JPA `@Version` value. The same pair of headers gives you two things. On reads, you get cheap revalidation (`If-None-Match` returns 304). On writes, you get **optimistic locking over HTTP**. Set `Cache-Control` on purpose: `no-store` for personal data, `public, max-age=300` for reference data.

## 7. Async operations

Long-running work returns `202 Accepted` with `Location: /v1/exports/exp_9`. The client polls that resource (`status: RUNNING | SUCCEEDED | FAILED`, plus `Retry-After` hints) or registers a webhook. Don't hold HTTP connections open for minutes.

## 8. Contract-first with OpenAPI

Write the OpenAPI 3.1 document first and review it like code. Generate server interfaces (openapi-generator) and client SDKs from it. Lint it in CI with Spectral rules for naming, pagination, and error format. Catch breaking changes with `oasdiff`. Code-first with springdoc-openapi works too, as long as you review and diff the generated spec.

## 9. Security as part of design

- Authenticate everything (OAuth2/OIDC bearer tokens). Authorize **per object** (`WHERE id = ? AND owner_id = ?`) to prevent BOLA/IDOR.
- Use separate request DTOs, so clients can't mass-assign `role` or `status`.
- Set limits: max page size, max body size, timeouts, and rate limits per client.
- TLS only, HSTS, and no secrets in URLs (URLs end up in logs).

## Production story

A partner API returned `200 {"error": "..."}` for failures and used offset pagination. Partners' retry logic never fired on real failures. A nightly sync job paged through 4M orders with `OFFSET`. It took 6 hours, and it skipped records when new orders shifted the pages. We moved to Problem Details with proper status codes and keyset cursors. The sync dropped to about 20 minutes with no missing rows. Partner support tickets about "silent failures" went away. The v1 behavior stayed in place for a 6-month sunset window.

## Common follow-ups

- **"HATEOAS?"** It is useful mostly for `next` links and discoverable actions. Full hypermedia is rarely worth it for internal APIs.
- **"404 or 403 for someone else's resource?"** 404, so you don't confirm that it exists.
- **"How do you name fields?"** Use one convention (camelCase is common in JSON APIs). Use ISO-8601 UTC timestamps. Send money as `{ "amount": "12.30", "currency": "EUR" }` or in minor units, never as floats.
- **"Bulk operations?"** Use `POST /orders:batchCreate` with a result for each item (a 207-like body), and cap the size.

## Pitfalls

- Verbs in URLs and mixed plural and singular names.
- List endpoints with no limit. They work in dev and time out in prod.
- A different error shape for each team or endpoint.
- Using 500 for validation errors. That triggers retries and pages on-call.
- Exposing JPA entities directly (lazy-loading exceptions, leaked fields, mass assignment).
- Shipping breaking changes with no version or deprecation window.
