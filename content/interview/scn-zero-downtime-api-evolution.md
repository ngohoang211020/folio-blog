---
title: "Zero-Downtime Schema & API Evolution: rename a required field in an event/REST payload used by 15 downstream services you don't control."
topic: microservices
kind: concept
difficulty: hard
tags: [scenario, expand-contract, versioning, schema-registry]
order: 110
spokenAnswer: >-
  You never rename in place. I use expand and contract, also called parallel change. First expand: add the new field and
  keep populating the old one with the same value, so every existing consumer keeps working and new consumers can switch.
  The schema change is backward compatible and validated by the schema registry or contract tests. Then migrate: announce
  the deprecation with a deadline, mark the field deprecated in the OpenAPI or Avro schema, and track who still reads the
  old field, through telemetry, consumer-driven contracts or by asking teams to register. Only when usage is zero, I
  contract: stop writing the old field and remove it, which for events may mean a new topic version since old events in
  the log still contain it. If I can't track consumers, I keep both fields much longer or publish a v2 alongside v1.
createdAt: 2026-12-13T00:00:00.000Z
---

## Expand → Migrate → Contract

| Phase | Producer | Consumers |
|---|---|---|
| 1. Expand | writes **both** `customerId` and `buyerId` | unchanged |
| 2. Migrate | still both; field marked `deprecated` | move to `buyerId` at their pace |
| 3. Verify | telemetry/contract tests show 0 readers of old field | — |
| 4. Contract | stop writing `customerId`; remove from schema | — |

```json
{ "orderId": "o-1", "customerId": "c-9", "buyerId": "c-9" }
```

## Tooling
- **Events**: Avro/Protobuf + Schema Registry with `BACKWARD`/`FULL` compatibility; new fields with defaults; never reuse Protobuf field numbers.
- **REST**: OpenAPI `deprecated: true`, `Deprecation`/`Sunset` headers, `oasdiff` breaking-change check in CI.
- **Consumers you don't control**: long deprecation windows, changelog, or a `v2` endpoint/topic run in parallel.
- **Consumer side**: tolerant reader — ignore unknown fields.
