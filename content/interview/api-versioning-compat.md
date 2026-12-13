---
title: How do you evolve an API without breaking existing clients?
topic: api
kind: concept
difficulty: medium
tags: [versioning, backward-compatibility, contracts, pact, schema-registry, deprecation]
order: 40
spokenAnswer: >-
  My main rule is that the API should almost never need a new version, because I only make additive, backward
  compatible changes. Adding an optional request field, a new response field or a new endpoint is safe. Removing or
  renaming a field, changing its type or meaning, making an optional field required, or tightening validation is
  breaking. Clients must be tolerant readers that ignore unknown fields, so in Jackson I make sure fail on unknown
  properties is off, and I tell clients to expect new enum values. When a breaking change is truly unavoidable, I ship
  a v2 side by side, either in the path or via a header or media type, keep v1 working, and announce deprecation with
  the Deprecation and Sunset headers and a changelog. I measure who still calls v1 per API key and contact them before
  removal. For internal services I enforce compatibility automatically: consumer-driven contract tests with Pact or
  Spring Cloud Contract, and an OpenAPI diff in the pull request that fails on breaking changes. The same discipline
  applies to events, with Avro or Protobuf in a schema registry set to backward compatibility. And for database
  changes behind the API, I use expand and contract migrations so old and new code can run at the same time.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

APIs are forever: once a client depends on a behaviour, changing it breaks someone. The strategy is **evolve additively** (so versions are rare), make **clients tolerant readers**, **detect breaking changes automatically** (OpenAPI diff, contract tests, schema registry), and when a break is unavoidable, run **versions side by side** with a **measured deprecation and sunset process**. The same rules apply to REST, gRPC and event schemas.

## What counts as breaking

| Safe (additive) | Breaking |
|---|---|
| new optional request field with a sensible default | new **required** request field |
| new response field | removing or renaming a field |
| new endpoint, new HTTP method on a resource | changing a field's type (`int` → `string`, number → object) |
| new optional query parameter | changing semantics (amount in cents → euros) |
| relaxing validation (longer max length) | tightening validation (new regex, smaller max) |
| new enum value **if** clients tolerate unknowns | changing default values or sort order clients rely on |
| new error `type` for a new situation | changing status codes for existing situations |
| performance improvements | changing pagination style, auth scheme, or URL structure |

Hyrum's Law: with enough users, every observable behaviour (field order, error message text, timing) will be depended on by somebody. Document what is contract and what isn't.

## Making clients tolerant

```java
// Spring Boot's auto-configured ObjectMapper already disables FAIL_ON_UNKNOWN_PROPERTIES.
// If you build your own mapper, set it explicitly:
ObjectMapper mapper = JsonMapper.builder()
        .disable(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES)     // ignore new fields
        .enable(DeserializationFeature.READ_UNKNOWN_ENUM_VALUES_USING_DEFAULT_VALUE)
        .build();

enum PaymentStatus {
    PENDING, SUCCEEDED, FAILED,
    @JsonEnumDefaultValue UNKNOWN          // new server-side values map here instead of crashing
}

// Exhaustive switches on server enums are a trap for clients: always handle the unknown case
String label = switch (status) {
    case PENDING -> "Processing";
    case SUCCEEDED -> "Paid";
    case FAILED -> "Failed";
    case UNKNOWN -> "Check later";
};
```

Server side, be **liberal in what you accept** within reason: ignore unknown request fields (or reject them consistently, but decide once).

## Versioning strategies

| Strategy | Example | Pros | Cons |
|---|---|---|---|
| URI path | `/v2/orders` | explicit, easy routing and caching, visible in logs | "version the whole API" granularity |
| Header | `Api-Version: 2026-12-01` | clean URLs, date-based (Stripe-style) pinning per account | less visible, needs gateway support |
| Media type | `Accept: application/vnd.acme.order.v2+json` | per-resource versions, purist REST | awkward tooling |
| Query param | `?version=2` | easy | pollutes caching, easy to forget |

Most teams use **path major versions** for public APIs. Stripe-style **date-based versions** pin each account to the version at signup and apply transformations per version on the server; powerful, but requires a version-transformation layer.

Spring Framework 7 / Spring Boot 4 add first-class API versioning support (e.g. a `version` attribute on mapping annotations with configurable resolution from path, header, or media type). On Spring Boot 3.x, version via path prefixes or separate controllers.

## The breaking-change process

```mermaid
flowchart LR
  A["Design v2 + migration guide"] --> B["Ship v2 alongside v1"]
  B --> C["Mark v1 deprecated: Deprecation + Sunset headers, docs, changelog"]
  C --> D["Measure v1 usage per client/API key"]
  D --> E{"Usage near zero?"}
  E -- no --> F["Contact remaining clients, offer help"]
  F --> D
  E -- yes --> G["Brownouts: scheduled short v1 outages"]
  G --> H["Remove v1 after sunset date"]
```

```http
HTTP/1.1 200 OK
Deprecation: @1767225600            # RFC 9745: deprecated since this date (Unix timestamp)
Sunset: Wed, 30 Jun 2027 00:00:00 GMT   # RFC 8594
Link: <https://docs.acme.com/migrate-v2>; rel="deprecation"
```

**Brownouts** (turning v1 off for 10 minutes, then an hour, announced in advance) flush out forgotten integrations before the final removal.

Implementation tip: keep one domain model and **adapt at the edge**. `v1` and `v2` controllers map to the same service using different DTOs and mappers. Never fork the business logic.

```java
@RestController @RequestMapping("/v1/orders")
class OrderV1Controller {
    private final OrderService svc;
    OrderV1Controller(OrderService svc) { this.svc = svc; }
    @GetMapping("/{id}")
    OrderV1 get(@PathVariable String id, HttpServletResponse res) {
        res.setHeader("Sunset", "Wed, 30 Jun 2027 00:00:00 GMT");
        return OrderV1.from(svc.get(id));    // v1: total as decimal euros
    }
}
@RestController @RequestMapping("/v2/orders")
class OrderV2Controller {
    private final OrderService svc;
    OrderV2Controller(OrderService svc) { this.svc = svc; }
    @GetMapping("/{id}")
    OrderV2 get(@PathVariable String id) {
        return OrderV2.from(svc.get(id));    // v2: total as { amountMinor, currency }
    }
}
```

## Automated guardrails

| Guardrail | What it catches |
|---|---|
| `oasdiff breaking` on the OpenAPI spec in CI | removed fields, new required params, type changes |
| Consumer-driven contracts (Pact, Spring Cloud Contract) | changes that break how real consumers use the API, even if the spec looks fine |
| `buf breaking` for Protobuf | reused field numbers, type changes, removed fields |
| Schema Registry (Confluent/Apicurio) with `BACKWARD` / `FULL` compatibility | incompatible Avro/Protobuf/JSON Schema event changes |
| Per-client usage metrics at the gateway | who still calls deprecated endpoints or fields |

### Consumer-driven contracts in one picture

```mermaid
sequenceDiagram
  participant Cons as Consumer CI
  participant Broker as Pact Broker
  participant Prov as Provider CI
  Cons->>Cons: tests generate pact (expected requests/responses)
  Cons->>Broker: publish pact for version abc
  Prov->>Broker: fetch pacts of all consumers in prod
  Prov->>Prov: replay against real provider
  Prov->>Broker: publish verification result
  Prov->>Broker: can-i-deploy?
  Broker-->>Prov: no, breaks mobile-app 4.2
```

## Events and schemas

For Kafka, schema compatibility modes matter:
- **BACKWARD** (Confluent default): new schema can read data written with the previous schema, so upgrade **consumers first**. Allowed: delete fields, add fields **with defaults**.
- **FORWARD**: old schema can read new data, so upgrade **producers first**.
- **FULL**: both directions; safest for long-retention topics read by many teams.

Event payloads live for a long time (replays, compacted topics), so be even stricter than with HTTP.

## Database: expand and contract

Renaming a column behind a live API with rolling deploys requires: (1) **expand**: add the new column, write both, (2) backfill, (3) switch reads to the new column, (4) **contract**: stop writing the old one and drop it in a later release. Each step is compatible with the code version before and after it.

## Production story

A team renamed `customerName` to `fullName` in a "minor" release because the OpenAPI spec was generated from code and no one diffed it. A partner's nightly import silently produced invoices with empty names for three days. Afterwards: `oasdiff` became a required PR check, the old field was restored and marked deprecated (both fields returned for six months), and gateway metrics tracked which API keys still read responses from the deprecated endpoint version. The actual removal happened after two announced brownouts with zero incidents.

## Common follow-ups

- **"How many versions do you support at once?"** Ideally two majors: current and deprecated. More multiplies testing cost.
- **"Is adding an enum value breaking?"** Technically additive, practically breaking for strict clients. Document tolerance up front and test it with contract tests.
- **"What about mobile apps you can't force-update?"** Support old versions longer, use minimum-version checks with a forced-update screen as a last resort.
- **"gRPC versioning?"** Package names (`orders.v1`), field numbers never reused, `reserved` for removed fields.

## Pitfalls

- Generating the spec from code without reviewing diffs.
- Shipping v2 by copy-pasting service logic, which then drifts.
- Deprecating without measuring usage, then breaking a big customer at sunset.
- Tightening validation silently ("just a bug fix") and rejecting previously valid requests.
- Changing event schemas without a registry or compatibility checks.
