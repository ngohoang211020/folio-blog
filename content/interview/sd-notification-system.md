---
title: Design a notification system (email, SMS, push) that sends millions of messages per day.
topic: system-design
kind: concept
difficulty: medium
tags: [queues, kafka, idempotency]
order: 30
spokenAnswer: >-
  Producers like the order service call a notification API or publish an event. The notification service validates the
  request, checks user preferences and opt-outs, renders a template, and puts a message on a per-channel queue, for
  example Kafka topics for email, SMS and push. Channel workers consume and call third-party providers like SES, Twilio
  or FCM, with retries and exponential backoff, a dead letter queue for permanent failures, and circuit breakers per
  provider with failover to a backup provider. Each notification has an idempotency key so retries don't send duplicates,
  and we store status for tracking and delivery receipts. Rate limiting per user prevents spamming, and priority queues
  keep OTP codes fast even when a marketing campaign is flooding the system.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
flowchart LR
  S[Services] -->|event / API| N[Notification service]
  N --> P[(Preferences & templates)]
  N --> Q1[[email topic]] & Q2[[sms topic]] & Q3[[push topic]]
  Q1 --> W1[Email workers] --> SES
  Q2 --> W2[SMS workers] --> Twilio
  Q3 --> W3[Push workers] --> FCM/APNs
  W1 & W2 & W3 --> L[(Delivery log)]
  W1 & W2 & W3 -. failures .-> DLQ[[DLQ]]
```

## Key decisions
- **Priority separation**: transactional (OTP, receipts) vs marketing on different topics/consumer groups.
- **Idempotency**: `notificationId` dedupe store (Redis `SET NX` with TTL) → at-least-once delivery without duplicates.
- **Retries**: exponential backoff + jitter; retry topics; DLQ + replay tooling.
- **Provider resilience**: circuit breaker per provider, failover, provider rate limits.
- **User experience**: preferences, quiet hours, per-user rate limits, unsubscribe compliance.
- **Scale**: stateless workers scale with partitions; template rendering cached.
