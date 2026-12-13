---
title: How would you secure a Spring Boot REST API with OAuth2 / JWT?
topic: spring
kind: concept
difficulty: medium
tags: [security, jwt, oauth2]
order: 50
spokenAnswer: >-
  I'd make the service an OAuth2 resource server. Users authenticate with an identity provider like Keycloak or Auth0,
  which issues a signed JWT access token. Spring Security validates the signature using the provider's JWKS endpoint,
  checks expiry, issuer and audience, and maps scopes or roles to authorities. Authorization is enforced with request
  matchers in the SecurityFilterChain and method security like PreAuthorize for business rules such as owning a
  resource. I keep access tokens short-lived, use refresh tokens on the client side only, never put sensitive data in the
  JWT since it's only signed, not encrypted, and for service-to-service calls I use client credentials or mTLS.
  Revocation is the weakness of JWTs, so short expiry plus a denylist for critical cases.
createdAt: 2026-12-13T00:00:00.000Z
---

```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://auth.example.com/realms/shop   # discovers JWKS
          audiences: orders-api
```

```java
@Bean
SecurityFilterChain api(HttpSecurity http) throws Exception {
    return http
        .csrf(AbstractHttpConfigurer::disable)            // stateless API, no cookies
        .sessionManagement(s -> s.sessionCreationPolicy(STATELESS))
        .authorizeHttpRequests(a -> a
            .requestMatchers("/actuator/health/**").permitAll()
            .requestMatchers(HttpMethod.POST, "/orders").hasAuthority("SCOPE_orders:write")
            .anyRequest().authenticated())
        .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))
        .build();
}

@PreAuthorize("@orderAccess.isOwner(#id, authentication)")
public Order get(UUID id) { ... }
```

| Concern | Practice |
|---|---|
| Token lifetime | access 5–15 min, refresh rotation |
| Algorithms | RS256/ES256 (asymmetric), reject `none` |
| Revocation | short TTL + denylist (`jti`) in Redis for critical flows |
| Service-to-service | client credentials grant or mTLS (service mesh) |
| Common OWASP | IDOR (check ownership!), mass assignment, rate limiting |
