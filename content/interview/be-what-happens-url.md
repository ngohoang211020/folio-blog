---
title: What happens end-to-end when a user calls your API from the browser?
topic: backend
kind: concept
difficulty: easy
tags: [http, dns, tls, networking, cdn, load-balancer, spring-mvc, tomcat, latency]
order: 10
spokenAnswer: >-
  I would walk through it hop by hop, and point out where latency and failures hide. First, the browser needs an IP.
  It checks its own DNS cache, then the OS cache, then a recursive resolver. That resolver may go to the authoritative
  servers. Often a geo DNS answer points to the nearest CDN or load balancer edge. Then the browser connects. With HTTP
  one point one or two, that is a TCP handshake plus a TLS one point three handshake. That is about two round trips
  before the first byte of the request. With HTTP three over QUIC, it is roughly one. Keep alive or session resumption
  removes most of that on later calls. If the call is cross origin with a JSON body or custom headers, the browser
  first sends a CORS preflight. At the edge, a CDN or WAF may answer from cache or block the request. Then an L7 load
  balancer or API gateway terminates TLS, checks auth and rate limits, and routes to a healthy pod. Inside Spring Boot,
  Tomcat accepts the connection. A worker or virtual thread runs the servlet filter chain for security, tracing and
  CORS. The DispatcherServlet picks the controller, and Jackson binds the body. The service runs. It borrows a
  connection from Hikari to query Postgres, or it hits Redis. The response is serialized, compressed, and goes back the
  same way. Every hop is a place to add caching, timeouts and observability.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The request crosses about seven layers: **DNS → connection (TCP+TLS or QUIC) → edge (CDN/WAF) → load balancer / API gateway → application server → application code → data stores**. Then the response goes back along the same path. A strong answer names each hop. It says what the hop does, what it roughly costs, and what you would tune or monitor there. Interviewers use this question to see if you understand the whole system, not just your controller.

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

- The lookup order is: browser cache → OS resolver cache (and `/etc/hosts`) → recursive resolver (ISP, corporate, or 1.1.1.1/8.8.8.8, maybe over DoH) → root → TLD (`.com`) → the domain's authoritative servers.
- Each answer comes with a **TTL**. Low TTLs (30–60 s) allow fast failover, but cause more lookups. High TTLs are cheap, but changes take longer to spread.
- Large sites return **geo-aware or anycast** addresses. So the user reaches the nearest edge.
- Browsers ask for A and AAAA records and race IPv4 and IPv6 connections (Happy Eyeballs). Newer setups also publish **HTTPS/SVCB** records. Then the browser learns about HTTP/3 support before it connects.
- Cost: 0 ms when cached, tens of ms when not, and sometimes hundreds.

## 2. Connection setup

| Protocol | Transport | Handshake before first request byte (new connection) | Notes |
|---|---|---|---|
| HTTP/1.1 + TLS 1.2 | TCP | ~3 RTT (TCP 1 + TLS 2) | one request at a time per connection |
| HTTP/2 + TLS 1.3 | TCP | ~2 RTT (TCP 1 + TLS 1) | multiplexed streams, HPACK headers, but TCP head-of-line blocking |
| HTTP/3 | QUIC over UDP | ~1 RTT (transport and TLS combined) | no TCP HOL blocking, connection moves across networks |
| Resumed TLS 1.3 / QUIC with 0-RTT | | 0 RTT for early data | early data can be replayed, so use it only for idempotent requests |

TLS checks the server certificate chain against trusted roots. It checks the hostname (SNI tells the server which cert to show). And it agrees on keys with ephemeral (EC)DHE, which gives forward secrecy. **ALPN** picks `h2` or `http/1.1` inside the handshake. **HSTS** makes the browser go straight to HTTPS.

On a mobile link with 100 ms RTT, a cold connection can cost 200–300 ms before your server sees anything. That is why keep-alive, connection reuse and TLS termination close to users matter so much.

## 3. Browser-side rules: CORS and cookies

Say the SPA on `app.example.com` calls `api.example.com`. That call is cross-origin. A "non-simple" request (JSON `Content-Type`, an `Authorization` header, `PUT`/`DELETE`) triggers a **preflight** `OPTIONS` request. The real request goes out only if the response allows the origin, method and headers. `Access-Control-Max-Age` caches the preflight. Cookies are sent only as the `SameSite`, `Secure` and `credentials` settings allow. The browser enforces CORS, not the server. curl ignores it.

## 4. Edge: CDN and WAF

- Static assets and cacheable GETs are served from the edge (`Cache-Control: public, max-age`, `ETag`, `stale-while-revalidate`).
- The WAF and bot protection block bad payloads. DDoS traffic is absorbed here too.
- The edge keeps **warm, pooled connections** to your origin. So even uncached API calls benefit, because the user's expensive handshake ends at a nearby point.

## 5. Load balancer / API gateway

- An **L4** balancer forwards TCP/UDP flows. An **L7** balancer (ALB, Envoy, NGINX, an ingress controller, or a gateway like Spring Cloud Gateway or Kong) understands HTTP. It can do path routing, header-based canaries, retries and timeouts.
- It usually **terminates TLS**. It encrypts again toward the backend if you use mTLS or a service mesh.
- It handles cross-cutting concerns: JWT validation or token introspection, rate limiting, request size limits, and adding `X-Forwarded-For` / `X-Forwarded-Proto` / `traceparent` headers.
- Health checks decide which pods can get traffic. In Kubernetes, the Service's endpoints follow the readiness probes.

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

- **Tomcat (NIO connector)**: an acceptor thread accepts sockets. It takes up to `server.tomcat.max-connections` (default 8192), plus an OS backlog `accept-count` of 100. A poller finds sockets that are ready to read. A worker thread (default max 200, `server.tomcat.threads.max`) handles the request. With `spring.threads.virtual.enabled=true`, each request runs on a virtual thread instead.
- **Filter chain**: observability (Micrometer tracing creates a span from `traceparent`), `FilterChainProxy` for Spring Security (authentication, CSRF, authorization), CORS, and request logging.
- **DispatcherServlet**: `HandlerMapping` matches `GET /orders/{id}`, and `HandlerAdapter` calls it. Argument resolvers bind path variables and use `HttpMessageConverter`s (Jackson) for bodies. `@Valid` runs Bean Validation. Exceptions go to `@ControllerAdvice` / `ProblemDetail`.
- **Business logic and data**: a transaction starts, and a connection is borrowed from **HikariCP**. Postgres parses, plans and runs the query using indexes and `shared_buffers` (or it reads from disk). Rows map to entities or records. A cache-aside lookup in Redis may skip the DB completely.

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

Jackson writes the JSON. `server.compression.enabled` (or the edge) applies gzip or Brotli. Headers are added, like `Cache-Control`, `ETag`, `Content-Type`, and security headers (`Strict-Transport-Security`, `X-Content-Type-Options`). The response flows back through the gateway and the edge, which may cache it. The browser parses it and updates the UI.

## Where the time goes (rough orders of magnitude)

| Hop | Typical | Tuning lever |
|---|---|---|
| DNS (uncached) | 10–100 ms | sensible TTLs, prefetch (`dns-prefetch`) |
| TCP + TLS cold | 1–3 RTT | keep-alive, HTTP/2 or 3, TLS resumption, edge termination |
| CORS preflight | 1 RTT | `Access-Control-Max-Age`, API on the same origin path |
| Edge to origin | 1–50 ms | regional origins, pooled origin connections |
| Gateway processing | < 5 ms | cache JWKS, avoid synchronous introspection |
| Waiting for a worker / DB connection | 0 to seconds | pool sizing, back-pressure, short timeouts |
| Application + queries | 5–100 ms | indexes, avoid N+1, cache |
| Serialization of large payloads | ms to 100s of ms | pagination, field selection, compression |

## Production story

Users in Southeast Asia said the dashboard was slow. But the server-side p95 for the API was 40 ms. Browser timings showed the real story. Each page made 12 API calls to a different subdomain. Each call had a CORS preflight first. They all went over a ~180 ms RTT link to a European origin. And the `Access-Control-Max-Age` header was missing. The fixes had three parts. They routed the API through the same domain via the CDN (no CORS, and connection reuse over HTTP/2). They terminated TLS at a nearby edge with pooled origin connections. And they combined the calls into one aggregated endpoint. Page load dropped from about 4 s to under 1 s. The only backend code change was the aggregation.

## Common follow-ups

- **Where do you terminate TLS?** At the edge or LB, for performance and certificate management. Encrypt again or use mTLS inside if compliance or zero-trust requires it.
- **How does the server know the real client IP?** From `X-Forwarded-For` / `Forwarded`. Trust it only from known proxies (`server.forward-headers-strategy=native` or `framework`).
- **What changes with HTTP/2?** One connection carries many streams at once. So the cost of a connection per request goes away, and domain sharding starts to hurt instead of help.
- **What if the DB is slow?** Timeouts must get shorter at each hop as you go inward (client 10 s > gateway 8 s > service 5 s > DB statement 3 s). Then outer layers do not retry work that inner layers are still doing.
- **How do you trace it?** Pass W3C `traceparent` from the edge through the gateway and services, and export it with OpenTelemetry.

## Pitfalls

- Describing only the Spring part and skipping DNS, TLS and the edge.
- Forgetting that the browser enforces CORS, which can add a whole round trip.
- Timeouts that do not match across layers. They cause retry storms.
- Calling the API across regions on every request instead of caching at the edge.
- Logging or trusting `X-Forwarded-For` from untrusted sources.
- Large unpaginated responses. Serialization and transfer then take most of the latency.
