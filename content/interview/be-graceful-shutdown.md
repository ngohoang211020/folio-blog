---
title: How do you achieve zero-downtime deployments and graceful shutdown for a Spring Boot service?
topic: backend
kind: concept
difficulty: medium
tags: [deployment, kubernetes, shutdown, spring-boot, probes, rolling-update, expand-contract]
order: 20
spokenAnswer: >-
  I think about it as three phases. Start up, shut down, and compatibility. When Kubernetes terminates a pod, two
  things happen in parallel. The kubelet runs the preStop hook and then sends SIGTERM. At the same time, the control
  plane removes the pod from the service endpoints. Kube proxy, ingress controllers and cloud load balancers learn
  about that a bit later. If the app stops right away, requests that were already routed to it fail. So I add a short
  preStop sleep, around five to ten seconds, to let routing catch up. Then Spring Boot's graceful shutdown takes over.
  It is the default since version three point four. It stops accepting new requests. It lets in flight requests finish,
  up to the lifecycle timeout per shutdown phase. And it closes beans in reverse order. Kafka listener containers stop
  and commit offsets. Executors drain. Scheduled jobs either finish or are safe to resume. The connection pool closes
  last. The termination grace period must be longer than the preStop sleep plus the shutdown timeout. Otherwise SIGKILL
  cuts it off. On start up, a readiness probe keeps traffic away until the app is warmed up. And max unavailable zero
  keeps capacity during the rollout. Finally, two versions run side by side. So database and API changes must be
  backward compatible. I do that with expand and contract migrations.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Zero downtime is not one setting. It is a chain, and the weakest link decides the result:

1. **New pods get traffic only when they are ready** (readiness probe, warm-up, `maxUnavailable: 0`).
2. **Old pods stop getting traffic before they stop serving** (preStop delay, readiness goes down).
3. **Old pods finish what they started** (graceful shutdown of HTTP, consumers, executors, jobs).
4. **Old and new versions can run side by side** (backward-compatible schema, APIs and messages).
5. **Everything fits inside `terminationGracePeriodSeconds`**. If not, SIGKILL ends the party.

## What actually happens when a pod is terminated

```mermaid
sequenceDiagram
    participant K as API server
    participant KL as Kubelet
    participant EP as Endpoints and LB
    participant APP as Spring Boot pod
    K->>EP: mark pod terminating, remove from endpoints
    K->>KL: delete pod
    KL->>APP: run preStop hook, sleep 10s
    Note over EP: kube-proxy, ingress and cloud LB update over the next seconds
    EP-->>APP: in-flight and a few late requests still arrive
    KL->>APP: SIGTERM after preStop completes
    APP->>APP: readiness REFUSING_TRAFFIC, web server stops accepting
    APP->>APP: drain in-flight requests up to 20s
    APP->>APP: stop Kafka containers, executors, close pools
    APP-->>KL: process exits 0
    Note over KL: if still running at grace period end, SIGKILL
```

Here is the key point. **Endpoint removal and SIGTERM happen at the same time, not one after the other**. The change has to reach every node's iptables/IPVS rules, the ingress controllers and the external load balancers. That takes from a few milliseconds to several seconds. Without a delay, the pod starts refusing connections while traffic is still routed to it. Clients then see 502/503 errors or connection resets.

The `terminationGracePeriodSeconds` countdown (default 30 s) starts when deletion begins. It **includes** the preStop hook.

## Spring Boot side

```yaml
# application.yml
server:
  shutdown: graceful                       # default since Spring Boot 3.4; explicit for older versions
spring:
  lifecycle:
    timeout-per-shutdown-phase: 20s        # default 30s, per SmartLifecycle phase
  task:
    execution:
      shutdown:
        await-termination: true
        await-termination-period: 15s
    scheduling:
      shutdown:
        await-termination: true
        await-termination-period: 15s
management:
  endpoint:
    health:
      probes:
        enabled: true                      # auto-enabled on Kubernetes
  endpoints:
    web:
      exposure:
        include: health,info,prometheus
```

What happens on SIGTERM:

1. The JVM runs its shutdown hooks. Spring's hook calls `context.close()`.
2. Spring publishes `ContextClosedEvent`. Boot switches **readiness to `REFUSING_TRAFFIC`**.
3. `SmartLifecycle` beans stop in **reverse phase order**. The web server's graceful-shutdown lifecycle stops accepting new connections. (Tomcat pauses its connectors. Jetty, Undertow and Netty have the same idea.) Then it waits for active requests, up to the phase timeout.
4. Other lifecycle beans stop: Kafka and RabbitMQ listener containers, and schedulers.
5. Singleton beans are destroyed (`@PreDestroy`, `DisposableBean`). Executors drain, and HikariCP closes its connections.

Make sure the JVM really gets SIGTERM. Use the exec form `ENTRYPOINT ["java", "-jar", "app.jar"]` (or a proper init like `tini`). Do not use a shell wrapper that swallows the signal.

## Kubernetes side

```yaml
apiVersion: apps/v1
kind: Deployment
spec:
  replicas: 4
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxUnavailable: 0                 # never drop below desired capacity
      maxSurge: 1                       # one extra pod at a time (budget DB connections!)
  template:
    spec:
      terminationGracePeriodSeconds: 45 # > preStop (10) + shutdown phase (20) + margin
      containers:
        - name: app
          image: registry.example.com/orders:2.7.0
          lifecycle:
            preStop:
              sleep:
                seconds: 10             # native sleep action (K8s 1.30+); else exec "sleep 10"
          startupProbe:
            httpGet: { path: /actuator/health/liveness, port: 8080 }
            failureThreshold: 30
            periodSeconds: 2            # up to 60s to start before liveness kicks in
          readinessProbe:
            httpGet: { path: /actuator/health/readiness, port: 8080 }
            periodSeconds: 5
          livenessProbe:
            httpGet: { path: /actuator/health/liveness, port: 8080 }
            periodSeconds: 10
```

How to set up the probes:

| Probe | Should check | Should NOT check |
|---|---|---|
| Startup | the app has finished booting | anything slow that is not needed |
| Readiness | the app can serve traffic right now (warm caches, critical dependencies optional) | flaky downstream services that would take the whole fleet out |
| Liveness | the process is not stuck | the database or other external dependencies (a DB outage would restart every pod) |

Add a `PodDisruptionBudget`. Then node drains and cluster upgrades also respect your capacity.

## Draining non-HTTP work

```java
@Slf4j
@Component
class ReportWorker implements SmartLifecycle {
    private final ExecutorService pool = Executors.newFixedThreadPool(4);
    private volatile boolean running;

    @Override public void start() { running = true; }

    public void submit(ReportRequest r) {
        if (!running) throw new IllegalStateException("shutting down");   // stop taking new work
        pool.submit(() -> generate(r));
    }

    @Override
    public void stop() {
        running = false;
        pool.shutdown();                                     // no new tasks, finish queued ones
        try {
            if (!pool.awaitTermination(15, TimeUnit.SECONDS)) {
                List<Runnable> dropped = pool.shutdownNow(); // interrupt the rest
                log.warn("Dropped {} report tasks; they will be retried from the outbox", dropped.size());
            }
        } catch (InterruptedException e) {
            pool.shutdownNow();
            Thread.currentThread().interrupt();
        }
    }

    @Override public boolean isRunning() { return running; }
    @Override public int getPhase() { return Integer.MAX_VALUE - 100; } // stop early, before the DB pool
}
```

| Component | Graceful behavior |
|---|---|
| HTTP | graceful shutdown drains in-flight requests |
| Kafka (Spring Kafka) | the container stops polling, finishes the current batch and commits offsets. Then the group rebalances. Use static membership or cooperative rebalancing to reduce churn. Consumers must be idempotent |
| RabbitMQ | containers stop consuming. Unacked messages go back to the queue when the channel closes |
| `@Scheduled` / jobs | finish the current batch, save progress, release the distributed lock |
| Executors / `@Async` | `shutdown()` + `awaitTermination`, then hand leftover work to a durable store |
| WebSockets / SSE / long polling | send a close or reconnect hint. Clients must reconnect to another pod |
| Outbound clients | let in-flight calls finish. Do not start new retries |

## Compatibility: two versions at once

During a rolling update, v1 and v2 serve traffic at the same time. After a rollback, v1 runs against whatever v2 left behind.

Use **expand, migrate, contract** for schema changes. For example, say you rename `customer_name` to `full_name`:

1. **Expand** (release N): add `full_name` (nullable). Write both columns. Read the old one.
2. **Migrate**: backfill in batches. Switch reads to `full_name` (release N+1).
3. **Contract** (release N+2): stop writing `customer_name`, then drop it.

Never ship a migration that breaks the version that is running now. Examples are dropping or renaming a column, or adding `NOT NULL` without a default. The same rule applies to APIs (additive changes, tolerant readers) and to message schemas (backward-compatible evolution in the schema registry). Feature flags separate deploy from release.

## Production story

A payments API had `server.shutdown=graceful`, but it still showed a burst of 502s on every deploy. Traces showed the requests never reached Spring. The AWS load balancer kept routing to the pod for a few seconds after SIGTERM. But Tomcat had already stopped accepting connections. The team added a 10-second preStop sleep and turned on the AWS Load Balancer Controller's pod readiness gate. The 502s went away completely. Later, a second issue showed up. A nightly export took up to 90 seconds per chunk. During daytime deploys, it got SIGKILLed at the default 30-second grace period. Instead of raising the grace period to minutes, they made the chunks smaller, so each checkpoint took under 10 seconds.

## Common follow-ups

- **Blue-green vs rolling vs canary?** Rolling is the cheapest. Blue-green gives an instant switch and rollback, but needs double capacity. Canary first sends a small percentage of traffic and watches error rates (Argo Rollouts, Flagger). All of them need the same graceful shutdown and compatibility rules.
- **Why not just set a long `terminationGracePeriodSeconds`?** It slows down deploys and node drains. The right fix is to make the work interruptible and resumable.
- **What about JVM warm-up?** JIT and cold caches make the first requests slow. Warm up before you report ready. Ramp up traffic slowly (slow start on the LB). Or look at CRaC or the AOT cache (JDK 24+ Leyden work) to cut start-up time.
- **How do clients cope?** They retry idempotent requests with back-off. And HTTP keep-alive connections are closed gracefully (Tomcat sends `Connection: close` during shutdown).

## Pitfalls

- No preStop delay. You get 502s on every rollout.
- A grace period shorter than preStop plus the shutdown timeout.
- A shell-form `ENTRYPOINT`. The JVM never sees SIGTERM and gets SIGKILLed.
- A liveness probe that checks the database. This causes cascading restarts.
- Breaking schema migrations applied before the old pods are gone.
- Using `maxSurge` without planning for extra DB connections and Kafka partition rebalances.
- Background work kept only in memory. It is silently lost on every deploy.
