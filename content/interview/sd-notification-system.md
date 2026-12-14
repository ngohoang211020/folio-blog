---
title: Design a notification system (email, SMS, push) that sends millions of messages per day.
topic: system-design
kind: concept
difficulty: medium
tags: [queues, kafka, idempotency, notifications, retries, priority]
order: 30
spokenAnswer: >-
  I would treat it as a pipeline with clear stages. Producers, like the order or auth service, either call a
  notification API or publish a domain event. The notification service validates the request. It looks up the user's
  preferences, opt outs and quiet hours, and picks the channels. It renders the template in the user's language. Then
  it writes one message per channel to Kafka. I split topics by channel and by priority. That way, a password reset
  code never waits behind a ten million user marketing campaign. Channel workers consume the messages, call providers
  like SES, Twilio, FCM or APNs, and record the status. Delivery is at least once. So every message carries a
  notification ID, and workers check a dedupe store before they send. This keeps retries from sending duplicates.
  Transient errors get exponential backoff with jitter through retry topics. Permanent errors go to a dead letter
  topic, with tools to replay them. Each provider has a circuit breaker, its own rate limit, and a fallback provider
  for critical traffic. Users get per user frequency caps. And we process provider callbacks for bounces, invalid
  tokens and unsubscribes. The average is a few hundred messages per second, with big campaign spikes. The system
  scales by adding partitions and stateless workers.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A notification system is a **multi-stage, asynchronous pipeline**. It goes like this: accept, then enrich (preferences, templates), then **queue per channel and priority**, then **channel workers**, then external providers, then **delivery tracking**. The interesting problems are these. **Isolation**: OTPs must not wait behind campaigns. **At-least-once without duplicates**: you need idempotency. **Provider failures and rate limits**: you need backoff, circuit breakers and failover. And **respecting the user**: preferences, quiet hours, frequency caps, and legal unsubscribe.

## 1. Requirements

**Functional**
- Channels: email, SMS, mobile push, and an in-app inbox (optionally webhooks and chat apps).
- Transactional messages (OTP, receipt, shipping update) and bulk or marketing messages (campaigns to segments).
- Templates with localization and personalization.
- User preferences per category and channel, quiet hours, and unsubscribe.
- Status tracking: queued, sent, delivered, bounced, opened.
- Scheduling ("send at 9am in the user's timezone").

**Non-functional**
- 50M notifications/day. Campaigns burst to 10M within an hour.
- OTP end-to-end latency p99 < 5 s, even during campaigns.
- No lost transactional messages. Duplicates must be rare.
- Provider-agnostic. The system must survive provider outages.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Average rate | 50M / 86,400 ≈ **580/s** |
| Campaign burst | 10M/h ≈ **2,800/s** sustained, more if provider limits allow |
| Message record | ~1 KB (metadata + a reference to the rendered payload) |
| Status storage | 50M × 1 KB ≈ 50 GB/day; keep 30-90 days hot, archive to S3 |
| Device tokens | 100M users × ~1.5 devices |

Provider limits are often the real ceiling. SES accounts have per-second send quotas. SMS throughput is limited per sender number or short code. And push services throttle senders that push too hard.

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

At this write rate, delivery status fits well in Cassandra/DynamoDB (partitioned by notification or by user). A partitioned Postgres table also works. Use time-based partitions and drop old partitions for retention.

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

The key split: **high-priority and low-priority topics, each with its own consumer group and worker pool**. Kafka has no native message priority, so separate topics give you the isolation. RabbitMQ does have priority queues. Still, separate queues are easier to reason about.

## 6. Deep dives

### Idempotency and duplicate suppression

Delivery is at-least-once. A worker may send a message, then crash before it commits its offset. The message then gets delivered again. So we use two layers:

1. **API level**: `Idempotency-Key` is unique in `notification`. A producer retry doesn't create a second notification.
2. **Send level**: before you call a provider, claim `(notificationId, channel)` in a dedupe store.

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

A tiny window is still left. The provider accepts the message, and the worker crashes before it records that. A duplicate is possible here. Some providers accept their own idempotency token, which closes this gap. For SMS OTPs, a rare duplicate is fine. A missing OTP is not.

### Retries without blocking the partition

If you retry in-line, every message behind the failing one is blocked. Instead, publish failed messages to **delayed retry topics** (for example 1 min, 10 min, 1 h). Their consumers wait until the message's due time. After the last tier, the message moves to the DLQ. Spring Kafka's `@RetryableTopic` does this pattern for you. Classify your errors. 4xx-like errors (invalid number, unregistered push token) are permanent. 5xx errors, timeouts and throttling are transient.

### Provider resilience

| Concern | Mechanism |
|---|---|
| Provider outage | a circuit breaker per provider (Resilience4j); fail over to a secondary for HIGH priority |
| Provider rate limits | a token bucket per provider account in the workers; respect 429 / throttling responses |
| Slow provider | timeouts and a bulkhead (a separate thread pool / virtual threads per provider) |
| Cost | send bulk SMS through a cheaper provider, and OTPs through the most reliable one |

### Respecting users

- **Preferences**: check them at enqueue time and again at send time. The user may unsubscribe in between.
- **Quiet hours** and timezone: low-priority messages are delayed into a scheduled store. Transactional ones skip this.
- **Frequency caps**: for example, at most 3 marketing pushes/day per user, using a sliding window counter in Redis.
- **Compliance**: unsubscribe links and the `List-Unsubscribe` header. Large mailbox providers now expect one-click unsubscribe from bulk senders. Also keep consent records for SMS, and suppression lists for hard bounces and complaints.
- **Invalid push tokens**: FCM/APNs report unregistered tokens. Delete them, or you waste throughput.

### Campaign fan-out

A campaign to 10M users must not be one giant transaction. The scheduler pages through the segment (keyset pagination) and emits batches of user IDs. The notification service expands each batch into messages on the `*.low` topics. Throttle the fan-out to match the provider's capacity. Otherwise messages just pile up and get old.

## 7. Production story

A marketing push to 8M users went to the same topic as the OTP codes. Consumer lag hit 40 minutes. Login OTPs expired before they arrived, and support tickets exploded. The fix was structural. We split `high` and `low` topics, each with its own worker pool. We added a quota on the campaign fan-out rate. And we added an SLO alert on "age of oldest message" in the high topic. Since then, campaigns can lag by an hour and nobody notices. OTP p99 stays around 3 s.

## 8. Trade-offs

| Decision | Choice | Alternative |
|---|---|---|
| Broker | Kafka (throughput, replay) | SQS (simpler, with per-message delay and DLQ built in) |
| Priority | separate topics | one queue with a priority field (head-of-line blocking) |
| Delivery semantics | at-least-once + dedupe | at-most-once (lose messages on a crash) |
| Rendering | at enqueue time | at send time (fresher data, more load on the hot path) |

## Common follow-ups

- **"How do you guarantee ordering?"** Partition by user ID when order matters (for example, "shipped" before "delivered"). But it's usually better to make each message self-contained.
- **"How do you track opens and clicks?"** For email, use tracking pixels and redirect links. Open tracking is unreliable because of privacy protections. For push, use delivery receipts from SDK callbacks.
- **"How do you test templates?"** Use template versioning, a preview API, and snapshot tests per locale.
- **"What's the in-app inbox?"** A per-user store (partitioned by user, sorted by time). Add a WebSocket/SSE push for users who are online.

## Pitfalls

- One shared queue for OTPs and campaigns.
- Retrying in-line inside the consumer, which blocks the partition.
- No dedupe, so a consumer rebalance re-sends thousands of messages.
- Ignoring hard bounces and complaints. This hurts sender reputation for everyone.
- Sending marketing at 3am local time because the scheduler used UTC.
