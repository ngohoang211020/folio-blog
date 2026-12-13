---
title: How do you evolve an API without breaking existing clients?
topic: api
kind: concept
difficulty: medium
tags: [versioning, backward-compatibility, contracts]
order: 40
spokenAnswer: >-
  The main rule is to make only additive, backward-compatible changes: add optional fields and new endpoints, never
  rename or remove fields or change their meaning or type. Clients should be tolerant readers that ignore unknown
  fields. When a breaking change is unavoidable, I introduce a new version, either in the URL like v2 or via a header, run
  both side by side, mark the old one deprecated with Deprecation and Sunset headers, track who still calls it from
  metrics, and remove it after a migration window. Between internal services, I use consumer-driven contract tests like
  Pact or Spring Cloud Contract in CI so a provider can't ship a breaking change by accident. The same discipline applies
  to Kafka event schemas, using a schema registry with compatibility checks.
createdAt: 2026-12-13T00:00:00.000Z
---

## Safe vs breaking

| Safe (additive) | Breaking |
|---|---|
| new optional request field | new required field |
| new response field | removing/renaming a field |
| new endpoint / enum value* | changing type or semantics |
| relaxing validation | tightening validation |

\*New enum values break clients that switch exhaustively — document "unknown values must be tolerated".

## Process for a breaking change
1. Ship `/v2` alongside `/v1`.
2. `Deprecation: true`, `Sunset: <date>` headers + changelog.
3. Monitor usage of v1 per client (API keys) → reach out.
4. Remove after the window.

## Guardrails
- Consumer-driven contracts (Pact / Spring Cloud Contract) in CI.
- OpenAPI diff in PR checks (`oasdiff`).
- Events: Avro/Protobuf + Schema Registry with `BACKWARD` compatibility.
