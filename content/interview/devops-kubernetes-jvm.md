---
title: How do you configure a Java service on Kubernetes (resources, probes, autoscaling)?
topic: devops
kind: concept
difficulty: medium
tags: [kubernetes, jvm, autoscaling, probes, container-memory, hpa, keda, graceful-shutdown]
order: 20
spokenAnswer: >-
  I start with memory, because that is where Java on Kubernetes usually goes wrong. I set the memory request equal to the
  limit, since exceeding the limit means the kernel OOM kills the container with exit code 137 and no heap dump. Inside
  that limit I size the heap with MaxRAMPercentage around seventy to seventy five percent, leaving room for metaspace,
  thread stacks, code cache, GC structures and direct buffers used by Netty or Kafka clients. For CPU I always set a
  request, but I usually avoid a tight limit, because CFS throttling hurts tail latency and GC pauses, and the JVM uses
  the CPU quota to size GC threads and the common pool, so with less than two CPUs it even falls back to Serial GC. For
  probes, readiness uses the actuator readiness group so traffic only arrives after warm up and stops during shutdown,
  liveness only checks that the process itself is healthy and never checks the database or Kafka, otherwise a database
  outage restarts every pod at once. A startup probe covers slow starts. I enable graceful shutdown with a short preStop
  sleep. For scaling, an HPA on CPU works for request driven services, but for queue consumers I scale on consumer lag
  with KEDA. Finally a PodDisruptionBudget and topology spread across zones keep it available during node maintenance.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| Area | Recommendation |
|---|---|
| Memory | request = limit; heap via `-XX:MaxRAMPercentage=70..75`; budget non-heap explicitly |
| CPU | set requests; avoid tight limits (or set generous ones); ≥ 2 CPUs or force `-XX:+UseG1GC` |
| Probes | startup for boot, readiness for traffic, liveness for "process is wedged" only |
| Shutdown | `server.shutdown=graceful`, `preStop` sleep, `terminationGracePeriodSeconds` > drain time |
| Scaling | HPA on CPU or RPS for APIs; KEDA on lag/queue depth for consumers; tune stabilization windows |
| Availability | ≥ 3 replicas, PDB, topology spread across zones, anti-affinity |
| Config | ConfigMap + Secret / External Secrets, never baked into the image |

## Memory: why JVMs get OOMKilled

The container limit is enforced by the kernel's cgroup. When the **process RSS** exceeds it, the container is killed with exit code 137 and reason `OOMKilled`. There is no `OutOfMemoryError`, no heap dump, no stack trace. The JVM's heap is only part of RSS:

| Component | Typical size | Controlled by |
|---|---|---|
| Heap | the big one | `-Xmx` or `-XX:MaxRAMPercentage` |
| Metaspace | 80–250 MB for a Spring Boot app | `-XX:MaxMetaspaceSize` |
| Code cache | up to 240 MB reserved by default, typically less used | `-XX:ReservedCodeCacheSize` |
| Thread stacks | ~1 MB reserved each (`-Xss`), platform threads only | thread count |
| Direct / NIO buffers | Netty, Kafka clients, gRPC | `-XX:MaxDirectMemorySize` (defaults to max heap) |
| GC structures | a few % of heap (G1 remembered sets) | GC choice |
| Native libraries, malloc arenas | varies | `MALLOC_ARENA_MAX`, allocator choice |

Since JDK 10 (and backported to 8u191), the JVM is container-aware: it reads cgroup v1 or v2 limits, and percentage flags apply to the container limit, not the node's RAM. Defaults are conservative (`MaxRAMPercentage` defaults to 25%), which wastes memory, so set it explicitly.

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

Why request = limit for memory: memory is not compressible. If you request 1 GiB and limit 2 GiB, the scheduler packs pods assuming 1 GiB, and under node pressure your pod is an eviction candidate or the node's OOM killer picks it. Equal values also give the Guaranteed QoS class when CPU also has request = limit; otherwise it is Burstable but still predictable.

Debugging native memory: `jcmd <pid> VM.native_memory summary` with NMT enabled shows where non-heap memory went. Container metric `container_memory_working_set_bytes` is what the kubelet compares against the limit.

## CPU: requests, limits and the JVM

- **Requests** reserve CPU for scheduling and set the cgroup weight. Always set them.
- **Limits** cap usage via CFS quota per 100 ms period. A JVM with 8 GC threads and a quota of 1 CPU can burn its whole quota in 12 ms of a parallel GC phase, then sit **throttled** for 88 ms. That shows up as mysterious p99 latency spikes. Watch `container_cpu_cfs_throttled_periods_total`.

The JVM derives `availableProcessors()` from the CPU quota (or `-XX:ActiveProcessorCount`). That number sizes GC threads, JIT compiler threads, `ForkJoinPool.commonPool()`, and many framework pools. With fewer than 2 processors and under ~1792 MB of memory, ergonomics treat the machine as "client class" and select **SerialGC**, which means single-threaded stop-the-world pauses. Either give the pod at least 2 CPUs worth of quota or set `-XX:+UseG1GC` explicitly.

Many teams therefore set a CPU request and no CPU limit (letting pods burst into idle node capacity), or a limit at 2 to 4 times the request. Some platforms mandate limits; then set `-XX:ActiveProcessorCount` deliberately so thread pools match the quota.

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

- **Liveness must not include downstream dependencies.** If the database is down, restarting every pod fixes nothing and creates a thundering herd on recovery. Spring Boot's liveness group, by default, reflects only the application's internal `LivenessState`.
- **Readiness** removes the pod from Service endpoints. Spring flips it to `REFUSING_TRAFFIC` at shutdown. Including a database check in readiness is debatable: if all pods share the same DB, all go unready together and you return connection errors instead of fast, meaningful 503s.
- **Startup probes** replace large `initialDelaySeconds` values; they protect slow Spring contexts and JIT warm-up without delaying failure detection later.

## Graceful shutdown

When a pod is deleted, Kubernetes sends SIGTERM and **concurrently** starts removing the pod from endpoints. Load balancers and kube-proxy take a few seconds to catch up, so requests can still arrive after SIGTERM.

```yaml
lifecycle:
  preStop:
    exec: { command: ["sh", "-c", "sleep 10"] }   # or the native sleep action on recent Kubernetes
terminationGracePeriodSeconds: 45                 # > preStop + Spring shutdown timeout
```

Sequence: preStop sleep (endpoints propagate) → SIGTERM → Spring stops accepting new requests, finishes in-flight ones, closes Kafka consumers (committing offsets), closes pools → exit. If the grace period expires, SIGKILL.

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

- CPU utilization is relative to the **request**, so a wrong request makes HPA wrong.
- JVM startup and JIT warm-up burn CPU, which can trigger further scale-up; consider CDS/AppCDS, Spring AOT, CRaC, or GraalVM native images for faster starts, and readiness that waits for warm-up.
- **Memory is a poor HPA signal** for the JVM: heap grows to its max and rarely shrinks, regardless of load.
- For consumers, scale on **work waiting**: KEDA's Kafka scaler on consumer-group lag, or SQS/RabbitMQ queue depth. Remember Kafka parallelism is capped by partition count: 12 partitions means more than 12 consumers in a group sit idle.
- **VPA** in recommendation mode helps right-size requests; avoid running VPA and HPA on the same CPU metric.
- Cluster Autoscaler or Karpenter adds nodes when pods are unschedulable.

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

PDBs protect against voluntary disruptions (node drains, upgrades), not crashes. Spread across zones so one zone outage leaves capacity.

## Production story

A Spring Boot service with Kafka consumers and Netty-based HTTP clients ran with a 1 GiB limit and `-Xmx768m`. Every few days pods restarted with `OOMKilled` and no heap dump; heap graphs looked healthy at around 60%. NMT showed metaspace around 150 MB, a code cache near 60 MB, about 200 platform threads, and Netty direct buffers growing under bursts. Heap plus non-heap simply exceeded 1 GiB. The fix was switching to `MaxRAMPercentage=65` with a 1.5 GiB limit, capping `MaxDirectMemorySize`, and reducing an oversized thread pool. Separately, p99 latency spikes disappeared after removing a 1-CPU limit that was causing heavy CFS throttling during G1 concurrent phases.

## Common follow-ups

- **"Xmx or MaxRAMPercentage?"** Percentage adapts when someone changes the limit; `-Xmx` is explicit and easier to reason about. Either works if non-heap is budgeted.
- **"Do virtual threads change sizing?"** They reduce platform thread stacks (virtual thread stacks live on the heap and are small), so memory per concurrent request drops, but heap use rises slightly. Re-measure.
- **"Why did my pod restart with no error in logs?"** Check `kubectl describe pod` for `OOMKilled` or liveness failures; check previous container logs with `kubectl logs --previous`.
- **"How do you get a heap dump in Kubernetes?"** `-XX:+HeapDumpOnOutOfMemoryError` to a mounted volume, or `jcmd <pid> GC.heap_dump` via `kubectl exec`, then copy it out. It will not help for cgroup OOM kills.

## Pitfalls

- Heap set to 100% of the limit, or limit far above request.
- Liveness probe calling the database or another service.
- Tight CPU limits on latency-sensitive JVMs without watching throttling.
- No startup probe, so slow boots are killed in a restart loop.
- HPA on memory.
- Missing `preStop`, causing 502s on every deploy.
- Consumers scaled beyond the partition count.
