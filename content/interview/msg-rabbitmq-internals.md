---
title: Explain RabbitMQ exchanges, acknowledgements, prefetch and dead-letter exchanges.
topic: messaging
kind: concept
difficulty: medium
tags: [rabbitmq, amqp, dlq]
order: 20
spokenAnswer: >-
  Producers never write to queues directly; they publish to an exchange with a routing key. A direct exchange routes on
  exact key, topic on patterns like order dot star, fanout to all bound queues, and headers on message headers. Consumers
  should use manual acknowledgements: ack after successful processing, nack or reject on failure. Unacked messages are
  redelivered if the consumer dies, so processing must be idempotent. Prefetch, the basic QoS setting, limits how many
  unacked messages a consumer holds, which balances load across consumers and protects memory. Messages that are rejected
  without requeue, expire by TTL, or overflow a queue go to a dead-letter exchange, which I use for retries with delay and
  for parking poison messages. For durability: durable quorum queues, persistent messages and publisher confirms.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
flowchart LR
  P[Producer] -->|routing key order.created| X{{topic exchange}}
  X -->|order.*| Q1[(order-service queue)]
  X -->|#| Q2[(audit queue)]
  Q1 --> C[Consumer · manual ack · prefetch 20]
  Q1 -. reject / TTL / overflow .-> DLX{{dead-letter exchange}} --> DLQ[(order.dlq)]
```

| Concept | Guidance |
|---|---|
| Acks | manual ack after processing; `requeue=false` on permanent errors |
| Prefetch (`basic.qos`) | 10–50 typical; 1 for long, uneven jobs |
| Durability | quorum queues + persistent messages + **publisher confirms** |
| Retry | DLX + TTL "wait queue" → back to main queue (exponential delays) |
| Poison message | max retries via `x-death` header → parking lot queue |
| Ordering | single active consumer if strict ordering matters |

```java
@RabbitListener(queues = "order.created", ackMode = "MANUAL")
void onMessage(OrderCreated evt, Channel ch, @Header(AmqpHeaders.DELIVERY_TAG) long tag) throws IOException {
    try { handler.handle(evt); ch.basicAck(tag, false); }
    catch (PermanentFailure e) { ch.basicReject(tag, false); }      // → DLX
}
```
