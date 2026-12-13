---
title: "Zero-Downtime Schema & API Evolution: rename a required field in an event/REST payload used by 15 downstream services you don't control."
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, expand-contract, versioning, schema-registry, avro, openapi, deprecation, tolerant-reader]
order: 110
spokenAnswer: >-
  I never rename in place, because a rename is a remove plus an add, and the remove breaks every consumer at once. I use
  expand and contract, also called parallel change. In the expand phase I add the new field and keep populating the old
  one with the same value, so every existing consumer keeps working and new code can switch. That change is backward
  compatible, and I prove it in CI, with the schema registry's compatibility check for Avro or Protobuf events and an
  OpenAPI diff for REST. Then the migrate phase. I mark the old field deprecated in the schema, announce a timeline, send
  Deprecation and Sunset headers on REST, and, most importantly, find out who still reads it. For REST I can log which
  clients still request or depend on it, for events I can't see reads, so I rely on consumer-driven contracts, a
  consumer registry, or simply asking each team to confirm. Only when usage is zero do I contract: stop writing the old
  field and remove it from the schema. For events there's a twist, because old messages in the topic still contain the
  old field and consumers may replay them, so readers need to handle both for the retention period, or I publish a v2
  topic alongside v1. If I can't identify consumers at all, I keep both fields much longer, or run a v2 API in parallel.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Fifteen consumers you don't control means you can't coordinate a deploy, so every change must be **backward compatible at every moment**. A rename is not backward compatible, so you decompose it: **expand** (add the new field, write both), **migrate** (consumers move at their own pace while you measure usage), **contract** (remove the old field once nobody depends on it). Tooling enforces compatibility (schema registry, OpenAPI diff, contract tests); communication and telemetry tell you when it's safe to contract. Events need extra care because the log retains old messages.

## Why a rename is a breaking change

| Consumer behaviour | What happens after a hard rename `customerId` to `buyerId` |
|---|---|
| Strict deserialiser (unknown field fails) | Fails on `buyerId` |
| Required field validation | Fails: `customerId` missing |
| Tolerant reader | Reads `null` for `customerId`, silently wrong business logic |
| Avro consumer with old reader schema | Resolution fails if `customerId` has no default |
| Protobuf consumer | New field number is unknown, old field missing: default empty value |

The tolerant reader row is the scariest: no error, just wrong data.

## Expand, migrate, contract

```mermaid
flowchart LR
  E["Expand: write both fields"] --> M["Migrate: consumers switch, track usage"]
  M --> V{"Old field still read?"}
  V -->|"yes"| M
  V -->|"no, after deadline"| C["Contract: stop writing, remove from schema"]
```

| Phase | Producer | Consumers | Gate to next phase |
|---|---|---|---|
| 1. Expand | Writes `customerId` **and** `buyerId` (same value) | Unchanged | Compatibility checks green |
| 2. Migrate | Both; `customerId` marked deprecated | Switch to `buyerId` | Usage of old field is zero |
| 3. Contract | Stops writing `customerId` | All on `buyerId` | Retention of old events passed (for topics) |
| 4. Clean up | Removes the field from schema; keep the name reserved | — | — |

### REST: expand

```java
public record OrderResponse(
        String orderId,
        String buyerId,
        @Deprecated(forRemoval = true, since = "2026-12")
        @Schema(deprecated = true, description = "Use buyerId. Removal after 2027-06-30.")
        String customerId) {

    public static OrderResponse of(Order o) {
        return new OrderResponse(o.id(), o.buyerId(), o.buyerId());   // same value in both
    }
}
```

If the field is also in **requests**, accept both and normalise, preferring the new one:

```java
public record CreateOrderRequest(String buyerId, @Deprecated String customerId) {
    public String effectiveBuyerId() {
        if (buyerId != null) return buyerId;
        if (customerId != null) return customerId;
        throw new IllegalArgumentException("buyerId is required");
    }
}
```

Signal deprecation on the wire with the `Deprecation` header (RFC 9745) and `Sunset` (RFC 8594), and a `Link` to the migration guide:

```java
@GetMapping("/orders/{id}")
ResponseEntity<OrderResponse> get(@PathVariable String id, @RequestHeader HttpHeaders h) {
    usage.recordDeprecatedFieldServed("customerId", clientId(h));   // who still gets it
    return ResponseEntity.ok()
            .header("Deprecation", "@1765584000")                   // structured date
            .header("Sunset", "Wed, 30 Jun 2027 23:59:59 GMT")
            .header("Link", "<https://dev.example.com/migrations/buyer-id>; rel=\"deprecation\"")
            .body(OrderResponse.of(orders.get(id)));
}
```

### Events: expand with Avro

```json
{
  "type": "record", "name": "OrderPlaced", "namespace": "com.acme.orders",
  "fields": [
    { "name": "orderId",    "type": "string" },
    { "name": "customerId", "type": ["null", "string"], "default": null,
      "doc": "DEPRECATED: use buyerId. Removed after 2027-06-30." },
    { "name": "buyerId",    "type": ["null", "string"], "default": null }
  ]
}
```

Rules worth knowing:

- In the registry, `BACKWARD` compatibility (the Confluent default) means new readers can read old data; `FORWARD` means old readers can read new data; `FULL` means both. With consumers you don't control, **`FULL` (or `FULL_TRANSITIVE`)** is the safe setting, because their old reader schemas must read your new messages.
- Adding a field with a default and removing a field that has a default are both fully compatible in Avro. Making `customerId` optional with a default *first* is what makes its later removal safe.
- **Protobuf**: never rename by changing the field number. Add `buyer_id = 7`, keep `customer_id = 3` marked `[deprecated = true]`, and after removal declare `reserved 3; reserved "customer_id";` so nobody reuses it.
- **Aliases** (Avro `aliases`) let a reader map an old name to a new one during schema resolution, which helps consumers, but only if they upgrade their reader schema.

### Events: the retention problem

A topic with 7 days of retention (or a compacted topic, which keeps the latest record per key forever) still contains messages with only `customerId` after you contract. A consumer that resets offsets or a new consumer reading from the beginning will see them. Either keep readers tolerant of both for the retention period, or create `orders.v2` with the new shape, dual-publish for the migration window, and retire `orders.v1`.

## Finding consumers you don't control

| Technique | REST | Events |
|---|---|---|
| Access logs / API gateway analytics by client id | Yes | — |
| Consumer-driven contracts (Pact broker shows who depends on which field) | Yes | Yes (message pacts) |
| Consumer group listing on the topic | — | Shows who reads, not which fields |
| Registry of consumers with owners and contacts | Yes | Yes |
| Field-level telemetry in a shared client SDK | Yes | Yes |
| Brownouts: briefly omit the field in a test environment or for a few minutes | Yes | Rarely |

Pact is particularly useful: the provider's CI knows exactly which consumer tests read `customerId`, and `can-i-deploy` blocks removal until those pacts no longer reference it.

## CI guardrails

```yaml
# Example pipeline steps (conceptual)
- name: OpenAPI breaking-change check
  run: oasdiff breaking api/openapi-main.yaml api/openapi.yaml --fail-on ERR
- name: Avro compatibility
  run: mvn io.confluent:kafka-schema-registry-maven-plugin:test-compatibility
- name: Provider contract verification
  run: ./gradlew pactVerify
```

## Production story

A logistics platform renamed `warehouseCode` to `siteCode` in its `ShipmentCreated` event, assuming all consumers used the shared SDK, which was updated in the same release. Two partner integrations used their own deserialisers with `FAIL_ON_UNKNOWN_PROPERTIES=true` and a required `warehouseCode`. Their consumers crashed and, after redelivery limits, parked thousands of messages in DLQs over a weekend. The rollback restored the old field, and the team re-did it with expand and contract: both fields for six months, registry compatibility set to `FULL_TRANSITIVE`, a consumer registry with owners, and an automated weekly report of consumers still on old SDK versions. The final removal went out with a new topic version.

## Versioning strategies compared

| Strategy | Pros | Cons |
|---|---|---|
| Expand/contract in place | No duplication of endpoints or topics | Needs discipline and usage tracking |
| URI or header versioning (`/v2/orders`) | Clear for external clients | Two implementations to maintain |
| New topic version | Clean schema, no retention problem | Dual publishing, consumer migration |
| GraphQL field deprecation | `@deprecated` plus field usage analytics built in | Only for GraphQL APIs |

## Common follow-ups

- **"What if both fields get different values?"** They must not; derive both from one source in the producer and test it. Consumers reading both should prefer the new one.
- **"How long is the deprecation window?"** Internal teams: weeks to a quarter. External partners: six to twelve months, often contractually defined.
- **"Can a field ever be made required later?"** Only for new data and only if all readers can handle its absence in old data; usually keep it optional in the schema and validate in code.
- **"Do you need expand/contract for DB columns too?"** Yes, same pattern: add column, dual write, backfill, switch reads, stop writing, drop. Each step is its own deploy.

## Pitfalls

- Renaming in place because "it's just a name".
- Removing the old field as soon as your own consumers migrate, forgetting external ones.
- Reusing a Protobuf field number or an Avro field name with a different meaning.
- Schema registry left on `BACKWARD` when what you need is protection for old readers.
- Forgetting that topics retain old messages after the contract phase.
- Deprecation announced only in a changelog nobody reads, with no telemetry to prove migration.
