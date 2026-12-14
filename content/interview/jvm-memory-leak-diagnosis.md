---
title: A service's heap keeps growing until OOM in production. How do you investigate?
topic: jvm
kind: concept
difficulty: hard
tags: [troubleshooting, heap-dump, production, memory-leak, eclipse-mat, jfr, native-memory]
order: 30
spokenAnswer: >-
  First I stabilize. If pods are crashing, I roll back or add replicas so users are fine while I investigate. Then I
  confirm it is really a leak, and not just a heap that is too small or a traffic spike. The signal I trust is old
  generation usage after each full or mixed GC. A sawtooth with a flat floor is healthy. A floor that keeps rising
  over hours is a leak. Next I capture evidence. Every service I run has HeapDumpOnOutOfMemoryError pointing to a
  persistent volume. For a live process I take a class histogram with jcmd, which is cheap. I compare two of them
  taken some minutes apart to see which classes keep growing. If I need the full picture, I take a heap dump with jcmd
  GC dot heap dump. I do it on a pod I have removed from the load balancer, because the dump pauses the JVM. I open it
  in Eclipse MAT. I look at the leak suspects report, the dominator tree, and the path to GC roots of the biggest
  retainers. That usually points straight at one field. Typical causes are unbounded caches or static maps,
  ThreadLocals in pooled threads, listeners that are never removed, huge result sets loaded into memory, and
  classloader leaks. If the heap looks fine but the container still gets OOM killed, the problem is native memory. So
  I use Native Memory Tracking. After the fix, I add an alert on heap after GC and a soak test, so it does not come
  back.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A memory leak in Java is **unintended reachability**. These are objects the program will never use again, but a GC root still references them. You investigate in a pipeline: **mitigate → confirm (heap-after-GC trend) → capture (histogram, heap dump, JFR) → analyze (dominators, paths to GC roots) → fix → prevent (alerts, bounded structures, soak tests)**. Always tell **heap** OOM apart from **native/container** OOM. They need different tools.

## Step 0: what kind of "out of memory" is it?

| Symptom | Where | First tool |
|---|---|---|
| `OutOfMemoryError: Java heap space` | heap | GC logs, heap dump |
| `OutOfMemoryError: GC overhead limit exceeded` | heap, GC spends >98% of the time | same as above |
| `OutOfMemoryError: Metaspace` | class metadata | class loader stats (`jcmd VM.classloader_stats`), look for a classloader leak |
| `OutOfMemoryError: Direct buffer memory` | `ByteBuffer.allocateDirect`, Netty | NMT, `-XX:MaxDirectMemorySize`, buffer leak detection |
| `unable to create native thread` | threads / OS limits | thread dump, thread count metric |
| Pod `OOMKilled` (exit 137), no Java OOM | RSS went over the container limit | NMT, `pmap`, glibc arenas |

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
- GC log lines: usage after mixed/full GC goes up every cycle. GCs get more frequent, and each one frees less.
- The classic end state: full GCs run back to back, GC threads use 100% CPU, latency collapses, and then you get the OOM. So a leak often looks like a **CPU problem** first.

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

- **Drain the pod first** before a heap dump (remove it from the Service endpoints, or mark it unready). A 16 GB dump can pause the JVM for tens of seconds. That can fail the liveness probes, which would kill the pod in the middle of the dump. Relax the liveness probe for a while.
- Make sure the target filesystem has space for the dump.
- Heap dumps contain **customer data and secrets**. Treat them as sensitive. Use encrypted storage, limit access, and delete them after analysis.

## Step 3: analyze in Eclipse MAT

Key ideas:

- **Shallow size**: the memory of the object itself.
- **Retained size**: the memory that would be freed if this object were collected. In other words, everything that is only reachable through it.
- **Dominator tree**: object X dominates Y if every path from the GC roots to Y goes through X. Sort the dominator tree by retained size. The top entry is usually your answer.
- **Path to GC roots (excluding weak/soft references)**: the chain of references that keeps the object alive. This names the guilty field.

```text
Leak Suspects report (illustrative)
One instance of "java.util.concurrent.ConcurrentHashMap" loaded by "app class loader"
occupies 3,412,551,920 (78.4%) bytes.
Path: com.acme.pricing.QuoteCache.CACHE (static) -> ConcurrentHashMap -> Node[] -> ...
Keywords: com.acme.pricing.QuoteCache, java.util.concurrent.ConcurrentHashMap
```

Other useful views: **Histogram grouped by class loader** (for classloader leaks), **Duplicate strings**, OQL queries (for example, counting entries in one map), and comparing two dumps.

## Step 4: the usual suspects and fixes

| Cause | How it looks in MAT | Fix |
|---|---|---|
| Unbounded cache / static `Map` | a huge `HashMap`/`ConcurrentHashMap` under a static field | Caffeine with `maximumSize`/`expireAfterWrite`; review key cardinality |
| Mutable keys or missing `equals`/`hashCode` | a map with many "equal" keys and a low hit rate | Immutable keys, records |
| `ThreadLocal` in pooled threads | `Thread` → `threadLocals` → `ThreadLocalMap` entries | `try { set } finally { remove() }`; Spring/MDC cleanup filters |
| Listeners/observers never removed | listener lists that grow in event buses | deregister in lifecycle hooks, weak listeners |
| Unbounded queues | `LinkedBlockingQueue` with millions of tasks | bounded queue + rejection/backpressure |
| Huge query results / file loads | a big `ArrayList` of entities, `byte[]` | pagination, `Stream<T>` with fetch size, streaming parsers |
| Hibernate first-level cache in batch jobs | `StatefulPersistenceContext` holds all entities | `flush()` + `clear()` every N rows, or `StatelessSession` |
| Metrics with unbounded tags | `MeterRegistry` with millions of meters | never tag by user id or by a URL with ids; `MeterFilter.maximumAllowableTags` |
| Classloader leak | many instances of the same class from different loaders | stop threads, deregister JDBC drivers, avoid static refs across loaders |
| Native: direct buffers, Netty, compressors | heap is small, RSS is large | NMT, Netty leak detector, close `Inflater`/`Deflater` |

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

On Java 21+, `ScopedValue` (preview in 21, final in JDK 25) avoids this whole class of bug. The binding ends when the scope ends.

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

NMT has blind spots. It does not see memory that native libraries allocate with `malloc` outside the JVM's tracking (some JNI libraries). It also does not see glibc fragmentation. The classic fixes are `MALLOC_ARENA_MAX=2`, switching to jemalloc, capping `-XX:MaxDirectMemorySize`, and limiting thread counts.

## Production story

An order-history service was OOM-killed about every 18 hours. Heap-after-GC rose in a straight line, and it did not depend on traffic. That pointed to background retention. Two histograms taken 30 minutes apart showed that `io.micrometer.core.instrument.Tag` and `Meter$Id` instances grew the fastest. The heap dump confirmed it. A custom `Timer` was tagged with the full request URI, including order ids. So it created a new meter for every order, and the registry held several million meters. The fix had three parts. Tag with the URI template (`/orders/{id}`). Add a `MeterFilter` that caps tag cardinality. And alert on growth of `jvm.gc.live.data.size`. The pods have run for weeks since then. The lesson: leaks often hide in "infrastructure" code that nobody suspects.

## Common follow-ups

- **"Can Java leak memory with a GC?"** Yes. The GC frees unreachable objects. It cannot know that you will never use a reachable one.
- **"Weak vs soft references for caches?"** `WeakHashMap` keys disappear at the next GC once nothing else references them. That is good for metadata attached to objects. Soft references are cleared under memory pressure, which makes GC behavior hard to predict. Prefer explicit size limits.
- **"Heap dump is 30 GB, now what?"** Analyze it on a big machine with MAT in headless mode (`ParseHeapDump.sh ... org.eclipse.mat.api:suspects`). Or rely on histograms plus JFR `OldObjectSample` events.
- **"How do you prevent leaks?"** Bound everything (caches, queues, pools). Use lifecycle-managed resources. Run soak tests that last several hours. And alert on heap after GC.
- **"Should I just raise `-Xmx`?"** Only as a temporary fix. It delays the crash, and it makes each GC slower.

## Pitfalls

- Looking at total heap usage instead of usage **after** GC.
- Taking a heap dump on a live pod that gets traffic, so the liveness probe kills it.
- Writing dumps to the container's ephemeral filesystem, where they are lost on restart.
- Restarting pods on a schedule as the permanent "fix".
- Forgetting that heap dumps contain PII.
- Only checking the heap when the container OOM-kill is really native.
