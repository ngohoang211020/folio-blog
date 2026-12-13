---
title: What are the most important API security risks (OWASP API Top 10) and how do you prevent them in Spring?
topic: observability-security
kind: concept
difficulty: medium
tags: [security, owasp, authorization, api]
order: 40
spokenAnswer: >-
  The number one risk is broken object-level authorization: an endpoint like get order by id that only checks the user is
  logged in, not that the order belongs to them, so changing the id leaks other people's data. I prevent it by checking
  ownership in every query, for example find by id and owner id, or method security. Next are broken authentication, weak
  token handling; broken property-level authorization, like mass assignment where a client sets isAdmin in a JSON body, so
  I use explicit request DTOs; unrestricted resource consumption, solved with rate limits, pagination caps and payload
  limits; and server-side request forgery when the server fetches user-supplied URLs. Plus the basics: parameterized
  queries, validated input, secrets in a vault, dependency scanning, security headers, and not leaking stack traces in
  error responses.
createdAt: 2026-12-13T00:00:00.000Z
---

| Risk (OWASP API 2023) | Prevention in a Spring service |
|---|---|
| **BOLA** (object-level authz) | `findByIdAndOwnerId(id, currentUser)`; `@PostAuthorize`; tests for cross-tenant access |
| Broken authentication | OAuth2 resource server, short-lived JWT, validate `iss/aud/exp`, MFA for admins |
| Property-level authz / mass assignment | separate request DTOs; never bind directly to entities; response DTOs hide fields |
| Unrestricted resource consumption | rate limiting, max page size, request size limits, timeouts |
| Function-level authz | deny by default; admin endpoints separate; role checks |
| Sensitive business flows | anti-automation, velocity limits (e.g. checkout, OTP) |
| SSRF | allow-list outbound hosts; block internal IP ranges/metadata endpoint |
| Misconfiguration | no stack traces, CORS allow-list, security headers, actuator locked down |
| Improper inventory | API catalog, retire old versions |
| Unsafe consumption of 3rd-party APIs | validate & time-out upstream responses |

```java
@GetMapping("/orders/{id}")
OrderView get(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    return orders.findByIdAndCustomerId(id, jwt.getSubject())       // ownership in the query
                 .map(OrderView::from)
                 .orElseThrow(() -> new ResponseStatusException(NOT_FOUND)); // 404, not 403: don't reveal existence
}
```
