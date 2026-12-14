---
title: Explain RabbitMQ exchanges, acknowledgements, prefetch and dead-letter exchanges.
topic: messaging
kind: concept
difficulty: medium
tags: [rabbitmq, amqp, dlq, quorum-queues, publisher-confirms, prefetch, spring-amqp]
order: 20
spokenAnswer: >-
  In RabbitMQ, producers never write to a queue directly. They publish to an exchange with a routing key, and bindings
  decide which queues get a copy. A direct exchange matches the key exactly. A topic exchange matches patterns, like
  order dot star or order dot hash. Fanout copies to every bound queue. And headers matches on message headers. On the
  consumer side, I use manual or container managed acknowledgements. The broker marks each delivered message as unacked
  until I ack it. If my channel or connection dies, the message is requeued and delivered again with the redelivered
  flag. So processing has to be idempotent. Prefetch, set with basic qos, caps how many unacked messages a consumer can
  hold. A low value spreads work fairly and protects memory. A higher value gives more throughput. Something like ten
  to fifty is typical, and one for long, uneven jobs. Some messages go to a dead letter exchange. That happens when they
  are rejected without requeue, expire through a TTL, go over a queue length limit, or, on quorum queues, go over the
  delivery limit. I use that for delayed retries and for parking poison messages. For durability end to end, I combine
  quorum queues, persistent messages, publisher confirms on the producer side, and acks after processing on the
  consumer side.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

RabbitMQ implements AMQP 0-9-1, and since 4.0 it also speaks AMQP 1.0 natively. The mental model is **producer → exchange → bindings → queue → consumer**. Reliability comes from three handshakes:

1. **Publisher confirms**: the broker tells the producer "I have stored this message safely".
2. **Consumer acks**: the consumer tells the broker "I have processed this, you may delete it".
3. **Dead lettering**: this decides what happens to messages that cannot be processed or delivered.

Prefetch is the flow-control knob between the broker and its consumers.

## Exchanges and routing

| Exchange type | Routing rule | Example |
|---|---|---|
| `direct` | the routing key equals the binding key | `payment.capture` to the capture queue |
| `topic` | dot-separated patterns, `*` = one word, `#` = zero or more words | `order.*.eu` or `order.#` |
| `fanout` | every bound queue gets a copy, the key is ignored | a cache invalidation broadcast |
| `headers` | match on headers (`x-match: all` or `any`) | route by `tenant` and `region` |
| default (`""`) | a direct exchange where key = queue name | quick point-to-point |

What if a message matches no binding? It is **dropped without a word**. The exceptions: the producer sets `mandatory=true` (then the broker returns it), or the exchange has an **alternate exchange** configured. This is worth saying in an interview. Lost messages are often unroutable ones.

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
| Classic | a single node (mirroring was deprecated and **removed in 4.0**) | transient or non-critical data, temporary queues that come and go a lot |
| **Quorum** | Raft across 3 or 5 nodes, majority commit | the default for durable business queues. It has a delivery limit for poison messages |
| Stream | a replicated append-only log, reads that do not delete, offsets | replay, large fan-out, Kafka-like use cases |

Quorum queues trade some latency and memory for safety. A publish is confirmed only after a majority of replicas have written it. Since RabbitMQ 4.0, they have a default `delivery-limit` of 20. After that, a message is dropped or dead-lettered. This protects you from endless redelivery loops.

## Acknowledgements under the hood

Each delivery on a channel carries a **delivery tag**, a number that only goes up. The broker keeps the message in the queue in an *unacked* state until one of these happens:

- `basic.ack(tag, multiple)` removes it. With `multiple=true`, it acks all tags up to that one. That is a cheap throughput trick.
- `basic.nack(tag, multiple, requeue)` or `basic.reject(tag, requeue)`. With `requeue=true`, the message goes back to the queue, often near the head. So a poison message can spin in a hot loop. With `requeue=false`, it is dead-lettered or thrown away.
- The channel or connection closes. Then every unacked message is requeued and delivered again with `redelivered=true`.

There is also a **consumer timeout** (30 minutes by default). If a delivery stays unacked longer than that, the broker closes the channel. For long-running jobs, either ack early and track progress somewhere else, or raise the timeout for that queue.

Auto-ack mode (`autoAck=true` at the AMQP level) means the broker forgets the message as soon as it writes it to the socket. If the consumer crashes, the message is lost. Note that Spring AMQP's `AcknowledgeMode.AUTO` is different. There, the *container* acks after your listener returns successfully, and nacks on an exception. That is usually what you want.

## Prefetch (basic.qos)

Prefetch is the maximum number of unacked messages the broker will push to a consumer. (With `global=false`, RabbitMQ applies it per consumer.)

- **Too low (1)**: dispatch is perfectly fair. But each message costs a network round trip before the next one arrives. This is fine for jobs that take seconds.
- **Too high or unlimited**: one consumer that connects fast grabs thousands of messages, and the others sit idle. That consumer's memory grows. If it crashes, you get a big burst of redeliveries.
- **Rule of thumb**: prefetch ≈ throughput per consumer × round-trip time. Then load test. Typical values are 10–50. Spring AMQP defaults to 250. That is fine for fast handlers, but too high for slow ones.

## Dead-letter exchanges and retries

You can declare a queue with `x-dead-letter-exchange` (and optionally `x-dead-letter-routing-key`). Then it republishes messages to that exchange in these cases: they are rejected with `requeue=false`, they expire (message or queue TTL), they are dropped by `x-max-length` overflow (`reject-publish-dlx` or `drop-head`), or they go over the quorum `delivery-limit`. The broker adds an `x-death` header with the reason, the original queue, and a count. You can read it to cap retries.

**Delayed retry without a plugin** works like this. Route failures to a wait queue that has a TTL, and point its DLX back at the main exchange. Several wait queues (5 s, 30 s, 5 min) give you exponential back-off. After N attempts (read from `x-death`), route the message to a parking-lot queue for humans.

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

On the producer side, use correlated confirms. Call `rabbitTemplate.convertAndSend(exchange, key, msg, new CorrelationData(id))`, and then check `correlationData.getFuture().get(5, SECONDS).isAck()`. Or handle confirms asynchronously with a callback. If the message must be atomic with a DB write, combine this with an outbox.

## Production story

An invoicing consumer used `requeue=true` on every exception. One malformed message (a null currency) failed instantly. It went back to the head of a classic queue and failed again, thousands of times per second. CPU on the broker spiked, and the queue stopped moving. The alerts only showed "queue depth growing". The fix had several parts. The team moved to a quorum queue with a delivery limit and set `default-requeue-rejected: false`. They sorted exceptions into transient ones (retry with back-off through TTL wait queues) and permanent ones (go to the DLQ right away). And they added an alert on DLQ depth, plus a small replay tool for operators.

## Common follow-ups

- **How do you guarantee ordering?** A single queue delivers FIFO. But multiple consumers or requeues break that. Use `x-single-active-consumer`. Or use a consistent-hash exchange to shard by key, with one consumer per shard.
- **Exactly once?** No. You get at-least-once plus idempotent consumers (a dedupe table keyed by message id).
- **Are persistent messages on a classic queue enough?** Only if the queue is durable and the producer uses confirms. Without confirms, the message might still sit in the socket buffer when the broker dies.
- **What happens when memory or disk alarms fire?** The broker blocks publishing connections (`connection.blocked`) until resources recover. Producers should handle this, not time out without a trace.
- **Lazy queues?** In 3.12+, classic queues v2 act like lazy queues by default. They page to disk instead of holding everything in RAM.

## Pitfalls

- Auto-ack at the AMQP level for important work.
- Unlimited or very high prefetch with slow handlers.
- `requeue=true` on permanent errors (hot loops).
- Forgetting `mandatory` or an alternate exchange, and then wondering where messages went.
- Long transactions that keep messages unacked past the consumer timeout.
- Opening a new connection for every publish. Connections are expensive, so reuse them, and use one channel per thread.
- Using huge queues as a database. RabbitMQ is happiest when queues are short.
