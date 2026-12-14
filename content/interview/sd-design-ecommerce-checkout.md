---
title: Design the checkout flow of an e-commerce platform (order, payment, inventory).
topic: system-design
kind: concept
difficulty: hard
tags: [saga, payments, idempotency, consistency, outbox, inventory, state-machine]
order: 50
spokenAnswer: >-
  Checkout touches order, inventory and payment. These live in different services, and one of them is an external
  payment provider. So a single ACID transaction is not possible. I model it as an orchestrated saga with an explicit
  order state machine. The client posts checkout with an idempotency key. The order service creates the order as
  pending. In the same local transaction, it writes an outbox row. Then inventory reserves stock with a conditional
  update and a fifteen minute expiry, so we never oversell. Payment authorizes the card with the provider and passes
  our own idempotency key. If both succeed, the order becomes confirmed, and we capture the payment later at shipment.
  If a step fails, compensations run in reverse. We void the authorization, release the reservation, and cancel the
  order. The tricky case is a timeout from the provider. We don't know if the card was charged. So we never retry
  blindly. We query the provider by our key and wait for the webhook. Everything is at least once, so every consumer
  is idempotent. For a flash sale, I would keep hot stock counters in Redis in front of the database. And a daily
  reconciliation job compares our ledger with the provider's settlement report, because in payments something always
  drifts.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Checkout is a **distributed transaction across services you don't fully control** (the payment provider). Here is the plan. Use an **orchestrated saga** driven by an **order state machine**. Make every step **idempotent**. Publish state changes through a **transactional outbox**. **Reserve inventory with expiry** using conditional updates. Keep **authorize separate from capture**. Treat payment timeouts as **"unknown", never as "failed"**. And **reconcile** against provider reports every day.

## 1. Requirements

**Functional**
- Turn a cart into an order: price check, tax, shipping, and promotions.
- Reserve inventory, take payment (cards, wallets), and confirm the order.
- Show the result to the user. Send the confirmation asynchronously.
- Handle cancellations and refunds.

**Non-functional**
- **Never charge twice, never oversell** (or oversell only within an explicit, tiny tolerance).
- Checkout p99 < 2 s. The payment provider takes most of this time (often 300 ms to 1.5 s).
- 99.95% availability, with graceful degradation. For example, accept the order and charge later for trusted customers.
- Peak load: flash sales bring 10-50x normal traffic.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Orders/day | 2M (≈ 23/s avg) |
| Peak (sale) | 50x → ~1,200 orders/s |
| Inventory reservations | ~3 line items per order → 3,600 conditional updates/s at peak, focused on a few hot SKUs |
| Payment calls | 1 auth + 1 capture per order; provider rate limits apply |
| Order storage | 2M × ~5 KB × 365 ≈ 3.6 TB/year, including lines and history |

The hard part is not general throughput. It is **contention on a few popular SKUs** and the **latency of the external provider**.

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

`expectedTotal` protects the user from a price change between page load and click. A 3-D Secure challenge returns a `requires_action` status with a redirect URL. The saga then waits for the provider's callback.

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

We store the state explicitly, so the saga can resume after a crash. A recovery job scans for orders stuck in non-terminal states past a deadline. It then drives them forward or runs the compensations.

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

A sweeper releases `HELD` reservations that are past `expires_at`.

**Flash sale**: say one SKU gets 5k reservations/s. That means 5k updates on one row, and its row lock runs them one at a time. You have a few options. You can pre-load the count into Redis and decrement it atomically (`DECRBY` guarded by a Lua check), then persist asynchronously. You can split the stock into N buckets (`sku#0..N-1`). Or you can put buyers in a virtual queue. With Redis, Redis becomes the gatekeeper and the database stays the source of truth. You reconcile the two afterwards.

### Payment: authorize, capture, and the unknown outcome

- **Authorize** at checkout (this reserves the funds). **Capture** at shipment. Authorizations expire (often after about 7 days for cards), so very late shipments need a new authorization.
- Send **our own idempotency key** (for example, `orderId + attempt`) to the provider. Then a retried request can't create a second charge.
- **A timeout is not a failure.** The provider may have approved the payment. Mark the order `PAYMENT_PENDING` and query the provider's status by key. The signed webhook has the final word. Only compensate when the provider says the attempt definitely failed.
- Webhooks are at-least-once, and they may arrive out of order. Dedupe them by event id, and only move the state machine forward.

### Transactional outbox

You write the order row and the "event to publish" in **one local transaction**. A relay then publishes the event to Kafka. The relay can be Debezium CDC on the outbox table, or a poller that uses `SELECT ... FOR UPDATE SKIP LOCKED`. This removes the dual-write problem, where the DB commit succeeds but the Kafka send fails (or the other way around). Consumers dedupe by event id. So you get an effectively-once result on top of at-least-once delivery.

### Orchestration vs choreography

| | Orchestration | Choreography |
|---|---|---|
| Control | a central orchestrator owns the flow | services react to each other's events |
| Visibility | one place to see state and timeouts | the flow is spread across services |
| Coupling | the orchestrator knows all participants | looser |
| Fit | **core checkout** (money, SLAs) | side effects: email, loyalty points, analytics |

Tools: a hand-written state machine in the order service is fine. Temporal or AWS Step Functions give you durable timers and retries out of the box.

## 7. Production story

During a Black Friday sale, the provider's p99 latency jumped to 25 s. Our HTTP client timeout was 10 s. The old code treated a timeout as a decline. It released the stock and showed "payment failed". Users tried again, and some were charged twice: once for the order we had cancelled. Here is what we fixed. A timeout now moves the order to `PAYMENT_PENDING` and shows a "we are confirming your payment" page. A resolver polls the provider by idempotency key. The webhook handler became the authority. And any authorization we find for a cancelled order is voided automatically. Finally, a daily reconciliation job compares our ledger to the provider's settlement file. It found the last 0.01% of mismatches.

## 8. Trade-offs

| Decision | Choice | Cost |
|---|---|---|
| Consistency | saga, eventual | users can see temporary states |
| Reservation timing | reserve before payment | abandoned checkouts hold stock (the TTL limits this) |
| Capture timing | capture at shipment | re-auth for late shipments, extra provider calls |
| Sync vs async response | sync fast path + async fallback | the client must handle 202 + polling |

## Common follow-ups

- **"Why not 2PC/XA?"** The provider doesn't take part in it. It blocks when something fails. And it ties the availability of all services together.
- **"How do you keep prices consistent?"** Copy prices, discounts and tax into the order when you create it. Never read the catalog again later.
- **"What if the orchestrator crashes in the middle of a saga?"** State is saved after each step. On restart, a recovery job resumes the non-terminal orders. Each step is idempotent, so running it again is safe.
- **"What about fraud checks?"** Add a risk-scoring step before authorization. Manual review becomes one of the states.

## Pitfalls

- Treating a payment timeout as a decline.
- Reading the stock, checking it in Java, then writing (lost updates and overselling).
- Publishing events outside the DB transaction (dual writes).
- Storing money as `double`. Use minor units, or `BigDecimal` with a currency.
- Having no reconciliation job. Your records and the provider's will always drift apart.
- Compensations that are not idempotent. Then a retried "release" frees the stock twice.
