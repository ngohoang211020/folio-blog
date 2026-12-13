---
title: REST vs gRPC vs GraphQL — when would you use each?
topic: api
kind: concept
difficulty: medium
tags: [grpc, graphql, rest]
order: 30
spokenAnswer: >-
  REST over JSON is my default for public and partner APIs: universal tooling, cacheable with HTTP, easy to debug. gRPC
  uses HTTP 2 and Protobuf, so it's compact and fast with strong contracts and code generation, plus streaming; I use it
  for internal service-to-service calls with high throughput or low latency, but browsers need a proxy and it's harder to
  inspect. GraphQL lets clients ask for exactly the fields they need from one endpoint, which is great for frontends that
  aggregate many backend resources, like a mobile app, but it moves complexity to the server: N plus one in resolvers,
  which needs data loaders, query cost limits for security, and HTTP caching doesn't work out of the box. A common setup
  is gRPC inside, REST outside, and a GraphQL or BFF layer for the frontend.
createdAt: 2026-12-13T00:00:00.000Z
---

| | REST | gRPC | GraphQL |
|---|---|---|---|
| Transport/format | HTTP/1.1+, JSON | HTTP/2, Protobuf | HTTP, JSON |
| Contract | OpenAPI (optional) | `.proto` (required, codegen) | schema (SDL) |
| Performance | good | best (binary, multiplexing) | depends on resolvers |
| Streaming | SSE/WebSocket | bi-directional built-in | subscriptions |
| Caching | HTTP caching | custom | custom (persisted queries) |
| Browser | native | needs gRPC-Web proxy | native |
| Best for | public APIs, CRUD | internal microservices | frontend aggregation / BFF |

**GraphQL pitfalls:** N+1 → `DataLoader` / `@BatchMapping` in Spring for GraphQL; depth & cost limits; authorization per field.

**gRPC pitfalls:** deadlines must be set on every call; load balancing needs L7 (long-lived HTTP/2 connections defeat L4 LB); backward compatibility via field numbers (never reuse them).
