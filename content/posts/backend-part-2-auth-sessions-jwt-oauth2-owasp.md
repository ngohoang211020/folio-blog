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
> **TL;DR:** Use **short-lived JWTs (5–15m) + rotating HttpOnly Refresh Tokens** (or Redis opaque sessions) for auth, and verify **object-level ownership (`ownerId == callerId`)** on every endpoint to defeat OWASP #1 API bug: **BOLA**.

## Sessions vs JWTs

| Dimension | Stateful Server Session (Redis) | Stateless Signed JWT (`RS256` / `ES256`) |
| :--- | :--- | :--- |
| **Instant Revocation** | Immediate (`DEL session:xyz`) | Hard until `exp` expires (keep `exp` short!) |
| **Microservice Verification** | Calls auth/Redis store | Local cryptographic signature check (offline) |
| **Payload Size** | Tiny opaque ID cookie | Larger `Authorization: Bearer ...` header |

```mermaid
flowchart LR
    Client["Browser / Mobile App"] -->|"1. Auth Code + PKCE Challenge"| Auth["Identity Provider (OIDC)"]
    Auth -->|"2. Short Access JWT + Refresh Token"| Client
    Client -->|"3. Bearer JWT"| API["Resource API (Verify Sig + Check BOLA Owner)"]
```

## OWASP API Security Top 10 Essentials

1. **API1 — Broken Object Level Authorization (BOLA / IDOR)**: Never trust `GET /orders/{orderId}` just because the JWT is valid! Always enforce `WHERE id = :orderId AND customer_id = :authenticatedUserId`.
2. **API3 — Broken Object Property Authorization (Mass Assignment)**: Never bind JPA `@Entity` classes directly to `@RequestBody`; bind explicit DTO `record`s containing only allowed fields (`role` / `isAdmin` excluded!).
3. **API4 — Unrestricted Resource Consumption**: Bound request payload sizes, pagination `pageSize` max (`<= 100`), and enforce rate limiting (see [Designing a Distributed Rate Limiter](/posts/designing-distributed-rate-limiter)).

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
