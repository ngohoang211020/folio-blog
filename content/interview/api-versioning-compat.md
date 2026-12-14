---
title: How do you evolve an API without breaking existing clients?
topic: api
kind: concept
difficulty: medium
tags: [versioning, backward-compatibility, contracts, pact, schema-registry, deprecation]
order: 40
spokenAnswer: >-
  My main rule is that the API should almost never need a new version. That works because I only make additive,
  backward compatible changes. Adding an optional request field, a new response field, or a new endpoint is safe.
  Removing or renaming a field, changing its type or meaning, making an optional field required, or tightening
  validation is breaking. Clients must be tolerant readers that ignore unknown fields. So in Jackson, I make sure fail
  on unknown properties is off. And I tell clients to expect new enum values. When a breaking change truly cannot be
  avoided, I ship a v2 side by side. That can be in the path, or through a header or media type. I keep v1 working. I
  announce the deprecation with the Deprecation and Sunset headers and a changelog. I measure who still calls v1 per
  API key, and I contact them before removal. For internal services, I enforce compatibility automatically. I use
  consumer driven contract tests with Pact or Spring Cloud Contract. And an OpenAPI diff in the pull request fails on
  breaking changes. The same discipline applies to events, with Avro or Protobuf in a schema registry set to backward
  compatibility. And for database changes behind the API, I use expand and contract migrations. That way old and new
  code can run at the same time.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

APIs are forever. Once a client depends on a behavior, changing it breaks someone. So here's the strategy. **Evolve by adding**, so you rarely need versions. Make **clients tolerant readers**. **Catch breaking changes automatically** (OpenAPI diff, contract tests, schema registry). When a break can't be avoided, run **versions side by side** with a **measured deprecation and sunset process**. The same rules apply to REST, gRPC, and event schemas.

## What counts as breaking

| Safe (additive) | Breaking |
|---|---|
| a new optional request field with a sensible default | a new **required** request field |
| a new response field | removing or renaming a field |
| a new endpoint, a new HTTP method on a resource | changing a field's type (`int` to `string`, number to object) |
| a new optional query parameter | changing meaning (amount in cents becomes euros) |
| relaxing validation (longer max length) | tightening validation (new regex, smaller max) |
| a new enum value, **if** clients tolerate unknowns | changing default values or a sort order that clients rely on |
| a new error `type` for a new situation | changing status codes for existing situations |
| performance improvements | changing pagination style, auth scheme, or URL structure |

Remember Hyrum's Law. With enough users, somebody will depend on every behavior they can observe (field order, error message text, timing). So write down what is contract and what isn't.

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

On the server side, be **liberal in what you accept**, within reason. Ignore unknown request fields. (Or reject them every time. Just decide once.)

## Versioning strategies

| Strategy | Example | Pros | Cons |
|---|---|---|---|
| URI path | `/v2/orders` | clear, easy routing and caching, shows up in logs | you version the whole API at once |
| Header | `Api-Version: 2026-12-01` | clean URLs, date-based pinning per account (Stripe-style) | less visible, needs gateway support |
| Media type | `Accept: application/vnd.acme.order.v2+json` | versions per resource, purist REST | awkward tooling |
| Query param | `?version=2` | easy | messes up caching, easy to forget |

Most teams use **major versions in the path** for public APIs. Stripe-style **date-based versions** pin each account to the version from when it signed up. The server then applies transformations per version. That's powerful, but you need a version-transformation layer.

Spring Framework 7 and Spring Boot 4 add first-class support for API versioning. For example, mapping annotations get a `version` attribute, and you can configure whether it comes from the path, a header, or the media type. On Spring Boot 3.x, version with path prefixes or separate controllers.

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

**Brownouts** mean turning v1 off for 10 minutes, then for an hour, with notice in advance. They flush out forgotten integrations before the final removal.

An implementation tip: keep one domain model and **adapt at the edge**. The `v1` and `v2` controllers map to the same service, with different DTOs and mappers. Never fork the business logic.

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
| Consumer-driven contracts (Pact, Spring Cloud Contract) | changes that break how real consumers use the API, even when the spec looks fine |
| `buf breaking` for Protobuf | reused field numbers, type changes, removed fields |
| Schema Registry (Confluent/Apicurio) with `BACKWARD` / `FULL` compatibility | event changes in Avro/Protobuf/JSON Schema that are not compatible |
| Usage metrics per client at the gateway | who still calls deprecated endpoints or fields |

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
- **BACKWARD** (the Confluent default): the new schema can read data written with the previous schema. So you upgrade **consumers first**. You may delete fields, and add fields **with defaults**.
- **FORWARD**: the old schema can read new data. So you upgrade **producers first**.
- **FULL**: both directions. This is the safest choice for long-retention topics that many teams read.

Event payloads live for a long time (replays, compacted topics). So be even stricter than with HTTP.

## Database: expand and contract

Say you rename a column behind a live API with rolling deploys. You need four steps. (1) **Expand**: add the new column and write to both. (2) Backfill. (3) Switch reads to the new column. (4) **Contract**: stop writing the old one, and drop it in a later release. Each step works with the code version before it and after it.

## Production story

A team renamed `customerName` to `fullName` in a "minor" release. The OpenAPI spec was generated from code, and no one diffed it. A partner's nightly import silently produced invoices with empty names for three days. Several things changed afterwards. `oasdiff` became a required PR check. The old field came back, marked as deprecated, and both fields were returned for six months. Gateway metrics tracked which API keys still read responses from the deprecated endpoint version. The real removal happened after two announced brownouts, with zero incidents.

## Common follow-ups

- **"How many versions do you support at once?"** Ideally two majors: the current one and the deprecated one. More than that multiplies testing cost.
- **"Is adding an enum value breaking?"** On paper it's additive. In practice it breaks strict clients. Document that clients must tolerate it up front, and test it with contract tests.
- **"What about mobile apps you can't force-update?"** Support old versions longer. As a last resort, use minimum-version checks with a forced-update screen.
- **"gRPC versioning?"** Package names (`orders.v1`), field numbers that are never reused, and `reserved` for removed fields.

## Pitfalls

- Generating the spec from code without reviewing the diffs.
- Shipping v2 by copy-pasting service logic, which then drifts apart.
- Deprecating without measuring usage, then breaking a big customer at sunset.
- Quietly tightening validation ("just a bug fix") and rejecting requests that used to be valid.
- Changing event schemas with no registry or compatibility checks.
