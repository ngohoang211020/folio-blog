---
title: What are the most important API security risks (OWASP API Top 10) and how do you prevent them in Spring?
topic: observability-security
kind: concept
difficulty: medium
tags: [security, owasp, authorization, api, spring-security, bola, ssrf]
order: 40
spokenAnswer: >-
  The OWASP API Security Top 10 from 2023 is mostly about authorization, not injection. Number one is broken object
  level authorization. Think of an endpoint like get order by ID. It checks that you are logged in, but not that the
  order is yours. So if you change the ID in the URL, you see other customers' data. I prevent this by putting
  ownership into the query itself, like find by ID and customer ID, or by using a method security check. And I write
  tests where user A tries to read user B's resources. Next is broken authentication. Here I rely on the Spring
  Security OAuth2 resource server. I validate issuer, audience and expiry, and I keep tokens short lived. Broken
  property level authorization covers mass assignment and oversharing. So I never bind requests to JPA entities. I use
  explicit request and response DTOs. Unrestricted resource consumption means rate limits, max page sizes, body size
  limits and timeouts. Function level authorization means admin endpoints are deny by default. Then there are
  sensitive business flows, like checkout or OTP, that need anti automation. There is SSRF when we fetch URLs that
  users give us. There is security misconfiguration, like exposed actuator endpoints or stack traces. There is poor
  inventory of old API versions. And there is trusting third party APIs blindly. On top of that, I keep parameterized
  queries, dependency scanning, and secrets in a vault as basic hygiene.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

APIs expose object IDs and business logic directly. So the top risks are **authorization failures**. They come at three levels: object-level (BOLA), property-level (mass assignment, over-exposure), and function-level. After that come **authentication** flaws, **resource consumption** (DoS and cost), **business-flow abuse**, **SSRF**, **misconfiguration**, **inventory** gaps, and **unsafe consumption of third-party APIs**. In Spring, the answer is: an OAuth2 resource server, a deny-by-default `SecurityFilterChain`, ownership in every query, explicit DTOs, limits everywhere, and tests that try to break authorization.

## The OWASP API Security Top 10 (2023)

| # | Risk | Typical bug | Spring-side prevention |
|---|---|---|---|
| API1 | **Broken Object Level Authorization (BOLA)** | `GET /orders/{id}` returns any order | ownership in queries, `@PreAuthorize`/`@PostAuthorize`, tenant filters, cross-user tests |
| API2 | Broken Authentication | unsigned or unvalidated JWT, no brute-force protection | `oauth2ResourceServer().jwt()`, validate `iss`/`aud`/`exp`, short-lived tokens, rate-limited login, MFA |
| API3 | Broken Object Property Level Authorization | the client sets `role` through JSON; the response leaks `passwordHash` | separate request/response DTOs; `@JsonIgnore` is not enough as a strategy |
| API4 | Unrestricted Resource Consumption | `?size=1000000`, huge uploads, expensive SMS sends | max page size, body/multipart limits, timeouts, rate limits, cost quotas |
| API5 | Broken Function Level Authorization | normal users can reach `/admin/users` | deny by default, role checks per route and method, a separate admin surface |
| API6 | Unrestricted Access to Sensitive Business Flows | bots buy all the stock, OTP or referral abuse | velocity limits, device fingerprinting, CAPTCHA/step-up at the flow level |
| API7 | Server Side Request Forgery (SSRF) | "import from URL" fetches `http://169.254.169.254/` | allow-list hosts, block private ranges, resolve then validate, IMDSv2, egress proxy |
| API8 | Security Misconfiguration | stack traces, loose CORS, open actuator | Problem Details without internals, CORS allow-list, locked-down actuator, headers |
| API9 | Improper Inventory Management | a forgotten `/v1` or staging API with weaker controls | an API catalog, exposure only through the gateway, retire old versions |
| API10 | Unsafe Consumption of APIs | trusting partner responses, following redirects blindly | validate upstream data, timeouts, TLS verification, size limits |

## API1: BOLA in depth

```mermaid
sequenceDiagram
  participant Att as Attacker (user 7)
  participant API as Orders API
  participant DB
  Att->>API: GET /orders/1001 (own order)
  API->>DB: SELECT * FROM orders WHERE id = 1001
  DB-->>API: order of user 7
  Att->>API: GET /orders/1002 (changed ID)
  API->>DB: SELECT * FROM orders WHERE id = 1002
  DB-->>API: order of user 9
  API-->>Att: 200 with another customer's data
  Note over Att,DB: Authentication passed, authorization never checked ownership
```

Random UUIDs make guessing harder, but they are **not** authorization. IDs leak through logs, referrers, and shared links.

```java
@RestController
@RequestMapping("/v1/orders")
class OrderController {
    private final OrderRepository orders;
    OrderController(OrderRepository orders) { this.orders = orders; }

    @GetMapping("/{id}")
    OrderView get(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
        UUID customerId = UUID.fromString(jwt.getSubject());
        return orders.findByIdAndCustomerId(id, customerId)            // ownership is part of the query
                     .map(OrderView::from)                               // response DTO: only intended fields
                     .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND)); // 404: don't reveal existence
    }
}

interface OrderRepository extends JpaRepository<Order, UUID> {
    Optional<Order> findByIdAndCustomerId(UUID id, UUID customerId);
}
```

For more complex rules (support agents, shared resources, tenants), put the decision in one central place:

```java
@Component("authz")
class OrderAuthz {
    private final OrderRepository orders;
    OrderAuthz(OrderRepository orders) { this.orders = orders; }
    boolean canRead(UUID orderId, Authentication auth) {
        if (auth.getAuthorities().stream().anyMatch(a -> a.getAuthority().equals("SCOPE_orders:read-all"))) return true;
        return orders.existsByIdAndCustomerId(orderId, UUID.fromString(auth.getName()));
    }
}

@PreAuthorize("@authz.canRead(#id, authentication)")
public OrderView getForSupport(UUID id) { ... }
```

Multi-tenant systems add a **tenant filter at the data layer**. This can be Hibernate `@TenantId` / filters, or Postgres row-level security keyed by a session variable. Then a forgotten check in one endpoint doesn't leak data across tenants.

## Authentication and the filter chain

```java
@Configuration
@EnableMethodSecurity
class SecurityConfig {
    @Bean
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http
            .csrf(csrf -> csrf.disable())                                  // stateless bearer-token API, no cookies
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(a -> a
                .requestMatchers("/actuator/health/**").permitAll()
                .requestMatchers("/v1/admin/**").hasAuthority("SCOPE_admin")      // API5
                .requestMatchers(HttpMethod.DELETE, "/v1/**").hasAuthority("SCOPE_write")
                .requestMatchers("/v1/**").authenticated()
                .anyRequest().denyAll())                                    // deny by default
            .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))    // signature + exp/nbf + issuer
            .build();
    }

    @Bean
    JwtDecoder jwtDecoder(@Value("${spring.security.oauth2.resourceserver.jwt.issuer-uri}") String issuer) {
        NimbusJwtDecoder decoder = JwtDecoders.fromIssuerLocation(issuer);
        OAuth2TokenValidator<Jwt> audience = new JwtClaimValidator<List<String>>("aud",
                aud -> aud != null && aud.contains("orders-api"));         // reject tokens minted for other APIs
        decoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(JwtValidators.createDefaultWithIssuer(issuer), audience));
        return decoder;
    }
}
```

Note: disabling CSRF is correct only for APIs that authenticate with `Authorization` headers. If the API uses session cookies (for example, a BFF), keep CSRF protection on.

## API3: mass assignment and data exposure

```java
// BAD: client can send {"email": "...", "role": "ADMIN", "creditLimit": 1000000}
@PatchMapping("/users/me") User update(@RequestBody User entity) { return repo.save(entity); }

// GOOD: request DTO contains only what the caller may change
record UpdateProfileRequest(@Size(max = 100) String displayName, @Email String email) {}
record UserView(UUID id, String displayName, String email) {           // no hash, no internal flags
    static UserView from(User u) { return new UserView(u.getId(), u.getDisplayName(), u.getEmail()); }
}
```

## API4 and API6: limits and abuse

```yaml
spring:
  servlet:
    multipart:
      max-file-size: 5MB
      max-request-size: 6MB
server:
  tomcat:
    max-swallow-size: 2MB
    connection-timeout: 5s
```

Add more on top. Put `@Max(100)` on the page size. Set query timeouts (`spring.jpa.properties.jakarta.persistence.query.timeout`). Add rate limits per client at the gateway. Add per-user quotas on expensive operations (SMS, exports, LLM calls). And add velocity checks at the flow level, for example max 5 OTP attempts per phone per hour, failing closed.

## API7: SSRF

```java
URI validateOutbound(String raw) throws Exception {
    URI uri = URI.create(raw);
    if (!Set.of("https").contains(uri.getScheme())) throw new IllegalArgumentException("scheme");
    if (!ALLOWED_HOSTS.contains(uri.getHost())) throw new IllegalArgumentException("host");  // allow-list beats deny-list
    for (InetAddress a : InetAddress.getAllByName(uri.getHost())) {
        if (a.isLoopbackAddress() || a.isSiteLocalAddress() || a.isLinkLocalAddress() || a.isAnyLocalAddress())
            throw new IllegalArgumentException("internal address");     // blocks 10/8, 192.168/16, 169.254/16, 127/8
    }
    return uri;   // also: disable redirects in the HTTP client, or re-validate every hop (DNS rebinding)
}
```

On AWS, enforce **IMDSv2** (session tokens, hop limit 1). Then a basic SSRF can't read instance credentials. Also route outbound traffic through an egress proxy with an allow-list.

## API8: misconfiguration checklist

- Set `server.error.include-stacktrace=never`, and return Problem Details without SQL or class names.
- Actuator: expose only `health`, `info`, and `prometheus`. Put management on a separate port that the internet can't reach.
- CORS: list origins explicitly. Never use `*` with credentials.
- Add security headers (HSTS, `X-Content-Type-Options`). Allow TLS 1.2+ only.
- Keep no secrets in properties files or images. Use Vault or AWS Secrets Manager.

## Defense in depth

```mermaid
flowchart LR
  C[Client] --> W["WAF + rate limits"]
  W --> G["API gateway: authN, quotas, schema validation"]
  G --> S["Spring service: authZ per object and field, DTOs, limits"]
  S --> D["Data layer: tenant filters / RLS, least-privilege DB user"]
  S --> O["Outbound: egress allow-list, timeouts"]
```

No single layer is enough. A gateway can authenticate, but it rarely knows who owns order 1002. That check must live in the service.

## Production story

A penetration test of a B2B invoicing API found a problem. `GET /v1/invoices/{id}` only checked for a valid token. The IDs were UUIDs, so the team thought it was safe. But invoice URLs were in emails, and customers forwarded those emails to their accountants. The accountants' tokens (from other companies) could fetch the invoices. The fix had three parts. They used `findByIdAndTenantId` in all repositories. They added a Hibernate tenant filter as a safety net. And they built an automated test suite. It logs in as tenant A, replays every recorded request against tenant B's resources, and expects 404. The suite caught two more endpoints, including an export job that everyone had missed.

## Common follow-ups

- **"Where should authorization live: gateway or service?"** Do coarse checks (authenticated, scopes) at the gateway. Do object and field authorization in the service, close to the data.
- **"JWT or opaque tokens?"** JWTs avoid a call on every request, but you can't revoke them before they expire. Keep them short-lived (minutes) and use refresh tokens. Or use opaque tokens with introspection for high-risk APIs.
- **"Is SQL injection still relevant?"** It moved down the list, because ORMs and parameterized queries are now standard. But native queries built from strings, and dynamic `ORDER BY`, still cause it.
- **"How do you test this all the time?"** Run authorization tests in CI, DAST in staging, and dependency scanning (OWASP Dependency-Check, Dependabot). Add regular pentests.

## Pitfalls

- Treating authentication as authorization.
- Relying on IDs that can't be guessed, instead of ownership checks.
- Binding request bodies directly to JPA entities.
- No limit on page sizes and uploads.
- Exposing actuator endpoints or old API versions to the public.
- Fetching URLs that users give you, with redirects on and no address checks.
