---
title: Design the checkout flow of an e-commerce platform (order, payment, inventory).
topic: system-design
kind: concept
difficulty: hard
tags: [saga, payments, idempotency, consistency, outbox, inventory, state-machine]
order: 50
spokenAnswer: >-
  Checkout touches order, inventory and payment, which live in different services and one of them is an external
  payment provider, so a single ACID transaction isn't possible. I model it as an orchestrated saga with an explicit
  order state machine. The client posts checkout with an idempotency key. The order service creates the order as
  pending, and in the same local transaction writes an outbox row. Inventory then reserves stock with a conditional
  update and a fifteen-minute expiry, so we never oversell. Payment authorizes the card with the provider, passing our
  own idempotency key. If both succeed, the order becomes confirmed and we capture the payment later at shipment. If a
  step fails, compensations run in reverse: void the authorization, release the reservation, cancel the order. The
  tricky case is a timeout from the provider, where we don't know if the card was charged, so we never blindly retry,
  we query the provider by our key and wait for the webhook. Everything is at-least-once, so every consumer is
  idempotent. For a flash sale I'd keep hot stock counters in Redis in front of the database. And a daily reconciliation
  job compares our ledger with the provider's settlement report, because in payments something always drifts.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Checkout is a **distributed transaction across services you don't fully control** (the payment provider). Use an **orchestrated saga** driven by an **order state machine**, make every step **idempotent**, publish state changes through a **transactional outbox**, **reserve inventory with expiry** using conditional updates, separate **authorize from capture**, treat payment timeouts as **"unknown", never as "failed"**, and **reconcile** against provider reports daily.

## 1. Requirements

**Functional**
- Convert a cart into an order: price check, tax, shipping, promotions.
- Reserve inventory, take payment (cards, wallets), confirm the order.
- Show the result to the user; send confirmation asynchronously.
- Handle cancellation and refunds.

**Non-functional**
- **Never charge twice, never oversell** (or oversell within an explicit, tiny tolerance).
- Checkout p99 < 2 s, mostly dominated by the payment provider (often 300 ms to 1.5 s).
- 99.95% availability; graceful degradation (e.g. accept order and charge later for trusted customers).
- Peak load: flash sales at 10-50x normal.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Orders/day | 2M (≈ 23/s avg) |
| Peak (sale) | 50x → ~1,200 orders/s |
| Inventory reservations | ~3 line items per order → 3,600 conditional updates/s at peak, concentrated on a few hot SKUs |
| Payment calls | 1 auth + 1 capture per order; provider rate limits apply |
| Order storage | 2M × ~5 KB × 365 ≈ 3.6 TB/year incl. lines and history |

The hot path is not throughput in general, it's **contention on a few popular SKUs** and **latency of the external provider**.

## 3. API

```http
POST /v1/checkouts
Idempotency-Key: 7b0f9c1e-...
{ "cartId": "c_123", "paymentMethodId": "pm_abc", "shippingAddressId": "a_9", "expectedTotal": "129.90 EUR" }

→ 202 Accepted   { "orderId": "o_981", "status": "PENDING", "statusUrl": "/v1/orders/o_981" }
→ 201 Created    { "orderId": "o_981", "status": "CONFIRMED" }        (fast path)
→ 409 Conflict   { "type": "price-changed", "newTotal": "134.90 EUR" }
→ 402 / 422      payment declined / validation problem (RFC 9457 problem details)
```

`expectedTotal` protects the user from a price change between page load and click. 3-D Secure challenges return a `requires_action` status with a redirect URL; the saga waits for the provider's callback.

## 4. Data model (order service)

```sql
CREATE TABLE orders (
  id               UUID PRIMARY KEY,
  customer_id      UUID NOT NULL,
  status           TEXT NOT NULL,          -- PENDING, RESERVED, AUTHORIZED, CONFIRMED, CANCELLED, ...
  total_minor      BIGINT NOT NULL,        -- money as minor units, never double
  currency         CHAR(3) NOT NULL,
  idempotency_key  TEXT NOT NULL,
  version          INT NOT NULL,           -- optimistic locking for state transitions
  created_at       TIMESTAMPTZ NOT NULL,
  UNIQUE (customer_id, idempotency_key)
);
CREATE TABLE outbox (
  id UUID PRIMARY KEY, aggregate_id UUID, type TEXT, payload JSONB, created_at TIMESTAMPTZ
);
-- inventory service
CREATE TABLE stock (sku TEXT PRIMARY KEY, on_hand INT NOT NULL, reserved INT NOT NULL,
                    CHECK (reserved >= 0 AND reserved <= on_hand));
CREATE TABLE reservation (id UUID PRIMARY KEY, order_id UUID, sku TEXT, qty INT,
                          status TEXT, expires_at TIMESTAMPTZ, UNIQUE (order_id, sku));
```

## 5. Architecture and saga

```mermaid
sequenceDiagram
  participant C as Client
  participant O as Order service (orchestrator)
  participant I as Inventory
  participant P as Payment service
  participant PSP as Payment provider
  C->>O: POST /checkouts (Idempotency-Key)
  O->>O: order PENDING + outbox (one local tx)
  O->>I: reserve(orderId, lines, ttl 15m)
  I-->>O: RESERVED
  O->>P: authorize(orderId, amount)
  P->>PSP: create auth (idempotency key = orderId)
  alt authorized
    PSP-->>P: approved
    P-->>O: AUTHORIZED
    O->>I: commit reservation
    O->>O: CONFIRMED + outbox OrderConfirmed
  else declined
    PSP-->>P: declined
    P-->>O: DECLINED
    O->>I: release reservation (compensate)
    O->>O: CANCELLED
  else timeout / unknown
    P->>PSP: query status by key (retry with backoff)
    Note over O,P: order stays PAYMENT_PENDING until resolved or webhook arrives
  end
```

### The order state machine

```mermaid
stateDiagram-v2
  [*] --> PENDING
  PENDING --> RESERVED: stock reserved
  PENDING --> CANCELLED: out of stock
  RESERVED --> PAYMENT_PENDING: auth requested
  PAYMENT_PENDING --> AUTHORIZED: approved
  PAYMENT_PENDING --> CANCELLED: declined, release stock
  AUTHORIZED --> CONFIRMED: reservation committed
  CONFIRMED --> SHIPPED: captured at shipment
  CONFIRMED --> CANCELLED: user cancels, void auth
  SHIPPED --> REFUNDED: refund
```

Persisting the state explicitly makes the saga resumable after a crash: a recovery job scans orders stuck in non-terminal states beyond a deadline and drives them forward or compensates.

## 6. Deep dives

### Inventory without overselling

Use a **single conditional update**, not read-then-write:

```java
@Transactional
public ReservationResult reserve(UUID orderId, List<Line> lines) {
    // Sort SKUs so concurrent multi-line reservations lock rows in the same order (no deadlocks)
    for (Line l : lines.stream().sorted(Comparator.comparing(Line::sku)).toList()) {
        // 1. Record the reservation first: the unique (order_id, sku) makes a retried call a no-op
        int inserted = jdbc.sql("""
                INSERT INTO reservation (id, order_id, sku, qty, status, expires_at)
                VALUES (gen_random_uuid(), :o, :sku, :qty, 'HELD', now() + interval '15 minutes')
                ON CONFLICT (order_id, sku) DO NOTHING""")
            .param("o", orderId).param("sku", l.sku()).param("qty", l.qty()).update();
        if (inserted == 0) continue;                                    // already reserved by an earlier attempt

        // 2. Atomic conditional decrement: no read-then-write race, no oversell
        int updated = jdbc.sql("""
                UPDATE stock SET reserved = reserved + :qty
                WHERE sku = :sku AND on_hand - reserved >= :qty""")
            .param("qty", l.qty()).param("sku", l.sku()).update();
        if (updated == 0) throw new OutOfStockException(l.sku());   // rolls back the whole transaction
    }
    return ReservationResult.reserved(orderId);
}
```

A sweeper releases `HELD` reservations past `expires_at`.

**Flash sale**: one SKU getting 5k reservations/s means 5k updates on one row, serialized by its row lock. Options: pre-load the count into Redis and decrement atomically (`DECRBY` guarded by a Lua check), then persist asynchronously; or split stock into N buckets (`sku#0..N-1`); or put buyers in a virtual queue. Redis becomes the gatekeeper and the database the source of truth, reconciled afterwards.

### Payment: authorize, capture, and the unknown outcome

- **Authorize** at checkout (reserves funds), **capture** at shipment. Authorizations expire (often around 7 days for cards), so long-delayed shipments need re-authorization.
- Send **our idempotency key** (e.g. `orderId + attempt`) to the provider so a retried request can't create a second charge.
- **Timeout is not failure.** The provider may have approved it. Mark the order `PAYMENT_PENDING`, query the provider's status by key, and rely on the signed webhook as the final word. Only compensate when the provider says the attempt definitively failed.
- Webhooks are at-least-once and may arrive out of order: dedupe by event id and only move the state machine forward.

### Transactional outbox

The order row and the "event to publish" are written in **one local transaction**; a relay (Debezium CDC on the outbox table, or a poller using `SELECT ... FOR UPDATE SKIP LOCKED`) publishes to Kafka. This eliminates the dual-write problem where the DB commit succeeds but the Kafka send fails (or vice versa). Consumers dedupe by event id, giving an effectively-once outcome on top of at-least-once delivery.

### Orchestration vs choreography

| | Orchestration | Choreography |
|---|---|---|
| Control | central orchestrator owns the flow | services react to each other's events |
| Visibility | one place to see state, timeouts | flow spread across services |
| Coupling | orchestrator knows all participants | looser |
| Fit | **core checkout** (money, SLAs) | side effects: email, loyalty points, analytics |

Tools: a hand-rolled state machine in the order service is fine; Temporal or AWS Step Functions give durable timers and retries out of the box.

## 7. Production story

During a Black Friday sale, the provider's p99 latency jumped to 25 s while our HTTP client timeout was 10 s. The old code treated timeouts as declines, released stock and showed "payment failed"; users retried and some were charged twice, once for the order we had cancelled. Fixes: timeouts move the order to `PAYMENT_PENDING` with a "we are confirming your payment" page; a resolver polls the provider by idempotency key; the webhook handler became the authority; and any authorization found for a cancelled order is automatically voided. A daily reconciliation job comparing our ledger to the provider's settlement file found the remaining 0.01% of mismatches.

## 8. Trade-offs

| Decision | Choice | Cost |
|---|---|---|
| Consistency | saga, eventual | temporary states visible to user |
| Reservation timing | reserve before payment | stock held by abandoned checkouts (mitigated by TTL) |
| Capture timing | capture at shipment | re-auth for late shipments, extra provider calls |
| Sync vs async response | sync fast path + async fallback | client must handle 202 + polling |

## Common follow-ups

- **"Why not 2PC/XA?"** The provider doesn't participate, it blocks under failure, and it couples availability of all services.
- **"How do you price consistently?"** Snapshot prices, discounts and tax into the order at creation; never re-read the catalog later.
- **"How do you handle a crashed orchestrator mid-saga?"** State is persisted per step; on restart, a recovery job resumes non-terminal orders. Each step is idempotent so re-execution is safe.
- **"What about fraud checks?"** A risk-scoring step before authorization, with manual review as a state.

## Pitfalls

- Treating a payment timeout as a decline.
- Reading stock, checking in Java, then writing (lost updates, overselling).
- Publishing events outside the DB transaction (dual writes).
- Storing money as `double`; use minor units or `BigDecimal` with a currency.
- No reconciliation job: drift between your records and the provider's is inevitable.
- Compensations that are not idempotent, so a retried "release" frees stock twice.
