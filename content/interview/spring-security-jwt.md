---
title: How would you secure a Spring Boot REST API with OAuth2 / JWT?
topic: spring
kind: concept
difficulty: medium
tags: [security, jwt, oauth2, spring-security, resource-server, authorization]
order: 50
spokenAnswer: >-
  I would not build login or token issuing into the service. Users log in against an identity provider, such as
  Keycloak, Okta or Entra ID. They use the authorization code flow with PKCE. The provider issues a short lived,
  signed JWT access token. My Spring Boot service is just an OAuth2 resource server. I set the issuer URI. Spring
  discovers the JWKS endpoint and caches the public keys. Then it validates every request locally. It checks the
  signature, the expiry, the issuer and the audience, so a token made for another API is rejected. Next, I map scopes
  or roles from the token into authorities with a JwtAuthenticationConverter. Coarse rules go into the
  SecurityFilterChain, for example, this endpoint needs the orders write scope. Business rules go into method
  security. For example, PreAuthorize checks that the caller owns the order. Broken object level authorization is the
  most common API vulnerability. The API is stateless, so no session, and no CSRF for bearer tokens. I keep access
  tokens to a few minutes. I never put sensitive data in them, because they are signed but not encrypted. Revocation
  is the weak spot, and I accept that. So I rely on short expiry, plus a denylist for critical cases. Service to
  service calls use the client credentials grant or mTLS.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Make the API an **OAuth2 resource server**. An external authorization server (Keycloak, Okta, Auth0, Entra ID, Spring Authorization Server) authenticates users. It issues **short-lived JWT access tokens with asymmetric signatures**. The API validates them **locally** with cached public keys (JWKS). It checks `iss`, `aud`, `exp` and `nbf`, and maps claims to authorities. Then it enforces authorization at two levels: URL rules in the `SecurityFilterChain`, and object-level rules in method security. Keep the API stateless. Don't invent your own token format. And plan for revocation and key rotation from day one.

## The moving parts

| Role (OAuth2 term) | In practice | Responsibility |
|---|---|---|
| Resource owner | the end user | gives consent |
| Client | SPA, mobile app, BFF, another service | gets tokens, calls the API |
| Authorization server | Keycloak, Okta, Entra ID | authenticates, issues tokens, publishes JWKS |
| Resource server | **your Spring Boot API** | validates tokens, authorizes requests |

OAuth2 is about **delegated authorization**. OpenID Connect adds identity (the ID token, `/userinfo`). An API should accept **access tokens** only, never ID tokens.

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

1. `BearerTokenAuthenticationFilter` takes the token from the `Authorization: Bearer` header.
2. `NimbusJwtDecoder` parses the JWS. It reads the `kid` header and finds the matching public key in the cached JWKS. An unknown `kid` triggers a refresh. That is how **key rotation** works without restarts.
3. Validators check the signature algorithm (RS256/ES256 by default, never `none`). They check `exp`/`nbf` with a default clock skew of 60 seconds, `iss`, and `aud` if it is configured.
4. `JwtAuthenticationConverter` turns claims into `GrantedAuthority`s. By default, `scope`/`scp` becomes `SCOPE_xxx`.
5. The resulting `JwtAuthenticationToken` goes into the `SecurityContext`. Authorization filters and method interceptors then make decisions.

There is no network call per request. Validation uses only CPU (an RSA-2048 verify takes tens of microseconds). This is the main reason to pick JWT over opaque tokens with introspection.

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

`hasAuthority("SCOPE_orders:read")` says the caller may read orders. It does not say **which** orders. The OWASP API Security Top 10 ranks Broken Object Level Authorization (BOLA/IDOR) first for a reason.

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

An even safer pattern is to scope the queries by the caller: `findByIdAndCustomerId(id, currentUser)`. Then a missing check cannot leak data. Return 404 instead of 403, so you don't confirm that the resource exists.

## Token design and lifecycle

| Concern | Recommendation |
|---|---|
| Signing | RS256 or ES256 (asymmetric). Avoid HS256 with a secret shared across services: anyone who can verify can also forge |
| Access token lifetime | 5 to 15 minutes |
| Refresh tokens | only in the client/BFF, rotated on use, revocable at the auth server |
| Claims | `sub`, `iss`, `aud`, `exp`, `scope`, maybe tenant. No PII or secrets: the JWT payload is Base64, and anyone can read it |
| Revocation | short TTL; for critical cases, a `jti` denylist in Redis, or opaque tokens with introspection |
| Key rotation | publish the new key in JWKS before you sign with it; keep the old key until its tokens expire |
| Browser clients | BFF pattern: tokens stay on the server, and the browser gets an HttpOnly SameSite cookie (then you need CSRF protection again) |
| Service to service | client credentials grant with its own audience, or mTLS / service mesh identity |
| Token theft | sender-constrained tokens (mTLS-bound or DPoP) for high-value APIs |

### JWT vs opaque tokens

| | Self-contained JWT | Opaque + introspection |
|---|---|---|
| Validation | local, no network | a call to the auth server per request (cache it) |
| Revocation | hard until expiry | immediate |
| Token size | 1 to 2 KB headers | small |
| Privacy | clients can see the claims | nothing visible |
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

`SecurityMockMvcRequestPostProcessors.jwt()` builds an authenticated token without a real authorization server. Add one end-to-end test with Testcontainers Keycloak to check the issuer and audience settings.

## Production story

A partner integration reused a token issued for our mobile app (same issuer, different client). It used it to call an internal admin API. That API only validated the signature and the issuer. Nothing in the token said it was meant for admin APIs, but the API accepted it anyway. We added `aud` validation on every resource server (one property). We had the authorization server issue audience-restricted tokens per API. And we moved the admin API behind a separate realm. During the audit, we also found an endpoint that took `customerId` from the request body instead of the token. We changed it to get the identity from `sub`. We also added BOLA tests that try to read another user's resources.

## Common follow-ups

- **"Why disable CSRF?"** CSRF abuses ambient credentials (cookies). The client adds bearer tokens explicitly, so a cross-site form cannot attach them. If you switch to cookies (BFF), turn CSRF back on.
- **"401 vs 403?"** 401 means no token or an invalid token (with `WWW-Authenticate`). 403 means a valid identity without enough permission.
- **"How do you log out a JWT?"** You can't, on the server side, without state. Use short expiry, revoke the refresh token, and denylist the `jti` for emergencies.
- **"Where do roles come from?"** From the authorization server. Map them with a converter. Don't trust role claims from tokens your issuer did not sign.
- **"Can I pass the token downstream?"** Token relay is fine within one trust domain, if the audiences allow it. Otherwise use token exchange (RFC 8693) or client credentials.
- **"Rate limiting?"** Do it at the gateway, per `sub` or client id. Spring Security doesn't do it.

## Pitfalls

- Validating the signature but not `aud`, or accepting tokens from any issuer.
- Putting PII, or permissions that change often, into long-lived tokens.
- Using `permitAll()` patterns that match more paths than you meant. Prefer deny-by-default with `anyRequest().authenticated()`.
- Storing tokens in `localStorage` in SPAs (XSS can steal them). Prefer a BFF with HttpOnly cookies.
- HS256 with a hard-coded secret in `application.yml`.
- Logging full `Authorization` headers.
- Relying only on URL rules and skipping ownership checks.
