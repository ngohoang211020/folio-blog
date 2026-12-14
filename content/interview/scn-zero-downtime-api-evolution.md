---
title: "Zero-Downtime Schema & API Evolution: rename a required field in an event/REST payload used by 15 downstream services you don't control."
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, expand-contract, versioning, schema-registry, avro, openapi, deprecation, tolerant-reader]
order: 110
spokenAnswer: >-
  I never rename in place. A rename is a remove plus an add, and the remove breaks every consumer at once. I use expand
  and contract. In the expand phase, I add the new field and keep filling the old one with the same value. So every
  existing consumer keeps working, and new code can switch over. That change is backward compatible. I prove it in CI,
  with the schema registry's compatibility check for Avro or Protobuf events, and an OpenAPI diff for REST. Then comes
  the migrate phase. I mark the old field as deprecated in the schema. I announce a timeline. I send Deprecation and
  Sunset headers on REST. Most important, I find out who still reads it. For REST, I can log which clients still request
  it or depend on it. For events, I can't see reads. So I rely on consumer-driven contracts, a consumer registry, or
  asking each team to confirm. Only when usage is zero do I contract. I stop writing the old field and remove it from
  the schema. Events have a twist. Old messages in the topic still contain the old field, and consumers may replay them.
  So readers must handle both for the retention period. Or I publish a v2 topic next to v1. If I can't find the
  consumers at all, I keep both fields much longer, or run a v2 API in parallel.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Fifteen consumers you don't control means you can't coordinate a deploy. So every change must be **backward compatible at every moment**. A rename is not backward compatible, so you break it into steps. **Expand**: add the new field and write both. **Migrate**: consumers move at their own pace while you measure usage. **Contract**: remove the old field once nobody depends on it. Tooling enforces compatibility (schema registry, OpenAPI diff, contract tests). Communication and telemetry tell you when it's safe to contract. Events need extra care, because the log keeps old messages.

## Why a rename is a breaking change

| Consumer behavior | What happens after a hard rename from `customerId` to `buyerId` |
|---|---|
| Strict deserializer (unknown field fails) | Fails on `buyerId` |
| Required field validation | Fails: `customerId` is missing |
| Tolerant reader | Reads `null` for `customerId`; the business logic is quietly wrong |
| Avro consumer with an old reader schema | Resolution fails if `customerId` has no default |
| Protobuf consumer | The new field number is unknown and the old field is missing, so it gets the empty default value |

The tolerant reader row is the scariest one. There is no error, just wrong data.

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
| 1. Expand | Writes `customerId` **and** `buyerId` (same value) | Unchanged | Compatibility checks are green |
| 2. Migrate | Writes both; `customerId` is marked deprecated | Switch to `buyerId` | Usage of the old field is zero |
| 3. Contract | Stops writing `customerId` | All on `buyerId` | Retention of old events has passed (for topics) |
| 4. Clean up | Removes the field from the schema; keeps the name reserved | — | — |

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

If the field is also in **requests**, accept both and normalize them. Prefer the new one:

```java
public record CreateOrderRequest(String buyerId, @Deprecated String customerId) {
    public String effectiveBuyerId() {
        if (buyerId != null) return buyerId;
        if (customerId != null) return customerId;
        throw new IllegalArgumentException("buyerId is required");
    }
}
```

Signal the deprecation on the wire. Use the `Deprecation` header (RFC 9745), the `Sunset` header (RFC 8594), and a `Link` to the migration guide:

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

- In the registry, `BACKWARD` compatibility (the Confluent default) means new readers can read old data. `FORWARD` means old readers can read new data. `FULL` means both. With consumers you don't control, **`FULL` (or `FULL_TRANSITIVE`)** is the safe setting. Their old reader schemas must be able to read your new messages.
- In Avro, adding a field with a default is fully compatible. So is removing a field that has a default. That is why you make `customerId` optional with a default *first*. It makes the later removal safe.
- **Protobuf**: never rename by changing the field number. Add `buyer_id = 7`. Keep `customer_id = 3` marked `[deprecated = true]`. After removal, declare `reserved 3; reserved "customer_id";` so nobody reuses it.
- **Aliases** (Avro `aliases`) let a reader map an old name to a new one during schema resolution. That helps consumers, but only if they upgrade their reader schema.

### Events: the retention problem

Say a topic keeps 7 days of data. Or it is a compacted topic, which keeps the latest record per key forever. After you contract, it still holds messages that only have `customerId`. A consumer that resets its offsets, or a new consumer reading from the start, will see them. You have two choices. Keep readers tolerant of both fields for the retention period. Or create `orders.v2` with the new shape, publish to both during the migration window, and then retire `orders.v1`.

## Finding consumers you don't control

| Technique | REST | Events |
|---|---|---|
| Access logs / API gateway analytics by client id | Yes | — |
| Consumer-driven contracts (the Pact broker shows who depends on which field) | Yes | Yes (message pacts) |
| Listing consumer groups on the topic | — | Shows who reads, but not which fields |
| A registry of consumers, with owners and contacts | Yes | Yes |
| Field-level telemetry in a shared client SDK | Yes | Yes |
| Brownouts: briefly leave out the field in a test environment, or for a few minutes | Yes | Rarely |

Pact is especially useful here. The provider's CI knows exactly which consumer tests read `customerId`. And `can-i-deploy` blocks the removal until those pacts stop referencing it.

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

A logistics platform renamed `warehouseCode` to `siteCode` in its `ShipmentCreated` event. The team assumed all consumers used the shared SDK, which was updated in the same release. But two partner integrations used their own deserializers, with `FAIL_ON_UNKNOWN_PROPERTIES=true` and a required `warehouseCode`. Their consumers crashed. After hitting the redelivery limits, they parked thousands of messages in DLQs over a weekend. The rollback brought the old field back. Then the team did it again with expand and contract. They kept both fields for six months. They set registry compatibility to `FULL_TRANSITIVE`. They built a consumer registry with owners. And they added an automatic weekly report of consumers still on old SDK versions. The final removal shipped with a new topic version.

## Versioning strategies compared

| Strategy | Pros | Cons |
|---|---|---|
| Expand/contract in place | No duplicate endpoints or topics | Needs discipline and usage tracking |
| URI or header versioning (`/v2/orders`) | Clear for external clients | Two implementations to maintain |
| New topic version | Clean schema, no retention problem | Publishing to both, plus consumer migration |
| GraphQL field deprecation | `@deprecated` plus built-in field usage analytics | Only for GraphQL APIs |

## Common follow-ups

- **"What if the two fields get different values?"** They must not. Derive both from one source in the producer, and test it. Consumers that read both should prefer the new one.
- **"How long is the deprecation window?"** For internal teams, weeks to a quarter. For external partners, six to twelve months, often written into the contract.
- **"Can a field ever be made required later?"** Only for new data, and only if all readers can handle it being absent in old data. Usually you keep it optional in the schema and validate it in code.
- **"Do you need expand/contract for DB columns too?"** Yes, it's the same pattern. Add the column, dual write, backfill, switch reads, stop writing, drop. Each step is its own deploy.

## Pitfalls

- Renaming in place because "it's just a name".
- Removing the old field as soon as your own consumers move, and forgetting the external ones.
- Reusing a Protobuf field number or an Avro field name with a different meaning.
- Leaving the schema registry on `BACKWARD` when what you need is protection for old readers.
- Forgetting that topics keep old messages after the contract phase.
- Announcing the deprecation only in a changelog nobody reads, with no telemetry to prove the migration.
