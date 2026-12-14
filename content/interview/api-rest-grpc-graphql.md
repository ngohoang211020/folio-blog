---
title: REST vs gRPC vs GraphQL — when would you use each?
topic: api
kind: concept
difficulty: medium
tags: [grpc, graphql, rest, protobuf, http2, api-design, bff]
order: 30
spokenAnswer: >-
  I see them as tools for different boundaries, not as competitors. REST with JSON is my default for public and partner
  APIs. Every language and tool speaks it. It works with HTTP caching, CDNs, and gateways. And you can debug it with
  curl. gRPC runs over HTTP 2 with Protobuf. So payloads are smaller, serialization is cheaper, and connections are
  multiplexed. The proto file gives a strict contract with generated clients, plus streaming in both directions. I use
  it between internal services where latency, throughput, and type safety matter. The costs are real, though. Browsers
  need gRPC-Web or a proxy. Payloads are not human readable. And long lived HTTP 2 connections need layer seven load
  balancing. GraphQL fits frontends that pull data from many services, like a mobile home screen. The client asks for
  exactly the fields it needs in one round trip. But it moves complexity to the server. N plus one queries in resolvers
  need batching with data loaders. You must limit query depth and cost, and authorize per field. And HTTP caching does
  not work out of the box. A setup I like is gRPC inside, REST for external partners, and a GraphQL or BFF layer for our
  own apps.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

- **REST**: built around resources, native to HTTP, universal, and cacheable. The default for **public and partner APIs** and simple CRUD.
- **gRPC**: contract-first RPC over **HTTP/2 + Protobuf**. It is fast, typed, and supports streaming. The default for **internal service-to-service** traffic at scale.
- **GraphQL**: the client writes queries over a typed graph. Best as an **aggregation layer for UIs** with many different data needs.

The real senior answer is about **who the consumer is**, **how the contract evolves**, and **what operational cost you accept**.

## How they differ under the hood

### REST

REST uses HTTP verbs, URLs, and status codes as the protocol. It sends JSON over HTTP/1.1 or HTTP/2. Caching (`Cache-Control`, `ETag`), proxies, CDNs, WAFs, and API gateways all understand it natively. The contract is optional (OpenAPI). So you need discipline to keep it accurate.

### gRPC

- **Protobuf** binary encoding: field numbers plus varints. It is usually several times smaller than the same data in JSON, and much cheaper to parse.
- **HTTP/2**: one long-lived TCP connection carries many streams at the same time (multiplexing). You also get header compression (HPACK) and flow control.
- There are four call types: unary, server streaming, client streaming, and bidirectional streaming.
- **Deadlines** pass along across hops. Cancellation passes along too.
- gRPC has its own status codes (`OK`, `NOT_FOUND`, `UNAVAILABLE`, `DEADLINE_EXCEEDED`, …). They all travel over HTTP 200 + trailers.

### GraphQL

- There is one endpoint (`POST /graphql`) and a **schema** (SDL) of types, queries, mutations, and subscriptions.
- The client sends a query that selects fields. The server walks the query tree and calls a **resolver** for each field.
- No over-fetching (you get only the requested fields). No under-fetching (nested data comes in one request).
- Errors come in an `errors` array, often with HTTP 200. So monitoring must look inside the body.

```mermaid
flowchart LR
  WEB[Web app] --> GQL["GraphQL BFF (Spring for GraphQL)"]
  MOB[Mobile app] --> GQL
  PARTNER[Partners] --> GW["API gateway: REST + OpenAPI"]
  GQL -->|gRPC| ORD[Order service]
  GQL -->|gRPC| CAT[Catalog service]
  GW -->|gRPC| ORD
  ORD -->|gRPC| PAY[Payment service]
  CAT -->|gRPC| INV[Inventory service]
```

## Comparison

| | REST | gRPC | GraphQL |
|---|---|---|---|
| Transport | HTTP/1.1 or 2 | HTTP/2 (HTTP/3 emerging) | HTTP (usually POST), WebSocket for subscriptions |
| Payload | JSON (text) | Protobuf (binary) | JSON |
| Contract | OpenAPI, optional | `.proto`, required, codegen | SDL schema, required, introspection |
| Typing | weak unless generated | strong | strong |
| Performance | good | best for service-to-service | depends on resolvers and batching |
| Streaming | SSE / WebSocket added on top | native, bidirectional | subscriptions |
| HTTP caching | native | none | none by default (persisted queries + GET help) |
| Browser support | native | gRPC-Web through a proxy (Envoy) or Connect | native |
| Debuggability | curl, browser | grpcurl, reflection | GraphiQL, introspection |
| Evolution | add fields, versions | field numbers, never reused; reserved | add fields, `@deprecated`, no versions |
| Best for | public APIs, CRUD, webhooks | internal RPC, low latency, many languages | UI aggregation, many client shapes |

## Java examples

### gRPC service (grpc-java, Spring Boot)

```protobuf
syntax = "proto3";
package orders.v1;

service OrderService {
  rpc GetOrder (GetOrderRequest) returns (Order);
  rpc WatchOrders (WatchRequest) returns (stream OrderEvent);   // server streaming
}
message GetOrderRequest { string order_id = 1; }
message Order {
  string id = 1;
  string status = 2;
  int64 total_minor = 3;
  reserved 4;                       // removed field: number can never be reused
  string currency = 5;
}
```

```java
@GrpcService   // e.g. Spring gRPC or a community starter
class OrderGrpcService extends OrderServiceGrpc.OrderServiceImplBase {
    private final OrderRepository repo;
    OrderGrpcService(OrderRepository repo) { this.repo = repo; }

    @Override
    public void getOrder(GetOrderRequest req, StreamObserver<Order> out) {
        repo.findById(req.getOrderId()).ifPresentOrElse(o -> {
            out.onNext(Order.newBuilder().setId(o.id()).setStatus(o.status().name())
                            .setTotalMinor(o.totalMinor()).setCurrency(o.currency()).build());
            out.onCompleted();
        }, () -> out.onError(Status.NOT_FOUND.withDescription("order not found").asRuntimeException()));
    }
}

// Client: ALWAYS set a deadline, otherwise a hung server blocks forever
Order o = OrderServiceGrpc.newBlockingStub(channel)
        .withDeadlineAfter(300, TimeUnit.MILLISECONDS)
        .getOrder(GetOrderRequest.newBuilder().setOrderId("o_981").build());
```

### GraphQL with batching (Spring for GraphQL)

```graphql
type Query { orders(first: Int = 20, after: String): OrderConnection! }
type Order { id: ID!  status: String!  customer: Customer!  items: [Item!]! }
```

```java
@Controller
class OrderGraphQlController {
    private final OrderClient orders; private final CustomerClient customers;
    OrderGraphQlController(OrderClient o, CustomerClient c) { this.orders = o; this.customers = c; }

    @QueryMapping
    OrderConnection orders(@Argument int first, @Argument String after) {
        return orders.page(Math.min(first, 100), after);        // cap page size
    }

    // Without batching: 1 query for 20 orders + 20 calls for customers (N+1).
    // @BatchMapping collects all parents and resolves them in one call (DataLoader under the hood).
    @BatchMapping
    Map<Order, Customer> customer(List<Order> orderList) {
        var ids = orderList.stream().map(Order::customerId).distinct().toList();
        var byId = customers.findAllByIds(ids);                 // one round trip
        return orderList.stream().collect(Collectors.toMap(o -> o, o -> byId.get(o.customerId())));
    }
}
```

## Deep dives

### gRPC load balancing gotcha

HTTP/2 keeps one connection open and sends all calls over it. An L4 load balancer (for example, a classic Kubernetes `Service` through kube-proxy) balances **connections**, not requests. So one client pod may send all its traffic to one server pod. The fix is one of these: client-side load balancing (gRPC's `round_robin` with the DNS of a headless service), an L7 proxy (Envoy, Linkerd, Istio), or an L7 cloud load balancer that understands HTTP/2.

### GraphQL security and cost

A single query like `{ users { friends { friends { friends { posts } } } } }` can explode in size. Here are your defenses. Set a max depth. Use query cost analysis (give each field a cost, and reject queries over a budget). Add timeouts and pagination limits on every list. Use **persisted queries**: only pre-registered queries are allowed in production, and this also makes GET caching possible. Turn off public introspection if your threat model needs it. And do **field-level authorization** in resolvers, not just at the endpoint.

### Evolution

- REST: make additive changes. Put a version in the path or a header for breaking ones.
- gRPC/Protobuf: add fields with new numbers. Never change a field's type or number. Mark removed fields as `reserved`. Parsers keep unknown fields. For breaking changes, version the package (`orders.v1` to `orders.v2`). Tools like `buf breaking` catch violations in CI.
- GraphQL: by convention, there are no versions. Add fields, mark old ones with `@deprecated(reason:)`, and track usage per field before you remove anything.

## Production story

A team exposed internal microservices to the mobile app through REST. The home screen needed 11 calls. On 3G-like networks, the page took 4+ seconds to load. They added a GraphQL BFF. Now there was one query, and the server fanned out over gRPC inside the data center. Payload size dropped by about 70%, and home screen p95 latency was cut in half. Then a new screen caused an N+1 explosion (one catalog call per item), and catalog load tripled. `@BatchMapping` plus per-request caching fixed it. The lesson: GraphQL doesn't remove backend cost. It moves it. So you must instrument your resolvers.

## Decision guide

| Situation | Pick |
|---|---|
| Public API, third-party developers, webhooks | REST + OpenAPI |
| Internal, high-QPS, latency-sensitive services in many languages | gRPC |
| Real-time streams between services | gRPC streaming (or Kafka if it can be decoupled and async) |
| Many UIs with different data shapes, aggregation over many services | GraphQL BFF |
| Simple CRUD for one frontend | REST (or a thin BFF) |
| You need CDN/HTTP caching | REST |

## Common follow-ups

- **"Is gRPC always faster?"** For small payloads at high QPS, usually yes. For large JSON documents with compression, the gap gets smaller. Measure it.
- **"Can you use gRPC from browsers?"** Yes, through gRPC-Web with a proxy, or with the Connect protocol. But you don't get bidirectional streaming in browsers that way.
- **"Do GraphQL and REST coexist?"** Yes, often. GraphQL serves your own UIs, and REST serves partners.
- **"How do errors map?"** gRPC uses status codes plus rich error details. GraphQL returns partial data plus an `errors` array. REST uses HTTP status + Problem Details.

## Pitfalls

- gRPC calls with no deadlines, which cause hangs that cascade.
- Relying on L4 load balancing for gRPC and ending up with one hot pod.
- Reusing Protobuf field numbers after you delete a field.
- GraphQL with no depth or cost limits, or with no DataLoader batching.
- Monitoring GraphQL by HTTP status only (everything is 200).
- Choosing gRPC for a public API that your customers can't easily call.
