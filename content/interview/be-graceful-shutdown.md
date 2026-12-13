---
title: How do you achieve zero-downtime deployments and graceful shutdown for a Spring Boot service?
topic: backend
kind: concept
difficulty: medium
tags: [deployment, kubernetes, shutdown, spring-boot, probes, rolling-update, expand-contract]
order: 20
spokenAnswer: >-
  I think about it as three phases, start up, shut down and compatibility. When Kubernetes terminates a pod, two things
  happen in parallel. The kubelet runs the preStop hook and then sends SIGTERM, while the control plane removes the pod
  from the service endpoints, and kube proxy, ingress controllers and cloud load balancers learn about that a bit later.
  If the app stops immediately, requests that were already routed to it fail. So I add a short preStop sleep, around five
  to ten seconds, to let routing catch up. Then Spring Boot's graceful shutdown, which is the default since 3.4, stops
  accepting new requests, lets in flight ones finish up to spring lifecycle timeout per shutdown phase, and closes beans in
  reverse order. Kafka listener containers stop and commit offsets, executors drain, scheduled jobs either finish or are
  safe to resume, and the connection pool closes last. terminationGracePeriodSeconds must be longer than the preStop sleep
  plus the shutdown timeout, otherwise SIGKILL cuts it off. On start up, a readiness probe keeps traffic away until the
  app is warmed up, and maxUnavailable zero keeps capacity during the rollout. Finally, two versions run side by side, so
  database and API changes must be backward compatible, which I do with expand and contract migrations.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Zero downtime is not one setting; it is a chain, and the weakest link wins:

1. **New pods only get traffic when ready** (readiness probe, warm-up, `maxUnavailable: 0`).
2. **Old pods stop getting traffic before they stop serving** (preStop delay, readiness goes down).
3. **Old pods finish what they started** (graceful shutdown of HTTP, consumers, executors, jobs).
4. **Old and new versions can coexist** (backward-compatible schema, APIs and messages).
5. **Everything fits inside `terminationGracePeriodSeconds`**, or SIGKILL ends the party.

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

The key insight: **endpoint removal and SIGTERM are concurrent, not sequential**. Endpoint propagation to every node's iptables/IPVS rules, ingress controllers and external load balancers takes anywhere from milliseconds to several seconds. Without a delay, the pod starts refusing connections while traffic is still being routed to it, and clients see 502/503 or connection resets.

The `terminationGracePeriodSeconds` countdown (default 30 s) starts when deletion begins and **includes** the preStop hook.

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

1. The JVM runs shutdown hooks; Spring's hook calls `context.close()`.
2. `ContextClosedEvent` is published; Boot flips **readiness to `REFUSING_TRAFFIC`**.
3. `SmartLifecycle` beans stop in **reverse phase order**. The web server's graceful-shutdown lifecycle stops accepting new connections (Tomcat pauses connectors, Jetty/Undertow/Netty have equivalents) and waits for active requests up to the phase timeout.
4. Other lifecycle beans stop: Kafka and RabbitMQ listener containers, schedulers.
5. Singleton beans are destroyed (`@PreDestroy`, `DisposableBean`): executors drain, HikariCP closes connections.

Make sure the JVM actually receives SIGTERM: use the exec form `ENTRYPOINT ["java", "-jar", "app.jar"]` (or a proper init like `tini`), not a shell wrapper that swallows the signal.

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

Probe guidance:

| Probe | Should check | Should NOT check |
|---|---|---|
| Startup | app finished booting | anything slow that is not needed |
| Readiness | can serve traffic right now (warm caches, critical dependencies optional) | flaky downstream services that would take the whole fleet out |
| Liveness | the process is not wedged | database or other external dependencies (a DB outage would restart every pod) |

Add a `PodDisruptionBudget` so node drains and cluster upgrades also respect capacity.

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

| Component | Graceful behaviour |
|---|---|
| HTTP | graceful shutdown drains in-flight requests |
| Kafka (Spring Kafka) | container stops polling, finishes the current batch, commits offsets; the group rebalances. Use static membership or cooperative rebalancing to reduce churn; consumers must be idempotent |
| RabbitMQ | containers stop consuming; unacked messages are requeued when the channel closes |
| `@Scheduled` / jobs | finish current batch, checkpoint progress, release distributed lock |
| Executors / `@Async` | `shutdown()` + `awaitTermination`, then hand leftover work to a durable store |
| WebSockets / SSE / long polling | send a close or reconnect hint; clients must reconnect to another pod |
| Outbound clients | let in-flight calls complete; do not start new retries |

## Compatibility: two versions at once

During a rolling update v1 and v2 serve traffic simultaneously, and after a rollback v1 runs against whatever v2 left behind.

**Expand → migrate → contract** for schema changes, e.g. renaming `customer_name` to `full_name`:

1. **Expand** (release N): add `full_name` (nullable), write both columns, read old.
2. **Migrate**: backfill in batches; switch reads to `full_name` (release N+1).
3. **Contract** (release N+2): stop writing `customer_name`, then drop it.

Never ship a migration that breaks the currently running version (dropping or renaming a column, adding `NOT NULL` without a default). The same applies to APIs (additive changes, tolerant readers) and message schemas (backward-compatible evolution in the schema registry). Feature flags decouple deploy from release.

## Production story

A payments API had `server.shutdown=graceful` and still showed a burst of 502s on every deploy. Traces showed the requests never reached Spring: the AWS load balancer kept routing to the pod for a few seconds after SIGTERM, but Tomcat had already stopped accepting connections. Adding a 10-second preStop sleep (and enabling the AWS Load Balancer Controller's pod readiness gate) removed the 502s entirely. A second issue appeared later: a nightly export took up to 90 seconds per chunk and got SIGKILLed during daytime deploys at the 30-second default grace period. They reduced chunk size so each checkpoint took under 10 seconds instead of raising the grace period to minutes.

## Common follow-ups

- **Blue-green vs rolling vs canary?** Rolling is cheapest; blue-green gives instant switch and rollback at double capacity; canary shifts a small percentage first and watches error rates (Argo Rollouts, Flagger). All need the same graceful shutdown and compatibility rules.
- **Why not just a long `terminationGracePeriodSeconds`?** It slows deploys and node drains; the right fix is to make work interruptible and resumable.
- **What about JVM warm-up?** JIT and cold caches make the first requests slow. Warm up before reporting ready, ramp traffic gradually (slow start on the LB), or consider CRaC / AOT cache (JDK 24+ Leyden work) to cut start-up time.
- **How do clients cope?** Retries with back-off on idempotent requests, and HTTP keep-alive connections that are closed gracefully (Tomcat sends `Connection: close` during shutdown).

## Pitfalls

- No preStop delay: 502s on every rollout.
- Grace period shorter than preStop plus shutdown timeout.
- Shell-form `ENTRYPOINT`, so the JVM never sees SIGTERM and gets SIGKILLed.
- Liveness probe checking the database, causing cascading restarts.
- Breaking schema migrations applied before old pods are gone.
- `maxSurge` without budgeting extra DB connections and Kafka partition rebalances.
- Background work held only in memory, silently lost on every deploy.
