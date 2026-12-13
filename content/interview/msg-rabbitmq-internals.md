---
title: Explain RabbitMQ exchanges, acknowledgements, prefetch and dead-letter exchanges.
topic: messaging
kind: concept
difficulty: medium
tags: [rabbitmq, amqp, dlq, quorum-queues, publisher-confirms, prefetch, spring-amqp]
order: 20
spokenAnswer: >-
  In RabbitMQ producers never write to a queue directly. They publish to an exchange with a routing key, and bindings
  decide which queues get a copy. A direct exchange matches the key exactly, a topic exchange matches patterns like
  order dot star or order dot hash, fanout copies to every bound queue, and headers matches on message headers. On the
  consumer side I use manual or container managed acknowledgements. The broker keeps each delivered message as unacked
  until I ack it, and if my channel or connection dies, it is requeued and redelivered with the redelivered flag, so
  processing has to be idempotent. Prefetch, set with basic qos, caps how many unacked messages a consumer can hold. A low
  value spreads work fairly and protects memory, a higher value gives throughput. Something like ten to fifty is typical,
  and one for long uneven jobs. Messages that are rejected without requeue, expire through a TTL, exceed a queue length
  limit, or on quorum queues exceed the delivery limit, are routed to a dead letter exchange. I use that for delayed
  retries and for parking poison messages. For durability end to end I combine quorum queues, persistent messages,
  publisher confirms on the producer side, and acks after processing on the consumer side.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

RabbitMQ implements AMQP 0-9-1 (and AMQP 1.0 natively since 4.0). The mental model is **producer → exchange → bindings → queue → consumer**, with reliability coming from three handshakes:

1. **Publisher confirms**: the broker tells the producer "I have safely stored this message".
2. **Consumer acks**: the consumer tells the broker "I have processed this, you may delete it".
3. **Dead lettering**: what happens to messages that cannot be processed or delivered.

Prefetch is the flow-control knob between the broker and consumers.

## Exchanges and routing

| Exchange type | Routing rule | Example |
|---|---|---|
| `direct` | routing key equals binding key | `payment.capture` to the capture queue |
| `topic` | dot-separated patterns, `*` = one word, `#` = zero or more words | `order.*.eu` or `order.#` |
| `fanout` | every bound queue gets a copy, key ignored | cache invalidation broadcast |
| `headers` | match on headers (`x-match: all` or `any`) | route by `tenant` and `region` |
| default (`""`) | direct exchange where key = queue name | quick point-to-point |

If a message matches no binding it is **silently dropped** unless the producer sets `mandatory=true` (the broker returns it) or the exchange has an **alternate exchange** configured. That is worth saying in an interview: lost messages are often unroutable ones.

```mermaid
flowchart LR
  P["Producer"] -->|"key order.created.eu"| X{{"orders topic exchange"}}
  X -->|"order.created.*"| Q1[("order-fulfilment")]
  X -->|"order.#"| Q2[("audit")]
  X -->|"no match"| AE{{"alternate exchange"}} --> UQ[("unroutable")]
  Q1 --> C["Consumer, prefetch 20"]
  Q1 -.->|"reject, TTL, overflow, delivery-limit"| DLX{{"dead-letter exchange"}} --> DLQ[("order-fulfilment.dlq")]
```

## Queue types (know these for RabbitMQ 3.13 / 4.x)

| Type | Replication | Use it for |
|---|---|---|
| Classic | single node (mirroring was deprecated and **removed in 4.0**) | transient or non-critical data, high churn temporary queues |
| **Quorum** | Raft across 3 or 5 nodes, majority commit | the default for durable business queues; has poison-message delivery limit |
| Stream | replicated append-only log, non-destructive reads, offsets | replay, large fan-out, Kafka-like use cases |

Quorum queues trade some latency and memory for safety: a publish is confirmed only after a majority of replicas have written it. Since RabbitMQ 4.0 they have a default `delivery-limit` of 20, after which a message is dropped or dead-lettered, which protects you from infinite redelivery loops.

## Acknowledgements under the hood

Each delivery on a channel carries a monotonically increasing **delivery tag**. The broker keeps the message in the queue in an *unacked* state until:

- `basic.ack(tag, multiple)` removes it. `multiple=true` acks all tags up to that one, which is a cheap throughput trick.
- `basic.nack(tag, multiple, requeue)` or `basic.reject(tag, requeue)`: with `requeue=true` it goes back to the queue (often near the head, so a poison message can spin hot); with `requeue=false` it is dead-lettered or discarded.
- The channel or connection closes: every unacked message is requeued and redelivered with `redelivered=true`.

There is also a **consumer timeout** (default 30 minutes): if a delivery stays unacked longer, the broker closes the channel. Long-running jobs should either ack early and track progress elsewhere, or raise the timeout per queue.

Auto-ack mode (`autoAck=true` at the AMQP level) means the broker forgets the message as soon as it is written to the socket. If the consumer crashes, the message is lost. Note that Spring AMQP's `AcknowledgeMode.AUTO` is different: the *container* acks after your listener returns successfully and nacks on exception, which is usually what you want.

## Prefetch (basic.qos)

Prefetch is the maximum number of unacked messages the broker will push to a consumer (per consumer in RabbitMQ's interpretation of `global=false`).

- **Too low (1)**: perfectly fair dispatch, but each message costs a network round trip before the next arrives. Fine for jobs that take seconds.
- **Too high or unlimited**: one fast-connecting consumer hoards thousands of messages, others sit idle, and the consumer's memory grows. A crashed consumer then triggers a large redelivery burst.
- **Rule of thumb**: prefetch ≈ throughput per consumer × round-trip time, then load test. Typical 10–50; Spring AMQP defaults to 250, which is fine for fast handlers but too high for slow ones.

## Dead-letter exchanges and retries

A queue declared with `x-dead-letter-exchange` (and optionally `x-dead-letter-routing-key`) republishes messages there when they are rejected with `requeue=false`, expire (message or queue TTL), are dropped by `x-max-length` overflow (`reject-publish-dlx` or `drop-head`), or exceed the quorum `delivery-limit`. The broker adds an `x-death` header with the reason, original queue and a count, which you can read to cap retries.

**Delayed retry without a plugin**: route failures to a wait queue that has a TTL and whose DLX points back at the main exchange. Several wait queues (5 s, 30 s, 5 min) give exponential back-off. After N attempts (from `x-death`), route to a parking-lot queue for humans.

```mermaid
stateDiagram-v2
    [*] --> Ready
    Ready --> Unacked: delivered to consumer
    Unacked --> [*]: ack
    Unacked --> Ready: nack requeue=true or channel closed
    Unacked --> DeadLettered: reject requeue=false
    Ready --> DeadLettered: TTL expired or overflow
    DeadLettered --> Waiting: retry queue with TTL
    Waiting --> Ready: TTL expires, DLX back to main
    DeadLettered --> Parked: x-death count over limit
```

## Spring Boot 3 configuration

```yaml
spring:
  rabbitmq:
    publisher-confirm-type: correlated   # async confirms with correlation data
    publisher-returns: true              # get unroutable messages back
    template:
      mandatory: true
    listener:
      simple:
        acknowledge-mode: manual
        prefetch: 20
        default-requeue-rejected: false  # exceptions dead-letter instead of hot-looping
```

```java
@Configuration
class RabbitTopology {
    @Bean TopicExchange orders() { return new TopicExchange("orders"); }
    @Bean DirectExchange dlx()    { return new DirectExchange("orders.dlx"); }

    @Bean Queue fulfilment() {
        return QueueBuilder.durable("order-fulfilment")
            .quorum()                                    // Raft-replicated
            .deliveryLimit(5)                            // poison-message guard
            .deadLetterExchange("orders.dlx")
            .deadLetterRoutingKey("order-fulfilment.dlq")
            .build();
    }
    @Bean Queue dlq() { return QueueBuilder.durable("order-fulfilment.dlq").quorum().build(); }

    @Bean Binding b1() { return BindingBuilder.bind(fulfilment()).to(orders()).with("order.created.*"); }
    @Bean Binding b2() { return BindingBuilder.bind(dlq()).to(dlx()).with("order-fulfilment.dlq"); }
}

@Component
class FulfilmentListener {
    @RabbitListener(queues = "order-fulfilment")
    void onMessage(OrderCreated evt, Channel ch,
                   @Header(AmqpHeaders.DELIVERY_TAG) long tag) throws IOException {
        try {
            handler.handle(evt);                 // idempotent: dedupe on evt.id()
            ch.basicAck(tag, false);
        } catch (TransientFailure e) {
            ch.basicNack(tag, false, true);      // let delivery-limit bound the retries
        } catch (Exception e) {
            ch.basicReject(tag, false);          // straight to DLX
        }
    }
}
```

Producer side: with correlated confirms, `rabbitTemplate.convertAndSend(exchange, key, msg, new CorrelationData(id))` and then check `correlationData.getFuture().get(5, SECONDS).isAck()`, or handle confirms asynchronously with a callback. Combine with an outbox if the message must be atomic with a DB write.

## Production story

An invoicing consumer used `requeue=true` on every exception. One malformed message (a null currency) failed instantly, went back to the head of a classic queue, failed again, thousands of times per second. CPU on the broker spiked, the queue stopped progressing, and alerts only showed "queue depth growing". The fix: migrate to a quorum queue with a delivery limit, set `default-requeue-rejected: false`, classify exceptions into transient (retry with back-off via TTL wait queues) versus permanent (DLQ immediately), and add an alert on DLQ depth with a small replay tool for operators.

## Common follow-ups

- **How do you guarantee ordering?** A single queue delivers FIFO, but multiple consumers or requeues break it. Use `x-single-active-consumer`, or a consistent-hash exchange to shard by key with one consumer per shard.
- **Exactly once?** No. At-least-once plus idempotent consumers (dedupe table keyed by message id).
- **Persistent messages on a classic queue enough?** Only if the queue is durable and the producer uses confirms; without confirms the message might be in the socket buffer when the broker dies.
- **What happens when memory or disk alarms fire?** The broker blocks publishing connections (`connection.blocked`) until resources recover. Producers should handle it, not time out silently.
- **Lazy queues?** In 3.12+ classic queues v2 behave like lazy queues by default, paging to disk instead of holding everything in RAM.

## Pitfalls

- Auto-ack at the AMQP level for important work.
- Unbounded or very high prefetch with slow handlers.
- `requeue=true` on permanent errors (hot loops).
- Forgetting `mandatory` or an alternate exchange, then wondering where messages went.
- Long transactions holding messages unacked past the consumer timeout.
- Opening a new connection per publish; connections are expensive, reuse them and use one channel per thread.
- Huge queues as a database. RabbitMQ is happiest when queues are short.
