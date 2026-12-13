---
title: How would you secure a Spring Boot REST API with OAuth2 / JWT?
topic: spring
kind: concept
difficulty: medium
tags: [security, jwt, oauth2, spring-security, resource-server, authorization]
order: 50
spokenAnswer: >-
  I would not build login or token issuing into the service. Users authenticate against an identity provider such as
  Keycloak, Okta or Entra ID using the authorization code flow with PKCE, and the provider issues a short-lived signed
  JWT access token. My Spring Boot service is just an OAuth2 resource server. I set the issuer URI, Spring discovers the
  JWKS endpoint, caches the public keys and validates every request locally, checking the signature, the expiry, the
  issuer and the audience, so a token minted for another API is rejected. Then I map scopes or roles from the token into
  authorities with a JwtAuthenticationConverter. Coarse rules go into the SecurityFilterChain, like this endpoint needs
  the orders write scope, and business rules go into method security, for example PreAuthorize checking that the caller
  owns the order, because broken object level authorization is the most common API vulnerability. The API is stateless,
  so no session and no CSRF for bearer tokens. I keep access tokens to a few minutes, never put sensitive data in them
  because they are signed but not encrypted, and accept that revocation is the weak spot, so I rely on short expiry plus
  a denylist for critical cases. Service to service calls use the client credentials grant or mTLS.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Make the API an **OAuth2 resource server**: an external authorization server (Keycloak, Okta, Auth0, Entra ID, Spring Authorization Server) authenticates users and issues **short-lived, asymmetrically signed JWT access tokens**; the API validates them **locally** with cached public keys (JWKS), checks `iss`, `aud`, `exp`, `nbf`, maps claims to authorities, and enforces authorization at two levels: URL rules in the `SecurityFilterChain` and object-level rules in method security. Keep the API stateless, don't invent your own token format, and plan for revocation and key rotation from day one.

## The moving parts

| Role (OAuth2 term) | In practice | Responsibility |
|---|---|---|
| Resource owner | the end user | grants consent |
| Client | SPA, mobile app, BFF, another service | obtains tokens, calls the API |
| Authorization server | Keycloak, Okta, Entra ID | authenticates, issues tokens, publishes JWKS |
| Resource server | **your Spring Boot API** | validates tokens, authorizes requests |

OAuth2 is about **delegated authorization**; OpenID Connect adds identity (the ID token, `/userinfo`). An API should accept **access tokens** only, never ID tokens.

```mermaid
sequenceDiagram
    participant U as User browser
    participant C as Client (BFF or SPA)
    participant AS as Authorization server
    participant API as Orders API (resource server)
    U->>C: open app
    C->>AS: authorization code + PKCE
    AS-->>U: login page, MFA
    AS-->>C: access token (JWT, 5 min) + refresh token
    C->>API: GET /orders/42 with Bearer token
    API->>AS: fetch JWKS (first time, then cached)
    API->>API: verify signature, iss, aud, exp, map scopes
    API-->>C: 200 or 401 / 403
```

## What the resource server does on every request

1. `BearerTokenAuthenticationFilter` extracts the token from the `Authorization: Bearer` header.
2. `NimbusJwtDecoder` parses the JWS, reads the `kid` header and looks up the matching public key from the cached JWKS. Unknown `kid` triggers a refresh, which is how **key rotation** works without restarts.
3. Validators check signature algorithm (RS256/ES256 by default, never `none`), `exp`/`nbf` with a default clock skew of 60 seconds, `iss`, and `aud` if configured.
4. `JwtAuthenticationConverter` turns claims into `GrantedAuthority`s. By default `scope`/`scp` becomes `SCOPE_xxx`.
5. The resulting `JwtAuthenticationToken` goes into the `SecurityContext`; authorization filters and method interceptors make decisions.

No network call per request: validation is CPU-only (an RSA-2048 verify is on the order of tens of microseconds), which is the main reason to choose JWT over opaque tokens with introspection.

## Configuration (Spring Boot 3.x, Spring Security 6.x)

```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://auth.example.com/realms/shop   # discovers jwks_uri, validates iss
          audiences: orders-api                              # reject tokens for other APIs
          # authorities-claim-name / authority-prefix exist for simple claim mapping;
          # for nested claims (Keycloak) use a custom converter as below
```

```java
@Configuration
@EnableMethodSecurity            // enables @PreAuthorize / @PostAuthorize
class SecurityConfig {

    @Bean
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http
            .csrf(AbstractHttpConfigurer::disable)                      // bearer tokens, no cookies
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .cors(Customizer.withDefaults())
            .authorizeHttpRequests(a -> a
                .requestMatchers("/actuator/health/**").permitAll()
                .requestMatchers(HttpMethod.GET, "/orders/**").hasAuthority("SCOPE_orders:read")
                .requestMatchers(HttpMethod.POST, "/orders").hasAuthority("SCOPE_orders:write")
                .requestMatchers("/admin/**").hasRole("ADMIN")
                .anyRequest().authenticated())                          // deny-by-default posture
            .oauth2ResourceServer(o -> o.jwt(j -> j.jwtAuthenticationConverter(jwtConverter())))
            .build();
    }

    // Keycloak puts roles under realm_access.roles; merge them with scopes
    private Converter<Jwt, AbstractAuthenticationToken> jwtConverter() {
        var scopes = new JwtGrantedAuthoritiesConverter();               // SCOPE_ prefix
        return jwt -> {
            Collection<GrantedAuthority> authorities = new ArrayList<>(scopes.convert(jwt));
            Map<String, Object> realm = jwt.getClaimAsMap("realm_access");
            if (realm != null && realm.get("roles") instanceof List<?> roles) {
                roles.forEach(r -> authorities.add(new SimpleGrantedAuthority("ROLE_" + r)));
            }
            return new JwtAuthenticationToken(jwt, authorities, jwt.getSubject());
        };
    }
}
```

### Object-level authorization (the part people forget)

`hasAuthority("SCOPE_orders:read")` says the caller may read orders, not **which** orders. OWASP API Security Top 10 ranks Broken Object Level Authorization (BOLA/IDOR) first for a reason.

```java
@Service
class OrderService {

    @PreAuthorize("hasRole('SUPPORT') or @orderAccess.isOwner(#id, authentication)")
    public OrderDto get(UUID id) { ... }
}

@Component("orderAccess")
class OrderAccess {
    private final OrderRepository repo;
    OrderAccess(OrderRepository repo) { this.repo = repo; }

    boolean isOwner(UUID orderId, Authentication auth) {
        return repo.existsByIdAndCustomerId(orderId, auth.getName());   // sub claim
    }
}
```

An even safer pattern is to scope queries by the caller, `findByIdAndCustomerId(id, currentUser)`, so a missing check cannot leak data; return 404 rather than 403 to avoid confirming existence.

## Token design and lifecycle

| Concern | Recommendation |
|---|---|
| Signing | RS256 or ES256 (asymmetric). Avoid HS256 with a shared secret across services: anyone who can verify can forge |
| Access token lifetime | 5 to 15 minutes |
| Refresh tokens | only in the client/BFF, rotated on use, revocable at the auth server |
| Claims | `sub`, `iss`, `aud`, `exp`, `scope`, maybe tenant. No PII or secrets: JWT payload is Base64, readable by anyone |
| Revocation | short TTL; for critical cases a `jti` denylist in Redis, or opaque tokens with introspection |
| Key rotation | publish new key in JWKS before signing with it; keep old key until tokens expire |
| Browser clients | BFF pattern: tokens stay server-side, browser gets an HttpOnly SameSite cookie (then CSRF protection is needed again) |
| Service to service | client credentials grant with its own audience, or mTLS / service mesh identity |
| Token theft | sender-constrained tokens (mTLS-bound or DPoP) for high-value APIs |

### JWT vs opaque tokens

| | Self-contained JWT | Opaque + introspection |
|---|---|---|
| Validation | local, no network | call to auth server per request (cache it) |
| Revocation | hard until expiry | immediate |
| Token size | 1 to 2 KB headers | small |
| Privacy | claims visible to clients | nothing visible |
| Spring support | `oauth2ResourceServer().jwt()` | `oauth2ResourceServer().opaqueToken()` |

## Testing

```java
@WebMvcTest(OrderController.class)
@Import(SecurityConfig.class)
class OrderControllerSecurityTest {

    @Autowired MockMvc mvc;
    @MockitoBean OrderService service;

    @Test
    void writeRequiresScope() throws Exception {
        mvc.perform(post("/orders").with(jwt().authorities(new SimpleGrantedAuthority("SCOPE_orders:read")))
                .contentType(APPLICATION_JSON).content("{}"))
           .andExpect(status().isForbidden());
    }

    @Test
    void anonymousIsRejected() throws Exception {
        mvc.perform(get("/orders/1")).andExpect(status().isUnauthorized());
    }
}
```

`SecurityMockMvcRequestPostProcessors.jwt()` builds an authenticated token without a real authorization server; add one end-to-end test with Testcontainers Keycloak to verify issuer and audience settings.

## Production story

A partner integration reused a token issued for our mobile app (same issuer, different client) to call an internal admin API, because that API only validated the signature and issuer. Nothing in the token said it was meant for admin APIs, yet it was accepted. We added `aud` validation on every resource server (one property), had the authorization server issue audience-restricted tokens per API, and moved the admin API behind a separate realm. While auditing we also found an endpoint that took `customerId` from the request body instead of the token; we changed it to derive identity from `sub` and added BOLA tests that try to read another user's resources.

## Common follow-ups

- **"Why disable CSRF?"** CSRF exploits ambient credentials (cookies). Bearer tokens are added explicitly by the client, so a cross-site form cannot attach them. If you switch to cookies (BFF), turn CSRF back on.
- **"401 vs 403?"** 401: no or invalid token (with `WWW-Authenticate`). 403: valid identity, insufficient permission.
- **"How do you log out a JWT?"** You can't, server-side, without state. Short expiry, revoke the refresh token, denylist `jti` for emergencies.
- **"Where do roles come from?"** The authorization server; map them via a converter. Don't trust role claims from tokens your issuer did not sign.
- **"Can I propagate the token downstream?"** Token relay is fine within one trust domain if audiences allow it; otherwise use token exchange (RFC 8693) or client credentials.
- **"Rate limiting?"** At the gateway per `sub` or client id; Spring Security doesn't do it.

## Pitfalls

- Validating signature but not `aud`, or accepting tokens from any issuer.
- Putting PII or permissions that change frequently into long-lived tokens.
- Using `permitAll()` patterns that accidentally match more paths than intended; prefer deny-by-default with `anyRequest().authenticated()`.
- Storing tokens in `localStorage` in SPAs (XSS exfiltration); prefer BFF with HttpOnly cookies.
- HS256 with a hard-coded secret in `application.yml`.
- Logging full `Authorization` headers.
- Relying only on URL rules and skipping ownership checks.
