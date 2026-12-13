---
title: How do you make a POST endpoint (e.g. payment) idempotent?
topic: api
kind: concept
difficulty: hard
tags: [idempotency, payments, reliability, retries, postgres, distributed-systems]
order: 20
spokenAnswer: >-
  The problem is that networks lose responses, not just requests. If a client times out on a payment POST, it doesn't
  know whether we charged the card, so it will retry, and a naive server charges twice. The fix is an idempotency key.
  The client generates a UUID per logical operation, not per HTTP attempt, and sends it in an Idempotency-Key header.
  On the server, the first thing I do is atomically claim that key, with an insert on a unique constraint in Postgres or
  SET NX in Redis, storing status in progress and a hash of the request body. If I win the insert, I do the work and
  then store the final status code and response body with the key. If the key already exists and is completed, I
  replay the stored response without executing anything. If it's still in progress, I return 409 with Retry-After. If
  the same key arrives with a different body, that's a client bug and I return 422. Keys are scoped per client and
  expire after about a day. The subtle part is the crash window: if we charged the provider but died before saving the
  result, the retry must ask the provider using the same key instead of charging again, so I always pass my key
  downstream. That makes the whole chain safe under retries.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Idempotency means **executing a request N times has the same effect as executing it once**. GET, PUT and DELETE are idempotent by HTTP semantics; POST is not. To make a POST safe to retry: the **client sends an `Idempotency-Key`** per logical operation, the server **atomically claims the key**, executes once, **stores the response**, and **replays** it for duplicates. The hard parts are concurrency (two retries racing), payload mismatch, the **crash window** between side effect and recording, and **propagating the key downstream**.

## Why it's needed

```mermaid
sequenceDiagram
  participant C as Client
  participant S as Payment API
  participant P as Card provider
  C->>S: POST /payments (100 EUR)
  S->>P: charge 100 EUR
  P-->>S: ok
  S--xC: response lost (timeout, LB reset, mobile network)
  C->>S: retry POST /payments (100 EUR)
  S->>P: charge 100 EUR again
  Note over C,P: Without idempotency the customer pays 200 EUR
```

Retries happen everywhere: client SDKs, service meshes, load balancers, Kafka consumers, users double-clicking. You cannot make retries go away, so you make them harmless.

## Ways to achieve idempotency

| Technique | How | Good for |
|---|---|---|
| Natural idempotency | `PUT /carts/42/items/sku1 {qty: 2}` sets state instead of incrementing | resource state updates |
| Client-supplied ID | `PUT /payments/{clientGeneratedId}` | when clients can own IDs |
| **Idempotency-Key header** | server stores key → response | POST creating side effects (Stripe-style) |
| Conditional requests | `If-Match: "v7"` → 412 on mismatch | updates with optimistic concurrency |
| Dedupe by business key | unique `(order_id)` on payments table | one payment per order invariant |
| Consumer dedupe | processed-message table keyed by event id | Kafka/SQS consumers |

Often you combine them: an `Idempotency-Key` for the HTTP contract and a unique business constraint as the last line of defence.

## The protocol

```mermaid
stateDiagram-v2
  [*] --> Claimed: INSERT key succeeds
  Claimed --> Completed: work done, response stored
  Claimed --> Failed_Retryable: transient error, key released
  Failed_Retryable --> [*]
  Completed --> Completed: duplicate request, replay response
  Completed --> [*]: TTL expires
```

1. Validate the request (cheap validation failures don't need to be stored).
2. Compute `requestHash = sha256(method + path + canonical body)`.
3. Atomically insert `(scope, key, requestHash, status=IN_PROGRESS, locked_at=now)`.
4. On conflict, load the record:
   - hash differs → **422** (key reused for a different operation),
   - `IN_PROGRESS` → **409** + `Retry-After` (a concurrent attempt is running),
   - `COMPLETED` → **replay** stored status and body (same status code as the original, e.g. 201).
5. Execute the side effect, passing the key downstream.
6. Store the response and mark `COMPLETED`.
7. If execution fails with a **retryable** error, delete the key (or mark it retryable) so the client can try again; if it fails with a **deterministic** error (validation, card declined), store that response too, so retries get the same answer.

## Schema

```sql
CREATE TABLE idempotency_key (
  scope          TEXT        NOT NULL,          -- client id / merchant id: keys are not global
  key            TEXT        NOT NULL,
  request_hash   TEXT        NOT NULL,
  status         TEXT        NOT NULL,          -- IN_PROGRESS | COMPLETED
  response_code  INT,
  response_body  JSONB,
  resource_id    UUID,                          -- e.g. created payment id
  locked_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (scope, key)
);
CREATE INDEX ON idempotency_key (created_at);   -- for TTL cleanup job
```

## Implementation (Spring Boot 3)

```java
@RestController
@RequiredArgsConstructor
class PaymentController {
    private final IdempotencyStore store;
    private final PaymentService payments;

    @PostMapping("/v1/payments")
    ResponseEntity<?> create(@RequestHeader("Idempotency-Key") @Size(max = 255) String key,
                             @AuthenticationPrincipal Jwt jwt,
                             @Valid @RequestBody PaymentRequest req) {
        String scope = jwt.getClaimAsString("client_id");
        String hash = Hashing.sha256(req);                     // canonical JSON of the request

        var claim = store.tryClaim(scope, key, hash);          // INSERT ... ON CONFLICT DO NOTHING
        if (claim instanceof Claim.Existing e) {
            if (!e.requestHash().equals(hash))
                return problem(422, "Idempotency-Key was already used with a different request");
            if (e.inProgress() && !e.isStale(Duration.ofMinutes(2)))
                return ResponseEntity.status(409).header("Retry-After", "1").build();
            if (e.completed())
                return ResponseEntity.status(e.responseCode())
                                     .header("Idempotent-Replayed", "true")
                                     .body(e.responseBody());
            // stale IN_PROGRESS: previous attempt crashed; fall through to recovery
            return recover(scope, key, req);
        }

        try {
            PaymentResult r = payments.charge(req, scope + ":" + key);     // key propagated to provider
            store.complete(scope, key, 201, r);
            return ResponseEntity.status(201).body(r);
        } catch (CardDeclinedException ex) {                               // deterministic outcome: remember it
            var body = problemBody(402, "card_declined");
            store.complete(scope, key, 402, body);
            return ResponseEntity.status(402).body(body);
        } catch (TransientException ex) {                                  // safe to retry: release the key
            store.release(scope, key);
            throw ex;
        }
    }

    private ResponseEntity<?> recover(String scope, String key, PaymentRequest req) {
        // We may have charged before crashing. Ask the provider, don't charge blindly.
        return payments.findByProviderKey(scope + ":" + key)
                .map(r -> { store.complete(scope, key, 201, r); return ResponseEntity.status(201).body(r); })
                .orElseGet(() -> { store.release(scope, key); return ResponseEntity.status(409).build(); });
    }
}
```

```java
@Repository
@RequiredArgsConstructor
class JdbcIdempotencyStore implements IdempotencyStore {
    private final JdbcClient jdbc;

    public Claim tryClaim(String scope, String key, String hash) {
        int inserted = jdbc.sql("""
            INSERT INTO idempotency_key (scope, key, request_hash, status)
            VALUES (:s, :k, :h, 'IN_PROGRESS')
            ON CONFLICT (scope, key) DO NOTHING""")
            .param("s", scope).param("k", key).param("h", hash).update();
        return inserted == 1 ? new Claim.Won() : load(scope, key);
    }
    // complete(), release(), load() omitted
}
```

### Same transaction or not?

If the side effect is **local** (inserting a payment row in the same database), put the key record and the business write in **one transaction**: the key is completed if and only if the payment exists. No crash window at all. When the side effect is **external** (card provider, another service), you can't share a transaction, so you rely on propagating the key and on recovery logic.

## Redis vs database for the key store

| | Postgres table | Redis `SET NX PX` |
|---|---|---|
| Atomic claim | unique constraint | `SET key val NX PX 86400000` |
| Same transaction as business data | yes | no |
| Durability | strong | depends on AOF/replication; failover can lose keys |
| Latency | ~1-3 ms | ~0.5 ms |
| Best for | payments, orders | high-volume, lower-stakes dedupe |

For money, use the database. Losing a Redis key during failover means a duplicate charge.

## Production story

A mobile wallet saw about one duplicate top-up per 10,000 transactions. Root cause: the app generated a new idempotency key on each **retry** instead of once per **user action**, so every retry looked like a new operation. Fixing the client (key created when the user taps "Pay" and persisted locally until a final response) cut duplicates by more than 95%. The remainder came from the crash window: the service charged the provider, then its pod was OOM-killed before storing the result. Adding provider-side idempotency keys and the stale `IN_PROGRESS` recovery path eliminated them.

## Common follow-ups

- **"Who generates the key?"** The client, per logical operation (UUIDv4 or v7). Server-generated keys can't help with a lost first response.
- **"How long do you keep keys?"** Long enough to cover the client's retry horizon; 24 hours is common (Stripe documents keys being eligible for removal after at least 24 hours).
- **"Is PUT always idempotent?"** By spec, yes, if implemented as full replacement. `PATCH` with increments is not.
- **"What about Kafka consumers?"** Same idea: store processed event IDs in the same transaction as the side effect, or use upserts keyed by event ID.
- **"Is there a standard?"** The IETF has an `Idempotency-Key` header draft; in practice the Stripe-style semantics are the de facto standard.

## Pitfalls

- Check-then-insert without a unique constraint: two concurrent retries both pass the check.
- Storing only success responses, so a retried declined payment gets re-attempted.
- Global keys without a scope, letting one client collide with another's key.
- Not hashing the payload, so a reused key silently returns an unrelated response.
- Holding the key `IN_PROGRESS` forever after a crash; you need a staleness timeout and recovery.
- Forgetting to pass the key to the downstream provider, which moves the duplicate problem one hop away.
