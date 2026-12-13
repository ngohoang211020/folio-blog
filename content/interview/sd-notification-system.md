---
title: Design a notification system (email, SMS, push) that sends millions of messages per day.
topic: system-design
kind: concept
difficulty: medium
tags: [queues, kafka, idempotency, notifications, retries, priority]
order: 30
spokenAnswer: >-
  I'd treat it as a pipeline with clear stages. Producers, like the order or auth service, either call a notification
  API or publish a domain event. The notification service validates the request, resolves the user's preferences, opt
  outs and quiet hours, picks channels, renders the template in the user's language, and writes one message per channel
  to Kafka. I separate topics by channel and by priority, so a password reset OTP never waits behind a ten million user
  marketing campaign. Channel workers consume, call providers like SES, Twilio, FCM or APNs, and record status. Delivery
  is at least once, so every message carries a notification ID and workers check a dedupe store before sending, which
  keeps retries from sending duplicates. Transient errors get exponential backoff with jitter through retry topics,
  permanent ones go to a dead letter topic with replay tooling. Each provider has a circuit breaker, its own rate limit,
  and a fallback provider for critical traffic. Users get per-user frequency caps, and we process provider callbacks for
  bounces, invalid tokens and unsubscribes. With a few hundred messages per second on average and big campaign spikes,
  the system scales by adding partitions and stateless workers.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A notification system is a **multi-stage, asynchronous pipeline**: accept → enrich (preferences, templates) → **queue per channel and priority** → **channel workers** → external providers → **delivery tracking**. The interesting problems are **isolation** (OTPs must not wait behind campaigns), **at-least-once without duplicates** (idempotency), **provider failures and rate limits** (backoff, circuit breakers, failover), and **respecting the user** (preferences, quiet hours, frequency caps, legal unsubscribe).

## 1. Requirements

**Functional**
- Channels: email, SMS, mobile push, in-app inbox (optionally webhooks, chat apps).
- Transactional (OTP, receipt, shipping update) and bulk/marketing (campaigns to segments).
- Templates with localization and personalization.
- User preferences per category and channel, quiet hours, unsubscribe.
- Status tracking: queued, sent, delivered, bounced, opened.
- Scheduling ("send at 9am in the user's timezone").

**Non-functional**
- 50M notifications/day; campaigns burst to 10M within an hour.
- OTP end-to-end latency p99 < 5 s even during campaigns.
- No lost transactional messages; duplicates must be rare.
- Provider-agnostic, survivable provider outages.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Average rate | 50M / 86,400 ≈ **580/s** |
| Campaign burst | 10M/h ≈ **2,800/s** sustained, more if allowed by provider limits |
| Message record | ~1 KB (metadata + rendered payload reference) |
| Status storage | 50M × 1 KB ≈ 50 GB/day; keep 30-90 days hot, archive to S3 |
| Device tokens | 100M users × ~1.5 devices |

Provider limits are often the real ceiling: SES accounts have per-second send quotas, SMS throughput is limited per sender number or short code, and push services throttle aggressive senders.

## 3. API

```http
POST /v1/notifications
Idempotency-Key: order-981-shipped
{
  "userId": "u_42",
  "category": "ORDER_UPDATES",          // maps to preference settings
  "template": "order_shipped",
  "data": { "orderId": "o_981", "carrier": "DHL", "eta": "2026-12-15" },
  "priority": "HIGH",                    // HIGH = transactional, LOW = marketing
  "channels": ["PUSH", "EMAIL"]          // optional override; default from preferences
}
→ 202 Accepted { "notificationId": "n_7f3..." }

POST /v1/campaigns      { "segmentId": "...", "template": "...", "sendAt": "...", "localTime": true }
GET  /v1/notifications/{id}   → per-channel status
```

## 4. Data model

```sql
CREATE TABLE notification (
  id               UUID PRIMARY KEY,
  idempotency_key  TEXT UNIQUE,
  user_id          UUID NOT NULL,
  category         TEXT NOT NULL,
  template         TEXT NOT NULL,
  priority         TEXT NOT NULL,
  created_at       TIMESTAMPTZ NOT NULL
);
CREATE TABLE delivery (                -- one row per channel attempt
  notification_id  UUID,
  channel          TEXT,
  status           TEXT,               -- QUEUED, SENT, DELIVERED, FAILED, SUPPRESSED
  provider         TEXT,
  provider_msg_id  TEXT,
  attempts         INT,
  updated_at       TIMESTAMPTZ,
  PRIMARY KEY (notification_id, channel)
);
-- preferences: user_id, category, channel, enabled, quiet_hours, timezone, locale
-- devices: user_id, platform, push_token, last_seen
```

At this write rate, delivery status fits well in Cassandra/DynamoDB (partitioned by notification or user) or a partitioned Postgres table with time-based partitions and drop-old-partition retention.

## 5. Architecture

```mermaid
flowchart LR
  P[Producer services] -->|API or domain event| N[Notification service]
  N --> PREF[(Preferences, devices)]
  N --> TPL[(Templates)]
  N --> H1[["email.high / email.low"]]
  N --> H2[["sms.high / sms.low"]]
  N --> H3[["push.high / push.low"]]
  CAMP[Campaign scheduler] --> N
  H1 --> WE[Email workers] --> SES[SES / backup ESP]
  H2 --> WS[SMS workers] --> TW[Twilio / backup]
  H3 --> WP[Push workers] --> FCM[FCM / APNs]
  WE --> RT[["retry topics 1m, 10m, 1h"]]
  RT --> WE
  WE -. permanent failure .-> DLQ[[DLQ]]
  WE --> ST[(Delivery status)]
  CB[Provider callbacks / webhooks] --> ST
```

Key separation: **high-priority and low-priority topics with independent consumer groups and worker pools**. Kafka has no native message priority; separate topics give you isolation. If you use RabbitMQ, priority queues exist but separate queues are still simpler to reason about.

## 6. Deep dives

### Idempotency and duplicate suppression

Delivery is at-least-once: a worker may send, then crash before committing its offset, and the message gets redelivered. Two layers:

1. **API level**: `Idempotency-Key` unique in `notification`, so a producer retry doesn't create a second notification.
2. **Send level**: before calling a provider, claim `(notificationId, channel)` in a dedupe store.

```java
@KafkaListener(topics = "email.high", groupId = "email-workers-high", concurrency = "12")
public void onEmail(EmailMessage msg, Acknowledgment ack) {
    String dedupeKey = "sent:" + msg.notificationId() + ":EMAIL";
    // SET NX with TTL: only the first attempt proceeds; 7 days covers any realistic redelivery
    Boolean first = redis.opsForValue().setIfAbsent(dedupeKey, "1", Duration.ofDays(7));
    if (Boolean.FALSE.equals(first)) { ack.acknowledge(); return; }

    try {
        SendResult r = emailProvider.send(msg);            // circuit breaker + timeout inside
        deliveries.markSent(msg.notificationId(), "EMAIL", r.providerMessageId());
        ack.acknowledge();
    } catch (TransientProviderException e) {
        redis.delete(dedupeKey);                           // allow the retry to send
        retryPublisher.scheduleRetry(msg, e);              // to email.retry.1m / 10m / 1h
        ack.acknowledge();
    } catch (PermanentProviderException e) {                // invalid address, hard bounce
        deliveries.markFailed(msg.notificationId(), "EMAIL", e.getMessage());
        suppressionList.add(msg.recipient());              // never send to it again
        ack.acknowledge();
    }
}
```

There's still a tiny window (provider accepted, worker crashed before recording) where a duplicate is possible; some providers accept an idempotency token of their own, which closes it. For SMS OTPs, a rare duplicate is acceptable; a missing OTP is not.

### Retries without blocking the partition

Retrying in-line blocks every message behind the failing one. Instead, publish failed messages to **delayed retry topics** (e.g. 1 min, 10 min, 1 h) whose consumers wait until the message's due time; after the last tier, move to the DLQ. Spring Kafka's `@RetryableTopic` automates this pattern. Classify errors: 4xx-like (invalid number, unregistered push token) are permanent, 5xx/timeouts/throttling are transient.

### Provider resilience

| Concern | Mechanism |
|---|---|
| Provider outage | circuit breaker per provider (Resilience4j), failover to secondary for HIGH priority |
| Provider rate limits | token bucket per provider account in workers; respect 429 / throttling responses |
| Slow provider | timeouts, bulkhead (separate thread pool / virtual threads per provider) |
| Cost | route bulk SMS to cheaper provider, OTPs to the most reliable |

### Respecting users

- **Preferences** checked at enqueue time and again at send time (user may unsubscribe in between).
- **Quiet hours** and timezone: low-priority messages get delayed into a scheduled store; transactional ones bypass.
- **Frequency caps**: e.g. at most 3 marketing pushes/day per user, a sliding window counter in Redis.
- **Compliance**: unsubscribe links, `List-Unsubscribe` header (one-click unsubscribe is now expected by large mailbox providers for bulk senders), consent records for SMS, suppression lists for hard bounces and complaints.
- **Invalid push tokens**: FCM/APNs report unregistered tokens; delete them or you waste throughput.

### Campaign fan-out

A campaign to 10M users must not be one giant transaction. The scheduler pages through the segment (keyset pagination), emits batches of user IDs, and the notification service expands each into messages on `*.low` topics. Throttle the fan-out to the provider's capacity, otherwise messages just pile up and age.

## 7. Production story

A marketing push to 8M users was published to the same topic as OTP codes. Consumer lag hit 40 minutes; login OTPs expired before arriving and support tickets exploded. The fix was structural: separate `high` and `low` topics with dedicated worker pools, a quota on campaign fan-out rate, and an SLO alert on "age of oldest message" in the high topic. Since then campaigns can lag by an hour without anyone noticing, and OTP p99 stays around 3 s.

## 8. Trade-offs

| Decision | Choice | Alternative |
|---|---|---|
| Broker | Kafka (throughput, replay) | SQS (simpler, per-message delay and DLQ built in) |
| Priority | separate topics | single queue with priority field (head-of-line blocking) |
| Delivery semantics | at-least-once + dedupe | at-most-once (lose messages on crash) |
| Rendering | at enqueue time | at send time (fresher data, more load on hot path) |

## Common follow-ups

- **"How do you guarantee ordering?"** Partition by user ID when order matters (e.g. "shipped" before "delivered"), but it's usually better to make each message self-contained.
- **"How do you track opens and clicks?"** Tracking pixels and redirect links for email (open tracking is unreliable due to privacy protections); push delivery receipts via SDK callbacks.
- **"How do you test templates?"** Template versioning, preview API, snapshot tests per locale.
- **"What's the in-app inbox?"** A per-user store (partitioned by user, sorted by time) plus a WebSocket/SSE push for online users.

## Pitfalls

- One shared queue for OTPs and campaigns.
- Retrying in-line inside the consumer, blocking the partition.
- No dedupe, so a consumer rebalance re-sends thousands of messages.
- Ignoring hard bounces and complaints, which damages sender reputation for everyone.
- Sending marketing at 3am local time because the scheduler used UTC.
