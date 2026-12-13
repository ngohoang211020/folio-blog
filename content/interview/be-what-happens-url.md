---
title: What happens end-to-end when a user calls your API from the browser?
topic: backend
kind: concept
difficulty: easy
tags: [http, dns, tls, networking]
order: 10
spokenAnswer: >-
  The browser resolves the domain through DNS, usually hitting caches first, and gets the address of a CDN or load
  balancer. It opens a TCP connection, or QUIC for HTTP 3, and does a TLS handshake to verify the certificate and agree on
  keys. The request goes to the CDN or edge, then an L7 load balancer or API gateway that terminates TLS, applies rate
  limits and auth, and routes to a healthy instance of the service. In the Spring app, Tomcat takes a thread or virtual
  thread, the filter chain runs security and tracing, the DispatcherServlet maps to a controller, the service runs business
  logic and calls the database through a connection pool, and the response is serialized to JSON and goes back the same
  path, possibly cached. Each hop is a place to add latency, so I'd point out keep-alive, connection pooling and caching.
createdAt: 2026-12-13T00:00:00.000Z
---

1. **DNS**: browser → OS → resolver cache → authoritative (often geo-DNS to nearest edge).
2. **Connection**: TCP 3-way handshake (or QUIC), **TLS 1.3** (1-RTT, 0-RTT resumption).
3. **Edge**: CDN (static/cached), WAF.
4. **Load balancer / API gateway**: TLS termination, auth, rate limit, routing, retries.
5. **Service**: Tomcat connector → filter chain (security, tracing, CORS) → `DispatcherServlet` → controller → service → repository.
6. **Data**: HikariCP connection → DB (index lookup, buffer cache) / Redis cache.
7. **Response**: Jackson serialization, compression (gzip/br), `Cache-Control`/`ETag`.

## Where latency hides
DNS TTLs · cold TLS handshakes (keep-alive, HTTP/2) · pool waits (DB, HTTP clients) · N+1 queries · serialization of huge payloads · cross-region hops.
