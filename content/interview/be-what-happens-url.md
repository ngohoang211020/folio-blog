---
title: What happens end-to-end when a user calls your API from the browser?
topic: backend
kind: concept
difficulty: easy
tags: [http, dns, tls, networking, cdn, load-balancer, spring-mvc, tomcat, latency]
order: 10
spokenAnswer: >-
  I would walk it hop by hop and point out where latency and failures hide. First the browser needs an IP, so it checks
  its own DNS cache, the OS cache, then a recursive resolver, which may go to the authoritative servers, and often a
  geo DNS answer points to the nearest CDN or load balancer edge. Then it connects. With HTTP 1.1 or 2 that is a TCP
  handshake plus a TLS 1.3 handshake, about two round trips before the first byte of the request, and with HTTP 3 over
  QUIC it is roughly one, and keep alive or session resumption removes most of that on later calls. If the call is
  cross origin with a JSON body or custom headers, the browser first sends a CORS preflight. At the edge a CDN or WAF
  may answer from cache or block it. Then an L7 load balancer or API gateway terminates TLS, checks auth and rate
  limits, and routes to a healthy pod. Inside Spring Boot, Tomcat accepts the connection, a worker or virtual thread runs
  the servlet filter chain for security, tracing and CORS, the DispatcherServlet picks the controller, Jackson binds
  the body, the service runs and borrows a connection from Hikari to query Postgres or hits Redis. The response is
  serialized, compressed and goes back the same way. Every hop is a place to add caching, timeouts and observability.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The request crosses roughly seven layers: **DNS → connection (TCP+TLS or QUIC) → edge (CDN/WAF) → load balancer / API gateway → application server → application code → data stores**, and then the response retraces the path. A strong answer names each hop, what it does, its rough cost, and what you would tune or monitor there. Interviewers use this question to see whether you understand the whole system, not just your controller.

```mermaid
sequenceDiagram
    participant B as Browser
    participant D as DNS resolver
    participant E as CDN and WAF edge
    participant G as LB or API gateway
    participant T as Tomcat in pod
    participant S as Spring app
    participant DB as Postgres or Redis
    B->>D: api.example.com A and AAAA
    D-->>B: edge IP, TTL 60s
    B->>E: TCP + TLS 1.3 or QUIC handshake
    B->>E: OPTIONS preflight if cross origin
    B->>E: GET /orders/42 with Authorization
    E->>G: forward, cache miss
    G->>G: auth, rate limit, route
    G->>T: HTTP/1.1 or h2 over pooled connection
    T->>S: filters, DispatcherServlet, controller
    S->>DB: query via HikariCP
    DB-->>S: rows
    S-->>T: JSON
    T-->>G: 200, gzip or br
    G-->>E: response
    E-->>B: response, maybe cached
```

## 1. DNS resolution

- Lookup order: browser cache → OS resolver cache (and `/etc/hosts`) → recursive resolver (ISP, corporate, or 1.1.1.1/8.8.8.8, possibly over DoH) → root → TLD (`.com`) → the domain's authoritative servers.
- Answers come with a **TTL**. Low TTLs (30–60 s) allow fast failover but cause more lookups; high TTLs are cheap but slow to change.
- Large sites return **geo-aware or anycast** addresses so the user hits the nearest edge.
- Browsers query A and AAAA and race IPv4/IPv6 connections (Happy Eyeballs). Newer setups also publish **HTTPS/SVCB** records so the browser learns HTTP/3 support before connecting.
- Cost: 0 ms when cached, tens of ms when not, occasionally hundreds.

## 2. Connection setup

| Protocol | Transport | Handshake before first request byte (new connection) | Notes |
|---|---|---|---|
| HTTP/1.1 + TLS 1.2 | TCP | ~3 RTT (TCP 1 + TLS 2) | one request at a time per connection |
| HTTP/2 + TLS 1.3 | TCP | ~2 RTT (TCP 1 + TLS 1) | multiplexed streams, HPACK headers; TCP head-of-line blocking |
| HTTP/3 | QUIC over UDP | ~1 RTT (transport + TLS combined) | no TCP HOL blocking, connection migration across networks |
| Resumed TLS 1.3 / QUIC with 0-RTT | | 0 RTT for early data | early data is replayable, so only for idempotent requests |

TLS verifies the server certificate chain against trusted roots, checks the hostname (SNI tells the server which cert to present), and negotiates keys with ephemeral (EC)DHE, giving forward secrecy. **ALPN** negotiates `h2` vs `http/1.1` inside the handshake. **HSTS** makes the browser go straight to HTTPS.

On a 100 ms RTT mobile link, a cold connection can cost 200–300 ms before your server sees anything. That is why keep-alive, connection reuse and edge termination close to users matter so much.

## 3. Browser-side rules: CORS and cookies

If the SPA on `app.example.com` calls `api.example.com`, the call is cross-origin. A "non-simple" request (JSON `Content-Type`, `Authorization` header, `PUT`/`DELETE`) triggers a **preflight** `OPTIONS` request; only if the response allows the origin, method and headers does the real request go out. `Access-Control-Max-Age` caches the preflight. Cookies only flow according to `SameSite`, `Secure` and `credentials` settings. CORS is enforced by the browser, not the server; curl ignores it.

## 4. Edge: CDN and WAF

- Static assets and cacheable GETs are served from the edge (`Cache-Control: public, max-age`, `ETag`, `stale-while-revalidate`).
- WAF and bot protection block malicious payloads; DDoS absorption happens here.
- The edge keeps **warm, pooled connections** to your origin, so even uncached API calls benefit: the user's expensive handshake terminates nearby.

## 5. Load balancer / API gateway

- An **L4** balancer forwards TCP/UDP flows; an **L7** balancer (ALB, Envoy, NGINX, an ingress controller, a gateway like Spring Cloud Gateway or Kong) understands HTTP: path routing, header-based canaries, retries, timeouts.
- Usually **terminates TLS** (re-encrypting to the backend if mTLS / a service mesh is used).
- Cross-cutting concerns: JWT validation or token introspection, rate limiting, request size limits, adding `X-Forwarded-For` / `X-Forwarded-Proto` / `traceparent` headers.
- Health checks decide which pods are eligible; in Kubernetes, the Service's endpoints reflect readiness probes.

## 6. Inside the Spring Boot service

```mermaid
flowchart LR
  A["Tomcat acceptor"] --> P["NIO poller"]
  P --> W["Worker thread or virtual thread"]
  W --> F["Filter chain: tracing, Spring Security, CORS"]
  F --> DS["DispatcherServlet"]
  DS --> HM["HandlerMapping finds controller"]
  HM --> AR["Argument resolvers and Jackson read body"]
  AR --> C["Controller, service, repository"]
  C --> H["HikariCP to Postgres"]
  C --> R["Redis cache"]
  C --> RV["Return value, Jackson write, compression"]
```

- **Tomcat (NIO connector)**: an acceptor thread accepts sockets (up to `server.tomcat.max-connections`, default 8192, plus an OS backlog `accept-count` of 100), a poller detects readable sockets, and a worker thread (default max 200, `server.tomcat.threads.max`) processes the request. With `spring.threads.virtual.enabled=true` each request runs on a virtual thread instead.
- **Filter chain**: observability (Micrometer tracing creates a span from `traceparent`), `FilterChainProxy` for Spring Security (authentication, CSRF, authorization), CORS, request logging.
- **DispatcherServlet**: `HandlerMapping` matches `GET /orders/{id}`, `HandlerAdapter` invokes it, argument resolvers bind path variables and use `HttpMessageConverter`s (Jackson) for bodies, `@Valid` runs Bean Validation, exceptions go to `@ControllerAdvice` / `ProblemDetail`.
- **Business logic and data**: a transaction begins, a connection is borrowed from **HikariCP**, Postgres parses/plans/executes the query using indexes and `shared_buffers` (or reads from disk), rows map to entities or records. A cache-aside lookup in Redis may avoid the DB entirely.

```java
@RestController
@RequestMapping("/orders")
@RequiredArgsConstructor
class OrderController {
    private final OrderQueries queries;

    @GetMapping("/{id}")
    ResponseEntity<OrderView> get(@PathVariable UUID id,
                                  @RequestHeader(value = HttpHeaders.IF_NONE_MATCH, required = false) String etag) {
        OrderView view = queries.find(id)                                  // read-only tx, short
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        String current = "\"" + view.version() + "\"";
        if (current.equals(etag)) {
            return ResponseEntity.status(HttpStatus.NOT_MODIFIED).eTag(current).build(); // no body sent
        }
        return ResponseEntity.ok()
            .eTag(current)
            .cacheControl(CacheControl.maxAge(Duration.ofSeconds(30)).cachePrivate())
            .body(view);                                                   // Jackson serializes the record
    }
}
```

## 7. The response path

Jackson writes JSON; `server.compression.enabled` (or the edge) applies gzip or Brotli; headers like `Cache-Control`, `ETag`, `Content-Type` and security headers (`Strict-Transport-Security`, `X-Content-Type-Options`) are added. The response flows back through the gateway and edge, which may cache it, and the browser parses it and updates the UI.

## Where the time goes (rough orders of magnitude)

| Hop | Typical | Tuning lever |
|---|---|---|
| DNS (uncached) | 10–100 ms | sensible TTLs, prefetch (`dns-prefetch`) |
| TCP + TLS cold | 1–3 RTT | keep-alive, HTTP/2 or 3, TLS resumption, edge termination |
| CORS preflight | 1 RTT | `Access-Control-Max-Age`, same-origin API path |
| Edge to origin | 1–50 ms | regional origins, pooled origin connections |
| Gateway processing | < 5 ms | cache JWKS, avoid synchronous introspection |
| Waiting for a worker / DB connection | 0 to seconds | pool sizing, back-pressure, short timeouts |
| Application + queries | 5–100 ms | indexes, avoid N+1, cache |
| Serialization of large payloads | ms to 100s of ms | pagination, field selection, compression |

## Production story

Users in Southeast Asia reported a slow dashboard while server-side p95 for the API was 40 ms. Browser timings told the real story: each page made 12 API calls to a different subdomain, each preceded by a CORS preflight, over a ~180 ms RTT link to a European origin, and the `Access-Control-Max-Age` header was missing. Fixes: route the API through the same domain via the CDN (no CORS, connection reuse over HTTP/2), terminate TLS at a nearby edge with pooled origin connections, and combine the calls into one aggregated endpoint. Page load dropped from about 4 s to under 1 s with no backend code change beyond the aggregation.

## Common follow-ups

- **Where do you terminate TLS?** At the edge/LB for performance and certificate management; re-encrypt or use mTLS inside if required by compliance or zero-trust.
- **How does the server know the real client IP?** From `X-Forwarded-For` / `Forwarded`, trusted only from known proxies (`server.forward-headers-strategy=native` or `framework`).
- **What changes with HTTP/2?** One connection carries many concurrent streams, so per-request connection cost disappears; domain sharding becomes counterproductive.
- **What if the DB is slow?** Timeouts at every hop must shrink as you go inward (client 10 s > gateway 8 s > service 5 s > DB statement 3 s) so outer layers don't retry work that inner layers are still doing.
- **How do you trace it?** W3C `traceparent` from the edge through gateway and services, exported via OpenTelemetry.

## Pitfalls

- Describing only the Spring part and skipping DNS, TLS and the edge.
- Forgetting that the browser enforces CORS and can add a whole round trip.
- Mismatched timeouts across layers, causing retry storms.
- Calling the API cross-region on every request instead of caching at the edge.
- Logging or trusting `X-Forwarded-For` from untrusted sources.
- Large unpaginated responses: serialization and transfer dominate latency.
