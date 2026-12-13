---
title: A service's heap keeps growing until OOM in production. How do you investigate?
topic: jvm
kind: concept
difficulty: hard
tags: [troubleshooting, heap-dump, production, memory-leak, eclipse-mat, jfr, native-memory]
order: 30
spokenAnswer: >-
  First I stabilize: if pods are crashing I roll back or add replicas so users are fine while I investigate. Then I
  confirm it is really a leak and not just an undersized heap or a traffic spike. The signal I trust is old generation
  occupancy after each full or mixed GC. A sawtooth whose floor is flat is healthy; a floor that keeps rising over
  hours is a leak. Next I capture evidence. Every service I run has HeapDumpOnOutOfMemoryError pointing to a
  persistent volume, and for a live process I take a class histogram with jcmd, which is cheap, and compare two of
  them taken some minutes apart to see which classes keep growing. If I need the full picture I take a heap dump with
  jcmd GC.heap_dump on a pod I have removed from the load balancer, because the dump pauses the JVM. I open it in
  Eclipse MAT and look at the leak suspects report, the dominator tree, and the path to GC roots of the biggest
  retainers, which usually points straight at a field. Typical culprits are unbounded caches or static maps,
  ThreadLocals in pooled threads, listeners that are never removed, huge result sets loaded into memory, and
  classloader leaks. If the heap looks fine but the container is still OOM killed, the problem is native memory, so I
  use Native Memory Tracking. After the fix I add an alert on heap after GC and a soak test so it does not come back.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A memory leak in Java is **unintended reachability**: objects that the program will never use again but that are still referenced from a GC root. The investigation is a pipeline: **mitigate → confirm (heap-after-GC trend) → capture (histogram, heap dump, JFR) → analyze (dominators, paths to GC roots) → fix → prevent (alerts, bounded structures, soak tests)**. Always distinguish **heap** OOM from **native/container** OOM; they need different tools.

## Step 0: what kind of "out of memory" is it?

| Symptom | Where | First tool |
|---|---|---|
| `OutOfMemoryError: Java heap space` | heap | GC logs, heap dump |
| `OutOfMemoryError: GC overhead limit exceeded` | heap, GC spending >98% time | same as above |
| `OutOfMemoryError: Metaspace` | class metadata | class loader stats (`jcmd VM.classloader_stats`), check for classloader leak |
| `OutOfMemoryError: Direct buffer memory` | `ByteBuffer.allocateDirect`, Netty | NMT, `-XX:MaxDirectMemorySize`, buffer leak detection |
| `unable to create native thread` | threads / OS limits | thread dump, thread count metric |
| Pod `OOMKilled` (exit 137), no Java OOM | RSS exceeded container limit | NMT, `pmap`, glibc arenas |

## Step 1: confirm it is a leak

```mermaid
flowchart TD
    A[Heap usage alert] --> B{"Old gen AFTER GC trending up over hours?"}
    B -- no, flat floor --> C["Not a leak: load spike or undersized heap, check allocation rate and sizing"]
    B -- yes --> D{"Correlates with traffic or with time?"}
    D -- traffic --> E["Per-request retention: caches keyed by request data, sessions"]
    D -- time --> F["Background retention: schedulers, listeners, metrics tags, ThreadLocals"]
    E --> G[Capture histograms and heap dump]
    F --> G
```

Good signals:

- Micrometer: `jvm.memory.used{area=heap, id=G1 Old Gen}` sampled right after GC, or `jvm.gc.live.data.size`.
- GC log lines: occupancy after mixed/full GC rising each cycle; more frequent GCs with less reclaimed each time.
- The classic end state: back-to-back full GCs, CPU at 100% in GC threads, latency collapsing, then OOM. A leak often first looks like a **CPU problem**.

## Step 2: capture evidence safely

```bash
# Always-on flags (put these in every production JVM)
-XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps    # persistent volume, not the container fs
-XX:+ExitOnOutOfMemoryError                                  # die and get restarted, do not limp along
-Xlog:gc*:file=/logs/gc.log:time,uptime:filecount=5,filesize=20m

# Cheap: top classes by instance count/bytes (triggers a full GC with live objects only)
jcmd <pid> GC.class_histogram | head -40 > histo-1.txt
sleep 600
jcmd <pid> GC.class_histogram | head -40 > histo-2.txt     # diff: what grows?

# Expensive: full heap dump, STW for seconds per GB, file roughly the size of live heap
jcmd <pid> GC.heap_dump -gz=1 /dumps/app-$(date +%s).hprof

# Low-overhead continuous recording incl. old object sampling (leak profiler)
jcmd <pid> JFR.start name=leak settings=profile duration=30m filename=/dumps/leak.jfr
```

Operational rules:

- **Drain the pod first** (remove from Service endpoints / mark unready) before a heap dump; a 16 GB dump can pause the JVM for tens of seconds and fail liveness probes, which would kill the pod mid-dump. Temporarily relax the liveness probe.
- Ensure the target filesystem has space for the dump.
- Heap dumps contain **customer data and secrets**. Treat them as sensitive: encrypted storage, restricted access, deleted after analysis.

## Step 3: analyze in Eclipse MAT

Key concepts:

- **Shallow size**: memory of the object itself.
- **Retained size**: memory that would be freed if this object were collected, i.e. everything only reachable through it.
- **Dominator tree**: object X dominates Y if every path from GC roots to Y goes through X. The top of the dominator tree sorted by retained size is usually the answer.
- **Path to GC roots (excluding weak/soft references)**: the reference chain keeping it alive; this names the guilty field.

```text
Leak Suspects report (illustrative)
One instance of "java.util.concurrent.ConcurrentHashMap" loaded by "app class loader"
occupies 3,412,551,920 (78.4%) bytes.
Path: com.acme.pricing.QuoteCache.CACHE (static) -> ConcurrentHashMap -> Node[] -> ...
Keywords: com.acme.pricing.QuoteCache, java.util.concurrent.ConcurrentHashMap
```

Other useful views: **Histogram grouped by class loader** (classloader leaks), **Duplicate strings**, OQL queries such as counting entries in a specific map, and comparing two dumps.

## Step 4: the usual suspects and fixes

| Cause | How it looks in MAT | Fix |
|---|---|---|
| Unbounded cache / static `Map` | huge `HashMap`/`ConcurrentHashMap` under a static field | Caffeine with `maximumSize`/`expireAfterWrite`; key cardinality review |
| Mutable keys or missing `equals`/`hashCode` | map with many "equal" keys, low hit rate | Immutable keys, records |
| `ThreadLocal` in pooled threads | `Thread` → `threadLocals` → `ThreadLocalMap` entries | `try { set } finally { remove() }`; Spring/MDC cleanup filters |
| Listeners/observers never removed | listener lists growing in event buses | deregister in lifecycle hooks, weak listeners |
| Unbounded queues | `LinkedBlockingQueue` with millions of tasks | bounded queue + rejection/backpressure |
| Huge query results / file loads | big `ArrayList` of entities, `byte[]` | pagination, `Stream<T>` with fetch size, streaming parsers |
| Hibernate first-level cache in batch jobs | `StatefulPersistenceContext` holding all entities | `flush()` + `clear()` every N rows, or `StatelessSession` |
| Metrics with unbounded tags | `MeterRegistry` with millions of meters | never tag by user id/URL with ids; `MeterFilter.maximumAllowableTags` |
| Classloader leak | many instances of the same class from different loaders | stop threads, deregister JDBC drivers, avoid static refs across loaders |
| Native: direct buffers, Netty, compressors | heap small, RSS large | NMT, Netty leak detector, close `Inflater`/`Deflater` |

### ThreadLocal leak, concretely

```java
// BROKEN: Tomcat worker threads live forever, so does each thread's TenantContext
public class TenantFilter extends OncePerRequestFilter {
    static final ThreadLocal<TenantContext> CTX = new ThreadLocal<>();

    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, FilterChain chain)
            throws ServletException, IOException {
        CTX.set(TenantContext.load(req));   // may hold large permission sets
        chain.doFilter(req, res);
        // missing CTX.remove(): leaks AND leaks the previous tenant's data into the next request
    }
}

// FIXED
try {
    CTX.set(TenantContext.load(req));
    chain.doFilter(req, res);
} finally {
    CTX.remove();
}
```

On Java 21+, `ScopedValue` (preview in 21, finalized in JDK 25) avoids this class of bug because the binding ends with the scope.

### Bounded cache instead of a map

```java
Cache<QuoteKey, Quote> quotes = Caffeine.newBuilder()
        .maximumSize(100_000)                 // hard bound on entries
        .expireAfterWrite(Duration.ofMinutes(5))
        .recordStats()                        // exposes hit rate and evictions to Micrometer
        .build();
```

## Native memory: when the heap looks fine

```bash
-XX:NativeMemoryTracking=summary            # ~5-10% overhead in some workloads; enable deliberately
jcmd <pid> VM.native_memory baseline
# ... wait ...
jcmd <pid> VM.native_memory summary.diff     # which category grew: Thread, Class, Internal, Other (direct buffers)?
```

NMT does not see memory allocated by native libraries via `malloc` outside the JVM's tracking (some JNI libraries) nor glibc fragmentation. Classic fixes: `MALLOC_ARENA_MAX=2`, switching to jemalloc, capping `-XX:MaxDirectMemorySize`, and limiting thread counts.

## Production story

An order-history service was OOM-killed roughly every 18 hours. Heap-after-GC rose in a straight line, independent of traffic, which pointed to background retention. Two histograms 30 minutes apart showed `io.micrometer.core.instrument.Tag` and `Meter$Id` instances growing fastest. The heap dump confirmed it: a custom `Timer` was tagged with the full request URI, including order ids, creating a new meter per order; the registry held several million meters. The fix was to tag with the URI template (`/orders/{id}`), add a `MeterFilter` capping tag cardinality, and alert on `jvm.gc.live.data.size` growth. Pods have run for weeks since. The lesson: leaks are often in "infrastructure" code nobody suspects.

## Common follow-ups

- **"Can Java leak memory with a GC?"** Yes: the GC frees unreachable objects; it cannot know you will never use a reachable one.
- **"Weak vs soft references for caches?"** `WeakHashMap` keys disappear at the next GC once unreferenced (good for metadata attached to objects). Soft references are cleared under memory pressure, which makes GC behavior unpredictable; prefer explicit size bounds.
- **"Heap dump is 30 GB, now what?"** Analyze on a big machine with MAT in headless mode (`ParseHeapDump.sh ... org.eclipse.mat.api:suspects`), or rely on histograms plus JFR `OldObjectSample` events.
- **"How do you prevent leaks?"** Bounded everything (caches, queues, pools), lifecycle-managed resources, soak tests of several hours, and alerts on heap after GC.
- **"Should I just raise `-Xmx`?"** Only as a temporary mitigation; it delays the crash and makes each GC slower.

## Pitfalls

- Looking at total heap usage instead of usage **after** GC.
- Taking a heap dump on a live pod receiving traffic, getting it killed by the liveness probe.
- Writing dumps into the container's ephemeral filesystem, lost on restart.
- Restarting pods on a schedule as the permanent "fix".
- Forgetting that heap dumps contain PII.
- Only checking the heap when the container OOM-kill is native.
