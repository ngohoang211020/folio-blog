---
title: How do you make a POST endpoint (e.g. payment) idempotent?
topic: api
kind: concept
difficulty: hard
tags: [idempotency, payments, reliability]
order: 20
spokenAnswer: >-
  The client generates a unique idempotency key per logical operation and sends it in a header. On the server, before
  doing work, I atomically insert the key with status in progress, using a unique constraint in the database or SET NX in
  Redis. If the insert succeeds, I process the request and store the final response with the key. If the key already
  exists and is completed, I return the stored response without executing again. If it's still in progress, I return 409
  or ask the client to retry later. I also store a hash of the request body, so reusing the same key with a different
  payload is rejected. Keys expire after something like 24 hours. Downstream, I pass the same idempotency key to the
  payment provider, so the whole chain is safe under retries.
createdAt: 2026-12-13T00:00:00.000Z
---

```sql
CREATE TABLE idempotency_keys (
  key           TEXT PRIMARY KEY,
  request_hash  TEXT NOT NULL,
  status        TEXT NOT NULL,          -- IN_PROGRESS | COMPLETED
  response_code INT,
  response_body JSONB,
  created_at    TIMESTAMPTZ DEFAULT now()
);
```

```java
public ResponseEntity<?> pay(String key, PayRequest req) {
    String hash = sha256(req);
    boolean inserted = repo.tryInsert(key, hash);              // INSERT … ON CONFLICT DO NOTHING
    if (!inserted) {
        var rec = repo.find(key);
        if (!rec.requestHash().equals(hash)) return status(422).body("key reused with different payload");
        if (rec.isInProgress()) return status(409).header("Retry-After", "1").build();
        return status(rec.responseCode()).body(rec.responseBody());   // replay
    }
    var result = paymentService.charge(req, key);                // pass key to PSP too
    repo.complete(key, 201, result);
    return status(201).body(result);
}
```

**Edge cases:** crash after charging but before `complete` → on retry, query PSP by idempotency key instead of charging again; TTL cleanup; per-user key scope.
