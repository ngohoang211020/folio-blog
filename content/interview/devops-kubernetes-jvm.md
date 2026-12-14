---
title: How do you configure a Java service on Kubernetes (resources, probes, autoscaling)?
topic: devops
kind: concept
difficulty: medium
tags: [kubernetes, jvm, autoscaling, probes, container-memory, hpa, keda, graceful-shutdown]
order: 20
spokenAnswer: >-
  I start with memory, because that is where Java on Kubernetes usually goes wrong. I set the memory request equal to
  the limit. If the container goes over the limit, the kernel kills it with exit code 137, and you get no heap dump.
  Inside that limit, I size the heap with MaxRAMPercentage at around seventy to seventy five percent. That leaves room
  for metaspace, thread stacks, code cache, GC structures, and direct buffers used by Netty or Kafka clients. For CPU, I
  always set a request, but I usually avoid a tight limit. CFS throttling hurts tail latency and GC pauses. The JVM also
  uses the CPU quota to size GC threads and the common pool. With less than two CPUs, it even falls back to Serial GC.
  For probes, readiness uses the actuator readiness group. So traffic only arrives after warm up, and it stops during
  shutdown. Liveness only checks that the process itself is healthy. It never checks the database or Kafka. Otherwise a
  database outage restarts every pod at once. A startup probe covers slow starts. I turn on graceful shutdown with a
  short preStop sleep. For scaling, an HPA on CPU works for request driven services. For queue consumers, I scale on
  consumer lag with KEDA. Finally, a PodDisruptionBudget and topology spread across zones keep the service available
  during node maintenance.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| Area | Recommendation |
|---|---|
| Memory | request = limit; heap via `-XX:MaxRAMPercentage=70..75`; plan non-heap memory on purpose |
| CPU | set requests; avoid tight limits (or set generous ones); ≥ 2 CPUs or force `-XX:+UseG1GC` |
| Probes | startup for boot, readiness for traffic, liveness only for "the process is stuck" |
| Shutdown | `server.shutdown=graceful`, `preStop` sleep, `terminationGracePeriodSeconds` > drain time |
| Scaling | HPA on CPU or RPS for APIs; KEDA on lag or queue depth for consumers; tune stabilization windows |
| Availability | ≥ 3 replicas, PDB, topology spread across zones, anti-affinity |
| Config | ConfigMap + Secret / External Secrets, never built into the image |

## Memory: why JVMs get OOMKilled

The kernel's cgroup enforces the container limit. When the **process RSS** goes over it, the kernel kills the container. You get exit code 137 and the reason `OOMKilled`. There is no `OutOfMemoryError`, no heap dump, and no stack trace. And here's the thing: the JVM heap is only one part of RSS.

| Component | Typical size | Controlled by |
|---|---|---|
| Heap | the big one | `-Xmx` or `-XX:MaxRAMPercentage` |
| Metaspace | 80–250 MB for a Spring Boot app | `-XX:MaxMetaspaceSize` |
| Code cache | up to 240 MB reserved by default, usually less used | `-XX:ReservedCodeCacheSize` |
| Thread stacks | ~1 MB reserved each (`-Xss`), platform threads only | thread count |
| Direct / NIO buffers | Netty, Kafka clients, gRPC | `-XX:MaxDirectMemorySize` (defaults to max heap) |
| GC structures | a few % of heap (G1 remembered sets) | GC choice |
| Native libraries, malloc arenas | varies | `MALLOC_ARENA_MAX`, allocator choice |

Since JDK 10 (also backported to 8u191), the JVM is container-aware. It reads cgroup v1 or v2 limits. Percentage flags apply to the container limit, not to the node's RAM. The defaults are careful (`MaxRAMPercentage` defaults to 25%). That wastes memory, so set it yourself.

```yaml
resources:
  requests:
    cpu: "1"
    memory: "1536Mi"
  limits:
    memory: "1536Mi"         # equal to request: no overcommit, predictable eviction
    # cpu limit omitted on purpose (see below)
env:
  - name: JAVA_TOOL_OPTIONS
    value: >-
      -XX:MaxRAMPercentage=70
      -XX:+UseG1GC
      -XX:+ExitOnOutOfMemoryError
      -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps
      -XX:NativeMemoryTracking=summary
```

Why set request = limit for memory? Because memory is not compressible. Say you request 1 GiB and set the limit to 2 GiB. The scheduler packs pods as if you need 1 GiB. Under node pressure, your pod becomes an eviction candidate, or the node's OOM killer picks it. Equal values also give you the Guaranteed QoS class, if CPU also has request = limit. Otherwise the class is Burstable, but it is still predictable.

Debugging native memory: turn on NMT and run `jcmd <pid> VM.native_memory summary`. It shows where the non-heap memory went. The container metric `container_memory_working_set_bytes` is the number the kubelet compares against the limit.

## CPU: requests, limits and the JVM

- **Requests** reserve CPU for scheduling and set the cgroup weight. Always set them.
- **Limits** cap usage with a CFS quota per 100 ms period. Picture a JVM with 8 GC threads and a quota of 1 CPU. It can burn its whole quota in 12 ms of a parallel GC phase. Then it sits **throttled** for 88 ms. You see this as strange p99 latency spikes. Watch `container_cpu_cfs_throttled_periods_total`.

The JVM gets `availableProcessors()` from the CPU quota (or from `-XX:ActiveProcessorCount`). That number sizes GC threads, JIT compiler threads, `ForkJoinPool.commonPool()`, and many framework pools. With fewer than 2 processors and under about 1792 MB of memory, ergonomics treat the machine as "client class". It then picks **SerialGC**, which means single-threaded stop-the-world pauses. So either give the pod at least 2 CPUs of quota, or set `-XX:+UseG1GC` yourself.

Because of this, many teams set a CPU request and no CPU limit. That lets pods burst into idle node capacity. Others set a limit at 2 to 4 times the request. Some platforms require limits. In that case, set `-XX:ActiveProcessorCount` on purpose, so thread pools match the quota.

## Probes

```mermaid
stateDiagram-v2
    [*] --> Starting
    Starting --> Ready: startupProbe passes, then readiness passes
    Starting --> Restarted: startupProbe fails failureThreshold times
    Ready --> NotReady: readiness fails (overloaded or shutting down)
    NotReady --> Ready: readiness passes again
    Ready --> Restarted: liveness fails (process wedged)
    Restarted --> Starting
```

```yaml
startupProbe:
  httpGet: { path: /actuator/health/liveness, port: 8080 }
  periodSeconds: 5
  failureThreshold: 36            # up to 180s to start; liveness is disabled until this passes
readinessProbe:
  httpGet: { path: /actuator/health/readiness, port: 8080 }
  periodSeconds: 5
  failureThreshold: 3
livenessProbe:
  httpGet: { path: /actuator/health/liveness, port: 8080 }
  periodSeconds: 10
  failureThreshold: 3
  timeoutSeconds: 2
```

```properties
# application.properties
management.endpoint.health.probes.enabled=true
management.health.livenessstate.enabled=true
management.health.readinessstate.enabled=true
# opt specific dependencies into readiness only if losing them means "send no traffic here"
management.endpoint.health.group.readiness.include=readinessState
server.shutdown=graceful
spring.lifecycle.timeout-per-shutdown-phase=25s
```

Rules:

- **Liveness must not include downstream dependencies.** If the database is down, restarting every pod fixes nothing. It also creates a thundering herd when the database comes back. By default, Spring Boot's liveness group only reflects the app's internal `LivenessState`.
- **Readiness** removes the pod from the Service endpoints. Spring flips it to `REFUSING_TRAFFIC` at shutdown. Should readiness include a database check? People disagree. If all pods share the same DB, they all go unready together. Then you return connection errors instead of fast, clear 503s.
- **Startup probes** replace large `initialDelaySeconds` values. They protect slow Spring contexts and JIT warm-up, and they don't slow down failure detection later.

## Graceful shutdown

When you delete a pod, Kubernetes sends SIGTERM. **At the same time**, it starts removing the pod from the endpoints. Load balancers and kube-proxy need a few seconds to catch up. So requests can still arrive after SIGTERM.

```yaml
lifecycle:
  preStop:
    exec: { command: ["sh", "-c", "sleep 10"] }   # or the native sleep action on recent Kubernetes
terminationGracePeriodSeconds: 45                 # > preStop + Spring shutdown timeout
```

The order goes like this. First, the preStop sleep runs while the endpoint change spreads. Then SIGTERM arrives. Spring stops taking new requests and finishes the ones in flight. It closes Kafka consumers (and commits offsets). It closes pools. Then the process exits. If the grace period runs out first, the pod gets SIGKILL.

## Autoscaling

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
spec:
  scaleTargetRef: { apiVersion: apps/v1, kind: Deployment, name: orders }
  minReplicas: 3
  maxReplicas: 30
  metrics:
    - type: Resource
      resource: { name: cpu, target: { type: Utilization, averageUtilization: 65 } }
  behavior:
    scaleUp:   { stabilizationWindowSeconds: 0,   policies: [ { type: Percent, value: 100, periodSeconds: 60 } ] }
    scaleDown: { stabilizationWindowSeconds: 300, policies: [ { type: Percent, value: 20,  periodSeconds: 60 } ] }
```

- CPU utilization is measured against the **request**. So a wrong request makes the HPA wrong too.
- JVM startup and JIT warm-up burn CPU. That can trigger even more scale-up. For faster starts, look at CDS/AppCDS, Spring AOT, CRaC, or GraalVM native images. Also make readiness wait for warm-up.
- **Memory is a poor HPA signal** for the JVM. The heap grows to its max and rarely shrinks, no matter the load.
- For consumers, scale on **work that is waiting**. Use KEDA's Kafka scaler on consumer-group lag, or SQS/RabbitMQ queue depth. Remember that partition count caps Kafka parallelism. With 12 partitions, any consumers past 12 in a group sit idle.
- **VPA** in recommendation mode helps you pick the right requests. Don't run VPA and HPA on the same CPU metric.
- Cluster Autoscaler or Karpenter adds nodes when pods can't be scheduled.

## Availability

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
spec:
  minAvailable: 2
  selector: { matchLabels: { app: orders } }
---
# in the pod spec
topologySpreadConstraints:
  - maxSkew: 1
    topologyKey: topology.kubernetes.io/zone
    whenUnsatisfiable: ScheduleAnyway
    labelSelector: { matchLabels: { app: orders } }
```

PDBs protect you from voluntary disruptions, like node drains and upgrades. They don't protect you from crashes. Spread pods across zones, so one zone outage still leaves you capacity.

## Production story

A Spring Boot service had Kafka consumers and Netty-based HTTP clients. It ran with a 1 GiB limit and `-Xmx768m`. Every few days, pods restarted with `OOMKilled` and no heap dump. The heap graphs looked healthy, at around 60%. NMT told the real story. Metaspace was around 150 MB. The code cache was near 60 MB. There were about 200 platform threads. And Netty direct buffers grew during bursts. Heap plus non-heap simply went over 1 GiB. The fix: switch to `MaxRAMPercentage=65` with a 1.5 GiB limit, cap `MaxDirectMemorySize`, and shrink a thread pool that was too big. In a separate fix, p99 latency spikes went away after the team removed a 1-CPU limit. That limit caused heavy CFS throttling during G1 concurrent phases.

## Common follow-ups

- **"Xmx or MaxRAMPercentage?"** The percentage adapts when someone changes the limit. `-Xmx` is explicit and easier to reason about. Either works if you plan for non-heap memory.
- **"Do virtual threads change sizing?"** They cut down platform thread stacks. Virtual thread stacks live on the heap and are small. So memory per concurrent request drops, but heap use goes up a little. Measure again.
- **"Why did my pod restart with no error in logs?"** Run `kubectl describe pod` and look for `OOMKilled` or liveness failures. Check the previous container's logs with `kubectl logs --previous`.
- **"How do you get a heap dump in Kubernetes?"** Use `-XX:+HeapDumpOnOutOfMemoryError` and write to a mounted volume. Or run `jcmd <pid> GC.heap_dump` through `kubectl exec`, then copy the file out. Neither helps with cgroup OOM kills.

## Pitfalls

- Heap set to 100% of the limit, or a limit far above the request.
- A liveness probe that calls the database or another service.
- Tight CPU limits on latency-sensitive JVMs, with nobody watching throttling.
- No startup probe, so slow boots get killed in a restart loop.
- HPA on memory.
- No `preStop`, which causes 502s on every deploy.
- Consumers scaled past the partition count.
