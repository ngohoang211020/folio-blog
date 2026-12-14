---
title: "Backend Engineering Essentials (Part 2): AuthN, Sessions vs JWT, OAuth 2.0 & OWASP Top 10"
excerpt: "Choosing stateful Redis sessions vs stateless JWTs, OAuth 2.0 PKCE flow, and mitigating the top OWASP API Security flaws (BOLA, mass assignment, rate limits)."
category: "backend"
tags:
  - authentication
  - jwt
  - oauth2
  - owasp
  - security
status: "published"
series: "Backend Engineering Essentials"
part: 2
createdAt: "2026-12-03T10:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** For auth, use **short-lived JWTs (5 to 15 minutes) + rotating HttpOnly Refresh Tokens**. Opaque sessions in Redis also work. Then, on every endpoint, check **object-level ownership (`ownerId == callerId`)**. This stops the #1 OWASP API bug: **BOLA**.

## Sessions vs JWTs

Both approaches work. They make different trade-offs.

| Dimension | Stateful Server Session (Redis) | Stateless Signed JWT (`RS256` / `ES256`) |
| :--- | :--- | :--- |
| **Instant Revocation** | Right away (`DEL session:xyz`) | Hard until `exp` passes (so keep `exp` short!) |
| **Microservice Verification** | Each service calls the auth service or Redis store | Each service checks the signature locally (works offline) |
| **Payload Size** | A tiny cookie with an opaque ID | A bigger `Authorization: Bearer ...` header |

```mermaid
flowchart LR
    Client["Browser / Mobile App"] -->|"1. Auth Code + PKCE Challenge"| Auth["Identity Provider (OIDC)"]
    Auth -->|"2. Short Access JWT + Refresh Token"| Client
    Client -->|"3. Bearer JWT"| API["Resource API (Verify Sig + Check BOLA Owner)"]
```

## OWASP API Security Top 10 Essentials

1. **API1: Broken Object Level Authorization (BOLA / IDOR)**: A valid JWT is not enough to trust `GET /orders/{orderId}`! The token says who the user is. It does not say they own this order. Always enforce `WHERE id = :orderId AND customer_id = :authenticatedUserId`.
2. **API3: Broken Object Property Authorization (Mass Assignment)**: Never bind JPA `@Entity` classes directly to `@RequestBody`. Bind explicit DTO `record`s that hold only the allowed fields. Fields like `role` or `isAdmin` must stay out!
3. **API4: Unrestricted Resource Consumption**: Put limits on request payload size. Cap the pagination `pageSize` (`<= 100`). And enforce rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)).

```java
// Enforce object-level ownership directly inside the query
public OrderResponse getCustomerOrder(UUID orderId, UUID authenticatedCustomerId) {
    return orderRepo.findByIdAndCustomerId(orderId, authenticatedCustomerId)
            .map(OrderResponse::from)
            .orElseThrow(() -> new OrderNotFoundException(orderId));
}
```

## Recommended Sources

- [OWASP API Security Top 10 (2023)](https://owasp.org/API-Security/editions/2023/en/0x11-t10/)
- [OAuth 2.0 Security Best Current Practice (RFC 9700)](https://datatracker.ietf.org/doc/html/rfc9700)
