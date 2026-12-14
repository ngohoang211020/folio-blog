---
title: How do you make a POST endpoint (e.g. payment) idempotent?
topic: api
kind: concept
difficulty: hard
tags: [idempotency, payments, reliability, retries, postgres, distributed-systems]
order: 20
spokenAnswer: >-
  The problem is that networks lose responses, not just requests. Say a client times out on a payment POST. It does
  not know whether we charged the card, so it retries. A naive server then charges twice. The fix is an idempotency
  key. The client creates a UUID per logical operation, not per HTTP attempt. It sends it in an Idempotency-Key header.
  On the server, the first thing I do is claim that key atomically. I use an insert on a unique constraint in Postgres,
  or SET NX in Redis. I store the status as in progress, plus a hash of the request body. If my insert wins, I do the
  work. Then I store the final status code and response body with the key. If the key already exists and is completed,
  I replay the stored response and run nothing. If it is still in progress, I return 409 with Retry-After. If the same
  key comes with a different body, that is a client bug, and I return 422. Keys are scoped per client and expire after
  about a day. The tricky part is the crash window. Maybe we charged the provider but died before saving the result.
  Then the retry must ask the provider using the same key, not charge again. So I always pass my key downstream. That
  makes the whole chain safe under retries.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Idempotency means **running a request N times has the same effect as running it once**. GET, PUT, and DELETE are idempotent by HTTP semantics. POST is not. Here is how you make a POST safe to retry. The **client sends an `Idempotency-Key`** per logical operation. The server **claims the key atomically**, runs the work once, **stores the response**, and **replays** it for duplicates. The hard parts are concurrency (two retries racing), payload mismatch, the **crash window** between the side effect and recording it, and **passing the key downstream**.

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

Retries happen everywhere. Client SDKs, service meshes, load balancers, and Kafka consumers all retry. Users double-click. You cannot make retries go away. So you make them harmless.

## Ways to achieve idempotency

| Technique | How | Good for |
|---|---|---|
| Natural idempotency | `PUT /carts/42/items/sku1 {qty: 2}` sets the state instead of adding to it | updates to resource state |
| Client-supplied ID | `PUT /payments/{clientGeneratedId}` | when clients can own IDs |
| **Idempotency-Key header** | the server maps each key to its stored response | POSTs that create side effects (Stripe-style) |
| Conditional requests | `If-Match: "v7"`, which returns 412 on a mismatch | updates with optimistic concurrency |
| Dedupe by business key | a unique `(order_id)` on the payments table | the rule "one payment per order" |
| Consumer dedupe | a processed-message table keyed by event id | Kafka/SQS consumers |

You often combine them. Use an `Idempotency-Key` for the HTTP contract, and a unique business constraint as the last line of defense.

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

1. Validate the request. You don't need to store cheap validation failures.
2. Compute `requestHash = sha256(method + path + canonical body)`.
3. Atomically insert `(scope, key, requestHash, status=IN_PROGRESS, locked_at=now)`.
4. On a conflict, load the record:
   - If the hash differs, return **422**. The key was reused for a different operation.
   - If it's `IN_PROGRESS`, return **409** + `Retry-After`. Another attempt is running right now.
   - If it's `COMPLETED`, **replay** the stored status and body. Use the same status code as the original, for example 201.
5. Run the side effect, and pass the key downstream.
6. Store the response and mark it `COMPLETED`.
7. Say the work fails with a **retryable** error. Then delete the key (or mark it retryable), so the client can try again. If it fails with a **deterministic** error (validation, card declined), store that response too. That way, retries get the same answer.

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

Sometimes the side effect is **local**, like inserting a payment row in the same database. Then put the key record and the business write in **one transaction**. The key is completed if and only if the payment exists. There is no crash window at all. When the side effect is **external** (a card provider, another service), you can't share a transaction. So you rely on passing the key along and on recovery logic.

## Redis vs database for the key store

| | Postgres table | Redis `SET NX PX` |
|---|---|---|
| Atomic claim | unique constraint | `SET key val NX PX 86400000` |
| Same transaction as business data | yes | no |
| Durability | strong | depends on AOF/replication; a failover can lose keys |
| Latency | ~1-3 ms | ~0.5 ms |
| Best for | payments, orders | high-volume dedupe where less is at stake |

For money, use the database. If Redis loses a key during failover, you get a duplicate charge.

## Production story

A mobile wallet saw about one duplicate top-up per 10,000 transactions. The root cause? The app created a new idempotency key on each **retry**, not once per **user action**. So every retry looked like a new operation. We fixed the client. Now the key is created when the user taps "Pay", and the app saves it locally until it gets a final response. That cut duplicates by more than 95%. The rest came from the crash window. The service charged the provider, and then its pod was OOM-killed before it stored the result. Adding idempotency keys on the provider side and the stale `IN_PROGRESS` recovery path removed those too.

## Common follow-ups

- **"Who generates the key?"** The client, once per logical operation (UUIDv4 or v7). Keys made by the server can't help when the first response is lost.
- **"How long do you keep keys?"** Long enough to cover how long the client keeps retrying. 24 hours is common. (Stripe says keys may be removed after at least 24 hours.)
- **"Is PUT always idempotent?"** By the spec, yes, if you implement it as a full replacement. A `PATCH` that increments is not.
- **"What about Kafka consumers?"** Same idea. Store processed event IDs in the same transaction as the side effect, or use upserts keyed by event ID.
- **"Is there a standard?"** The IETF has a draft for an `Idempotency-Key` header. In practice, the Stripe-style semantics are the de facto standard.

## Pitfalls

- Check-then-insert with no unique constraint. Two concurrent retries both pass the check.
- Storing only success responses. Then a retried declined payment gets tried again.
- Global keys with no scope. One client's key can then collide with another's.
- Not hashing the payload. A reused key then silently returns an unrelated response.
- Leaving the key `IN_PROGRESS` forever after a crash. You need a staleness timeout and recovery.
- Forgetting to pass the key to the downstream provider. That just moves the duplicate problem one hop away.
