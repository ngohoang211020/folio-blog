-- Auto-generated D1 content update

UPDATE interview_questions SET title = 'How does the JIT compiler work, and why do Java services need warm-up?', spoken_answer = 'When a Java service starts, the JVM first has to load, verify, and initialize thousands of classes. Then it runs bytecode in the interpreter, which is slow. While it interprets, it counts method calls and loop iterations. It also collects a profile, such as which types really show up at each call site and which branches are taken. With tiered compilation, warm methods are compiled quickly by C1 with profiling code. Hot methods are compiled again by C2, the optimizing compiler. C2 uses the profile to inline aggressively, remove allocations with escape analysis, remove locks, and devirtualize calls. Many of these optimizations are speculative. So if an assumption breaks, for example a new subclass appears at a call site, the JVM deoptimizes back to the interpreter and compiles again later. All of this means a fresh instance is slow for its first seconds or minutes. You see high CPU from compiler threads and bad latency. In production I handle it with readiness probes that only open after a warm-up phase, synthetic warm-up requests, and gradual traffic shifting. For startup itself I use Class Data Sharing or the newer Leyden AOT cache. I use CRaC checkpoint and restore where it fits. And I use GraalVM native image when fast startup and low memory matter more than peak throughput.', content = '## TL;DR

A JVM starts **cold**. Classes must be loaded and linked. Code runs in the interpreter. And the JIT needs *profiles* before it can produce fast machine code. HotSpot''s **tiered compilation** (interpreter → C1 → C2) takes you from slow to very fast in seconds to minutes. It uses speculative, profile-guided optimizations that can be undone (**deoptimization**). So warm-up is a real production problem. The first requests after a deploy are slow, and CPU is high. You have two kinds of tools. There is traffic management (readiness, gradual rollout, warm-up requests). And there are startup technologies (CDS/AOT cache, CRaC, native image).

## Phase 1: class loading

```mermaid
flowchart LR
    L["Loading: find bytes, define Class"] --> V["Verify: bytecode safety"]
    V --> P["Prepare: allocate statics, default values"]
    P --> R["Resolve: symbolic refs to direct refs (lazy)"]
    R --> I["Initialize: run static init (clinit), once, thread-safe"]
```

- **Loaders**: there are three built-in ones. Bootstrap loads core `java.*` classes from the runtime image. Platform loads the other JDK modules. Application/System loads your classpath or module path. Frameworks add their own loaders. For example, Spring Boot has `LaunchedClassLoader` for nested jars, and app servers use one per web app.
- **Parent delegation**: a loader asks its parent first. So nobody can replace `java.lang.String` with their own version. A class''s identity is *(name, defining loader)*. If two loaders load the same class, you get `ClassCastException: Foo cannot be cast to Foo`.
- **Initialization** happens on first active use. That means a new instance, a static method call, or access to a non-constant static field. The JVM promises it runs once, under a lock. This is why the **holder idiom** gives you a lazy, thread-safe singleton:

```java
public final class Registry {
    private Registry() {}
    private static final class Holder {          // not initialized until getInstance() is called
        static final Registry INSTANCE = new Registry();
    }
    public static Registry getInstance() { return Holder.INSTANCE; }
}
```

A Spring Boot app usually loads 10,000-20,000+ classes at startup. That alone is a big part of startup time, and it is exactly what CDS attacks.

## Phase 2: interpretation and profiling

The template interpreter runs the bytecode. For each method it keeps **invocation counters** and **back-edge (loop) counters**. It also keeps a `MethodData` profile. This holds receiver types at virtual call sites, branch frequencies, null checks seen, and so on.

## Phase 3: tiered compilation

```mermaid
stateDiagram-v2
    [*] --> Level0: interpreter, profiling
    Level0 --> Level3: warm (about 200 invocations or loop back-edges)
    Level3 --> Level4: hot (thousands of invocations)
    Level0 --> Level1: trivial method
    Level4 --> Level0: deoptimization (assumption broken)
    Level3: C1 with full profiling
    Level4: C2 optimized
    Level1: C1 no profiling
```

| Level | Compiler | Purpose |
|---|---|---|
| 0 | Interpreter | runs everything first and collects basic counts |
| 1 | C1, no profiling | trivial methods (getters), where profiling is useless |
| 2 | C1, limited profiling | used when the C2 queue is long |
| 3 | C1, full profiling | fast to compile, collects types and branches for C2 |
| 4 | C2 (or Graal JIT) | heavily optimized code that uses the profile |

The thresholds are adaptive. They grow with the length of the compile queue. The defaults people usually quote are about 200 invocations for tier 3 and about 5,000-15,000 for tier 4. Compiled code lives in the **code cache**. It has been segmented since Java 9, and with tiered compilation 240 MB is reserved by default. If it fills up, the JIT stops compiling, and performance stays bad for good. Watch for "CodeCache is full" warnings.

**On-Stack Replacement (OSR)**: think of a long-running loop in a method that is called only once (a `main` loop, a batch job). OSR can switch that loop to compiled code while it is still running.

## What C2 does with the profile

| Optimization | What it means | Why it matters |
|---|---|---|
| Inlining | Copies the callee''s body into the caller (small and hot methods, up to bytecode-size limits) | It makes almost every other optimization possible |
| Devirtualization | If a call site only ever saw `ArrayList`, call it directly, protected by a type check | Interfaces cost almost nothing when monomorphic |
| Escape analysis + scalar replacement | The object never leaves the method, so its fields become locals: no allocation | Iterators and small temporary objects become free |
| Lock elision / coarsening | Remove locks on objects that do not escape; merge locks that sit next to each other | A `StringBuffer` in a local scope costs ~nothing |
| Loop opts | Unrolling, range-check elimination, vectorization (SIMD) | Tight numeric loops get close to C speed |
| Intrinsics | Hand-written assembly for `System.arraycopy`, `String.equals`, CRC32, AES | Big wins for common JDK methods |
| Null-check / branch pruning | Rare branches are compiled as traps | Smaller, faster code |

Call sites matter here. **Monomorphic** sites (1 type) and **bimorphic** sites (2 types) get inlined. **Megamorphic** sites (3+ types) fall back to a virtual call through the vtable/itable. They also block further inlining.

### Deoptimization

```java
interface Discount { long apply(long cents); }
// For 10 minutes only NoDiscount was seen -> C2 inlined it with a type guard.
// A promotion starts and PercentDiscount appears at the same call site:
// the guard fails, the frame is deoptimized to the interpreter, then recompiled (now bimorphic).
```

Deopt storms show up as latency spikes after the traffic pattern changes. You can find them with `-Xlog:jit+compilation=debug` or JFR''s `jdk.Deoptimization` events.

## Why warm-up hurts in production

- The first requests run interpreted code. They also trigger class loading, lazy Spring bean init, connection pool filling, TLS handshakes, and cache misses.
- **Compiler threads** fight with request threads for CPU. With a CPU limit of 1-2 cores, warm-up can last minutes, and p99 can be 10x worse.
- Kubernetes may send full traffic as soon as the readiness probe passes. So a rolling deploy causes a visible latency spike.

## Warm-up and startup strategies

| Technique | What it saves | Trade-offs |
|---|---|---|
| Readiness gating + warm-up requests | Builds the JIT profile and caches before real traffic | Slower rollout; warm-up must run the real code paths |
| Gradual traffic shift (slow start in LB, canary) | Spreads the cold cost over time | Needs mesh/LB support |
| More CPU at startup (no tight CPU limit, or burstable) | Faster compilation | Costs money; Kubernetes in-place resize helps |
| CDS / AppCDS (`-XX:SharedArchiveFile`, `-XX:+AutoCreateSharedArchive` in 19+) | Class parsing and verification: often 20-40% faster startup | The archive must match the JDK and the classpath |
| Leyden AOT cache (JDK 24+, JEP 483; profiles added in JDK 25, JEP 515) | Loaded and linked classes, plus method profiles so the JIT warms up faster | New; needs a training run; needs the same JDK |
| CRaC (checkpoint/restore, Azul and some other builds, Spring Boot 3.2+ support) | Restores a JVM that is already warm in tens of ms | You must close and reopen sockets and files; secrets and randomness end up in the snapshot; Linux only |
| GraalVM native image (Spring Boot 3 AOT) | Startup in tens of ms, low RSS | Closed world: reflection/proxy config, longer builds, lower peak throughput without PGO, no JIT at runtime |

```bash
# AppCDS with Spring Boot 3.3+: training run creates the archive
java -XX:ArchiveClassesAtExit=app.jsa -Dspring.context.exit=onRefresh -jar app.jar
java -XX:SharedArchiveFile=app.jsa -jar app.jar

# JDK 25 one-step AOT cache (Leyden)
java -XX:AOTCacheOutput=app.aot -jar app.jar     # training run
java -XX:AOTCache=app.aot -jar app.jar           # production
```

## A simple warm-up hook in Spring Boot

```java
@Component
class WarmUp implements ApplicationListener<ApplicationReadyEvent> {
    private final PricingService pricing;
    private final ApplicationEventPublisher events;

    WarmUp(PricingService pricing, ApplicationEventPublisher events) {
        this.pricing = pricing; this.events = events;
    }

    @Override public void onApplicationEvent(ApplicationReadyEvent e) {
        AvailabilityChangeEvent.publish(events, this, ReadinessState.REFUSING_TRAFFIC);
        for (int i = 0; i < 20_000; i++) {
            pricing.quote(SampleData.randomRequest());   // exercise real hot paths, no side effects
        }
        AvailabilityChangeEvent.publish(events, this, ReadinessState.ACCEPTING_TRAFFIC);
    }
}
```

Warm-up calls must have **no side effects** (no writes, no real payments). They must also look like real traffic. If you warm up the wrong types, you can even cause deoptimizations later.

## Production story

A team moved a quote service from VMs to Kubernetes with a 1-CPU limit. After each deploy, p99 jumped from 60 ms to over 2 s for several minutes. The HPA scaled up because of the CPU, which added even more cold pods. JFR showed C2 compiler threads using most of the CPU, plus a lot of class loading. The fix had four parts. They raised the CPU limit to 2 (requests stayed the same). They built an AppCDS archive into the Docker image. They added a warm-up phase behind the readiness probe. And they set a 2-minute slow start in the load balancer. After that, post-deploy p99 stayed under 120 ms.

## Common follow-ups

- **"Should I disable tiered compilation?"** Almost never. `-XX:-TieredCompilation` delays good code. Older advice for huge heaps does not apply today.
- **"How do I see what got compiled?"** Use `-XX:+PrintCompilation`, JFR compilation events, or JITWatch on `-XX:+LogCompilation` output.
- **"Why are microbenchmarks wrong without JMH?"** Because of no warm-up, dead-code elimination, OSR artifacts, and constant folding. JMH handles forks, warm-up iterations, and blackholes for you.
- **"Graal JIT vs C2?"** GraalVM can replace C2 with the Graal compiler, which is written in Java. It is stronger at some optimizations, like partial escape analysis.
- **"Class loading in containers: what is a metaspace leak?"** You keep creating class loaders (dynamic proxies, scripting engines, redeploys). Their classes cannot be unloaded, because something still references them.

## Pitfalls

- Judging performance from the first minute after startup.
- Warm-up traffic that has side effects, or that uses unrealistic types.
- Tight CPU limits that starve the compiler threads.
- A code cache that is too small for very large apps (`-XX:ReservedCodeCacheSize`).
- Huge methods. By default, C2 refuses to compile methods above `HugeMethodLimit` (8000 bytecodes).
- Assuming native image is a free win. Measure peak throughput and memory under real load.
' WHERE slug = 'jvm-jit-classloading';
UPDATE interview_questions SET title = 'A service''s heap keeps growing until OOM in production. How do you investigate?', spoken_answer = 'First I stabilize. If pods are crashing, I roll back or add replicas so users are fine while I investigate. Then I confirm it is really a leak, and not just a heap that is too small or a traffic spike. The signal I trust is old generation usage after each full or mixed GC. A sawtooth with a flat floor is healthy. A floor that keeps rising over hours is a leak. Next I capture evidence. Every service I run has HeapDumpOnOutOfMemoryError pointing to a persistent volume. For a live process I take a class histogram with jcmd, which is cheap. I compare two of them taken some minutes apart to see which classes keep growing. If I need the full picture, I take a heap dump with jcmd GC dot heap dump. I do it on a pod I have removed from the load balancer, because the dump pauses the JVM. I open it in Eclipse MAT. I look at the leak suspects report, the dominator tree, and the path to GC roots of the biggest retainers. That usually points straight at one field. Typical causes are unbounded caches or static maps, ThreadLocals in pooled threads, listeners that are never removed, huge result sets loaded into memory, and classloader leaks. If the heap looks fine but the container still gets OOM killed, the problem is native memory. So I use Native Memory Tracking. After the fix, I add an alert on heap after GC and a soak test, so it does not come back.', content = '## TL;DR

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
// BROKEN: Tomcat worker threads live forever, so does each thread''s TenantContext
public class TenantFilter extends OncePerRequestFilter {
    static final ThreadLocal<TenantContext> CTX = new ThreadLocal<>();

    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, FilterChain chain)
            throws ServletException, IOException {
        CTX.set(TenantContext.load(req));   // may hold large permission sets
        chain.doFilter(req, res);
        // missing CTX.remove(): leaks AND leaks the previous tenant''s data into the next request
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

NMT has blind spots. It does not see memory that native libraries allocate with `malloc` outside the JVM''s tracking (some JNI libraries). It also does not see glibc fragmentation. The classic fixes are `MALLOC_ARENA_MAX=2`, switching to jemalloc, capping `-XX:MaxDirectMemorySize`, and limiting thread counts.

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
- Writing dumps to the container''s ephemeral filesystem, where they are lost on restart.
- Restarting pods on a schedule as the permanent "fix".
- Forgetting that heap dumps contain PII.
- Only checking the heap when the container OOM-kill is really native.
' WHERE slug = 'jvm-memory-leak-diagnosis';
UPDATE interview_questions SET title = 'Describe the JVM memory areas. What lives on the heap vs the stack vs metaspace?', spoken_answer = 'I split JVM memory into per-thread areas and shared areas. Each thread has its own stack. The stack is made of frames, one per method call. A frame holds local variables, the operand stack, and the return address. Primitive locals and references live there. The stack is freed automatically when the method returns, so the GC never touches it. Each thread also has a program counter. The heap is shared. It holds all objects and arrays, including the string pool since Java 7. The garbage collector manages it, and it is usually split into young and old generations. Metaspace replaced PermGen in Java 8. It holds class metadata in native memory. So it grows outside the heap, and it is only bounded if I set MaxMetaspaceSize. Then there is the code cache for JIT-compiled code. And there is other native memory: direct byte buffers, the thread stacks themselves, GC data structures, and memory used by native libraries. This matters a lot in containers, because the pod limit has to cover all of it, not just the heap. So I set MaxRAMPercentage to around 70 to 75 percent. I keep thread counts sane, and I cap direct memory if I use Netty. When the pod is OOM killed but the heap looks fine, I use Native Memory Tracking to find which area is growing.', content = '## TL;DR

The JVM process uses **much more memory than the heap**. Each thread has a stack and a PC register. Shared areas are the heap (objects managed by the GC), metaspace (class metadata, native), and the code cache (JIT output). On top of that come native allocations for direct buffers, GC bookkeeping, symbols, and libraries. Each area has its own errors, tuning flags, and diagnostic tools. In containers, the **sum** must stay below the memory limit. If it does not, the kernel OOM-kills the process, and you get no Java stack trace.

## The map

```mermaid
flowchart TB
    subgraph PerThread["Per thread"]
        ST["Java stack: frames (locals, operand stack)"]
        PC[PC register]
        NS[Native method stack]
    end
    subgraph Shared["Shared by all threads"]
        subgraph HeapBox["Heap (-Xmx)"]
            Y["Young: Eden + Survivors"]
            O["Old generation"]
        end
        MS["Metaspace (native)"]
        CC["Code cache (native)"]
        DM["Direct buffers, GC structures, symbols, malloc (native)"]
    end
```

| Area | Per thread / shared | Contents | Sized by | Error when full |
|---|---|---|---|---|
| Java stack | per thread | frames: locals, operand stack, frame data | `-Xss` (default 1 MB on 64-bit Linux) | `StackOverflowError` |
| PC register | per thread | address of the current bytecode | n/a | n/a |
| Heap | shared | objects, arrays, string pool, the *values* of static fields (the objects) | `-Xmx`, `-Xms`, `MaxRAMPercentage` | `OOM: Java heap space` |
| Metaspace | shared, native | class metadata, method bytecode, constant pools | `MaxMetaspaceSize` (no limit by default) | `OOM: Metaspace` |
| Compressed class space | shared, native | the compressed class pointers part of metaspace | `CompressedClassSpaceSize` (1 GB default) | `OOM: Compressed class space` |
| Code cache | shared, native | JIT-compiled code, stubs | `ReservedCodeCacheSize` (240 MB with tiered) | the JIT stops: "CodeCache is full" |
| Direct memory | shared, native | `ByteBuffer.allocateDirect`, NIO, Netty | `MaxDirectMemorySize` (defaults to ~max heap) | `OOM: Direct buffer memory` |
| Thread stacks (native side) | per thread | virtual memory reserved for each thread | `-Xss` × threads | `unable to create native thread` |

## Stack vs heap, concretely

```java
public Order createOrder(long customerId, List<Item> items) {
    int count = items.size();                         // primitive local -> stack slot
    BigDecimal total = BigDecimal.ZERO;               // reference on stack, object on heap (shared constant)
    for (Item i : items) {                            // iterator object: heap (or scalar-replaced, see below)
        total = total.add(i.price());                 // each add() creates a new BigDecimal on the heap
    }
    var order = new Order(customerId, items, total);  // reference on stack, Order object on heap
    return order;                                     // the reference escapes to the caller
}
```

- When the method returns, its frame is popped right away. The GC has nothing to do.
- Objects stay alive as long as something reachable points to them.
- Static fields: the *reference* lives with the class, in the `java.lang.Class` mirror object (on the heap since Java 7). The object itself is on the heap.
- With virtual threads (Java 21), the stack frames of a parked virtual thread are copied to **heap** objects (stack chunks). This is why you can afford millions of virtual threads.

### Escape analysis

"All objects live on the heap" is the logical model. But C2''s escape analysis can prove that an object never leaves the method (or thread). Then it can **scalar-replace** it. Its fields become locals in registers or stack slots, and no allocation happens at all. Iterators in simple loops and small temporary value objects often disappear this way. Keep in mind this is an optimization, not a guarantee. It only happens in compiled, hot code.

## Heap layout and the generations

- **Young generation**: Eden plus two Survivor spaces. New objects go to Eden, allocated through thread-local allocation buffers. Minor GCs copy the live objects out.
- **Old generation**: objects that survived several young GCs (the tenuring threshold is up to 15), and large objects ("humongous" in G1).
- G1 and generational ZGC manage these as **regions/pages**, not as fixed contiguous spaces. But the generational idea is the same.
- **Object layout**: a 12-byte header with compressed class pointers (mark word + klass pointer), then the fields, then padding to 8 bytes. JDK 24''s compact object headers (JEP 450, experimental, `-XX:+UseCompactObjectHeaders`) shrink the header to 8 bytes. JDK 25 made it a product feature.
- **Compressed oops**: with heaps under ~32 GB, references take 4 bytes instead of 8. So going from a 31 GB heap to a 33 GB heap can actually *reduce* the space you can use. Keep heaps under ~31 GB, unless you go much bigger.

## Metaspace: PermGen''s replacement

- In Java 7 and earlier, class metadata and interned strings lived in **PermGen**, a fixed-size part of the heap. Seeing `OOM: PermGen space` after redeploys was normal.
- Java 7 moved interned strings and static values to the heap. Java 8 replaced PermGen with **Metaspace** in native memory.
- Metaspace is freed when a **class loader** becomes unreachable. All its classes go at once. Leaks come from loaders that stay reachable. Examples: hot redeploy in app servers, frameworks that generate classes per request (dynamic proxies, Groovy/JS script engines that compile scripts again and again), or caches keyed by `Class`.
- Metaspace with no limit can eat the container''s memory. So I set `-XX:MaxMetaspaceSize` (for example 256-512 MB for typical Spring apps). That way a leak fails loudly, instead of getting the pod OOM-killed.

```bash
jcmd <pid> VM.metaspace           # usage per loader type, fragmentation
jcmd <pid> VM.classloader_stats   # how many loaders, classes per loader
```

## Containers: the practical part

```mermaid
flowchart LR
    L["Container limit e.g. 2 GiB"] --> H["Heap ~70-75%"]
    L --> M["Metaspace ~100-250 MB"]
    L --> T["Threads: count x stack (committed part)"]
    L --> C["Code cache ~50-240 MB"]
    L --> D["Direct / Netty buffers"]
    L --> G["GC structures (G1 remsets, ZGC metadata)"]
    L --> X["malloc arenas, libraries, page cache headroom"]
```

Since Java 10 (and 8u191), the JVM reads cgroup limits (v1 and v2) for CPU and memory. The default max heap is **25%** of the container limit. That wastes memory for typical services, so set it yourself:

```bash
JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 \
  -XX:MaxMetaspaceSize=256m \
  -XX:MaxDirectMemorySize=256m \
  -XX:+ExitOnOutOfMemoryError \
  -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps"
```

How much headroom do you need? Measure it. Typical Spring Boot services use about 250-500 MB of non-heap memory. Services with lots of Netty or lots of threads use more. For small containers (under 1 GiB), 75% heap is often too aggressive. 60-65% is safer.

### Diagnosing a native OOM-kill

```bash
java -XX:NativeMemoryTracking=summary ...      # adds some overhead; enable when investigating
jcmd <pid> VM.native_memory summary
# Output categories: Java Heap, Class, Thread, Code, GC, Compiler, Internal, Other, Symbol, Arena Chunk ...
jcmd <pid> VM.native_memory baseline           # later: summary.diff to see what grows
```

What if the NMT totals are stable but RSS keeps growing? Then suspect memory the JVM cannot see. That can be glibc malloc arena fragmentation (`MALLOC_ARENA_MAX=2` or jemalloc), JNI libraries, or memory-mapped files.

## Production story

A Spring Cloud Gateway service (Netty) ran in 1 GiB pods with `-Xmx768m`. Pods got `OOMKilled` during load spikes. Yet the heap graphs peaked at only 600 MB, and no heap dump ever showed up. Why? The kernel killed the process, not the JVM. NMT showed "Other" (direct buffers) climbing to ~300 MB during spikes. On top of that came ~120 MB metaspace, ~60 MB threads, and ~80 MB for code cache and GC. The sum went over 1 GiB. The fix had three parts. They used `MaxRAMPercentage=60` instead of a fixed `-Xmx`. They set `-XX:MaxDirectMemorySize=192m`, so Netty applies backpressure through its pooled allocator limits instead of growing. And they raised the pod limit to 1.25 GiB. The OOM-kills stopped. Now, when direct memory runs out, it shows up as a Java error with a stack trace.

## Common follow-ups

- **"Where are static variables stored?"** Since Java 7, the static field slots live with the class mirror (the `java.lang.Class` instance) on the heap. The objects they point to are normal heap objects. The *metadata* about the field is in metaspace.
- **"Is the string pool on the heap?"** Yes, since Java 7. Its hashtable structure is native.
- **"What causes `StackOverflowError`?"** Deep or unbounded recursion (for example a bidirectional JPA `toString`, or recursive JSON serialization). Raising `-Xss` is only a patch. Fix the recursion, or turn it into a loop.
- **"Does the JMM relate to these areas?"** No, it is a different concept. The Java Memory Model defines visibility and ordering between threads (happens-before), not the physical layout. Interviewers sometimes mix them up, so clarify politely.
- **"Why is RSS bigger than -Xmx right after startup?"** Because metaspace, the code cache, thread stacks, GC data structures, and the CDS archive all live outside the heap.

## Pitfalls

- Setting `-Xmx` equal to the container limit.
- Relying on the 25% default heap in containers.
- Leaving metaspace and direct memory unbounded in small pods.
- Thousands of platform threads, each with the default 1 MB stack reservation (prefer virtual threads or bounded pools).
- Heaps just above 32 GB, which lose compressed oops.
- Assuming "no Java OOM" means "no memory problem". Check `kubectl describe pod` for `OOMKilled`.
' WHERE slug = 'jvm-memory-model-areas';
UPDATE interview_questions SET title = 'CPU is at 100% on one Java pod. Walk me through finding the cause.', spoken_answer = 'First I limit the blast radius. If only one pod is hot, I take it out of the load balancer instead of killing it, because I want to keep the evidence. If many pods are hot after a deploy, I roll back first and debug second. Then I split the problem in two. Is the CPU going to garbage collection, or to application threads? GC logs, or the GC pause and GC CPU metrics, answer that in a minute. If the old generation is almost full and the JVM runs collections back to back, it is really a memory problem that looks like a CPU problem. If it is application threads, I find the hottest native threads with top dash H on the Java process. I convert the thread id to hex and match it to the nid field in a thread dump from jcmd Thread dot print. I take three dumps a few seconds apart. A stack that stays on the same frames in all three is the real hotspot. Even better, I run async-profiler for thirty seconds or start a JFR recording, and I look at a flame graph. It shows exactly where CPU time goes, with very low overhead. The usual causes are tight or infinite loops, catastrophic regex backtracking on user input, spinning on contended locks, heavy JSON serialization or logging, and retry storms. After the fix, I add a regression test and an alert on CPU and GC time. I also check whether a change in the traffic pattern triggered it.', content = '## TL;DR

Treat it like an incident: **mitigate, preserve evidence, classify, locate, fix, prevent**. The key fork is **GC vs application** CPU. For application CPU, **map OS threads to Java stacks** (top -H + thread dump) for a quick answer. Then use a **sampling profiler** (async-profiler, JFR) for a reliable one. Most production CPU spikes come from a short list of causes. If you know that list, you will be fast.

## The decision tree

```mermaid
flowchart TD
    A[Pod at 100% CPU] --> B{"One pod or all pods?"}
    B -- "all, after deploy" --> R[Roll back, then debug]
    B -- one --> D["Remove from LB, keep it alive"]
    R --> E
    D --> E{"GC threads or app threads?"}
    E -- GC --> G["Heap pressure: leak, undersized heap, allocation storm, see heap analysis"]
    E -- app --> H["top -H to find hot TIDs"]
    H --> I["Thread dumps x3, match nid"]
    I --> J["async-profiler / JFR flame graph"]
    J --> K{Pattern?}
    K --> K1[Loop / algorithmic blowup]
    K --> K2[Regex backtracking]
    K --> K3[Lock spinning / contention]
    K --> K4["Serialization / logging"]
    K --> K5[Retry storm / busy polling]
```

Also check the **container**. With a CPU limit, the pod may be **throttled** (CFS quota) and not truly saturated. If `container_cpu_cfs_throttled_periods_total` is rising, the limit is too low for bursts like JIT compilation or GC. It looks like "100% CPU", but it behaves like latency spikes.

## Step 1: GC or application?

```bash
jstat -gcutil <pid> 1000 10          # columns O (old %), FGC (full GC count), GCT (total GC time)
jcmd <pid> GC.heap_info
tail -f /logs/gc.log                  # back-to-back "Pause Full" or very frequent "Pause Young"
```

Say old gen sits at 95%+ and full GCs run all the time. Then GC threads (`G1 Conc#`, `GC Thread#`) will be at the top of the CPU list. The fix is on the memory side (leak analysis or heap sizing), not in hot code.

## Step 2: hot threads to Java stacks

```bash
# Inside the container (or via kubectl debug with a JDK image sharing the process namespace)
top -H -b -n 1 -p <pid> | head -20         # per-thread CPU; note the TID (e.g. 4127)
printf ''nid=0x%x\n'' 4127                   # -> nid=0x101f

for i in 1 2 3; do jcmd <pid> Thread.print -l > /tmp/td-$i.txt; sleep 5; done
grep -A 30 ''nid=0x101f'' /tmp/td-*.txt
```

```text
"http-nio-8080-exec-17" #63 daemon prio=5 os_prio=0 cpu=48213.55ms elapsed=612.3s tid=0x... nid=0x101f runnable
   java.lang.Thread.State: RUNNABLE
	at java.util.regex.Pattern$Loop.match(Pattern.java:...)
	at java.util.regex.Pattern$GroupTail.match(Pattern.java:...)
	at java.util.regex.Pattern$Loop.match(Pattern.java:...)
	...
	at com.acme.signup.EmailValidator.isValid(EmailValidator.java:21)
```

The `cpu=` field (JDK 11+) in the thread dump gives the total CPU used by each thread. So if you diff two dumps, you see which threads burned CPU in between, even without `top -H`. Since JDK 21, `jcmd <pid> Thread.dump_to_file -format=json` also covers virtual threads.

## Step 3: profile properly

Thread dumps are snapshots taken at safepoints, and that biases them. A sampling profiler is more accurate.

```bash
# async-profiler 3.x: CPU flame graph for 30 s, no safepoint bias, includes native and kernel frames
asprof -d 30 -e cpu -f /tmp/cpu.html <pid>
# wall-clock mode to see what threads wait on, allocation mode for GC pressure
asprof -d 30 -e wall -t -f /tmp/wall.html <pid>
asprof -d 30 -e alloc -f /tmp/alloc.html <pid>

# JFR: built in, ~1-2% overhead with the default profile
jcmd <pid> JFR.start name=cpu settings=profile duration=60s filename=/tmp/cpu.jfr
# open in JDK Mission Control: Method Profiling, Hot Methods, Lock Instances, GC
```

| Tool | Overhead | Strength | Limitation |
|---|---|---|---|
| `top -H` + thread dump | near zero | always there, fast first answer | snapshots, safepoint bias |
| async-profiler | low | accurate CPU/alloc/lock/wall flame graphs, native frames | needs the binary and perf events permission in containers |
| JFR + JMC | low (~1%) | built into the JDK, can record all the time, rich events | analysis is heavy on the UI |
| APM continuous profiler (Pyroscope, Datadog, etc.) | low | history: compare before and after a deploy | needs an agent and infrastructure |

**Reading a flame graph**: the x-axis is the share of samples (not time order). The y-axis is stack depth. Look for **wide plateaus** at the top. That is where the CPU really goes. A wide `Pattern$Loop` tower or a wide `ObjectMapper.writeValue` block names the culprit.

## Common causes and what they look like

| Symptom in profile / dump | Likely cause | Fix |
|---|---|---|
| Deep `java.util.regex.Pattern$Loop`, `$Branch` stacks | catastrophic backtracking, e.g. `(a+)+$` on long input | rewrite the regex (possessive/atomic groups), cap input length, timeouts |
| The same frames in a loop across all dumps | infinite loop (bad exit condition, concurrent `HashMap` changes on old JDKs) | fix the logic, use concurrent structures |
| `ObjectMapper`, `toString`, logging frames | serializing huge objects, debug logging in prod, building strings for logs | log less, parameterized logging, DTO projections |
| Lots of `Unsafe.park` + `LockSupport`, or `ObjectMonitor` spin | lock contention with spinning | shorter critical sections, sharding, lock-free structures |
| HTTP client / retry frames everywhere | retry storm against a failing dependency | exponential backoff with jitter, circuit breaker, retry budgets |
| `Thread.onSpinWait`, polling loops | busy-wait polling | blocking queues, scheduled polling |
| GC threads dominate | allocation storm or leak | allocation profiling, heap analysis |
| C2 `CompilerThread` dominates after a deploy | JIT warm-up | warm-up, more CPU at start, CDS/AOT cache |
| `Collections.sort`, nested loops on large lists | an O(n²) algorithm hit by bigger data | the right data structure, pagination |

### Example: catastrophic regex

```java
// BROKEN: nested quantifiers backtrack exponentially on inputs like "aaaa...aaaa!"
private static final Pattern EMAIL = Pattern.compile("^([a-zA-Z0-9]+)*@example\\.com$");

// FIXED: no nested quantifier, length check first
private static final Pattern EMAIL_SAFE = Pattern.compile("^[a-zA-Z0-9]++@example\\.com$"); // possessive

boolean isValid(String input) {
    if (input == null || input.length() > 254) return false;   // bound the work per request
    return EMAIL_SAFE.matcher(input).matches();
}
```

One malicious 40-character input against the broken pattern can burn seconds of CPU. A few requests at the same time can take down a pod. This is called ReDoS. It is a security issue as well as a performance one.

## Production story

On a Monday morning, one of eight pods of a signup service hit 100% CPU. Its latency exploded, while the other pods were fine. We removed it from the Service by changing a label. So Kubernetes kept it alive but stopped sending traffic to it. GC was normal. `top -H` showed four Tomcat threads at ~100% each. Three dumps showed all of them in `Pattern$Loop` under `EmailValidator`. The access log showed a bot sending a long string of letters with no `@`, again and again. The load balancer''s sticky sessions sent all of those requests to this one pod. The regex had a nested quantifier. Mitigation: a rate limit at the gateway. The fix had three parts. We used a possessive pattern plus a length check. We added a unit test with the malicious input and a timeout assertion. And we added a CPU-per-pod alert that compares each pod to the fleet median, not just to a fixed threshold.

## Mitigation menu while you investigate

- Roll back if the spike lines up with a deploy.
- Scale out (if the cause is load, not a poison request).
- Rate-limit or block the bad client or input at the gateway.
- Turn off the hot code path with a feature flag.
- Isolate the pod (relabel it) instead of deleting it, so you keep the evidence.

## Common follow-ups

- **"How do you get thread dumps in Kubernetes?"** Use `kubectl exec <pod> -- jcmd 1 Thread.print`. If the image is a slim JRE without `jcmd`, use `kubectl debug` with an ephemeral JDK container that shares the process namespace.
- **"Why three dumps?"** One snapshot can catch a thread at any random moment. If you see the same stack in several dumps, the thread is really stuck or looping there.
- **"High CPU but low throughput?"** That points to spinning, contention, GC thrashing, or CPU throttling. High CPU with high throughput may simply be load.
- **"Is it safe to profile in production?"** Yes. async-profiler and JFR are built for it, and the overhead is usually a few percent. Avoid instrumenting profilers, because they add overhead to every method.
- **"Virtual threads and CPU?"** CPU-bound work on virtual threads still uses carrier threads. Pinning or CPU-heavy tasks can take over the carriers. To see virtual threads in a dump, you need the JSON format.

## Pitfalls

- Restarting the pod first and losing all the evidence.
- Looking only at the average CPU across pods. One hot pod hides in the mean.
- Taking a single thread dump and trusting it.
- Forgetting about CPU throttling in containers.
- Blaming GC without checking the GC logs, or blaming code when GC is thrashing.
- Fixing it without a regression test that replays the bad input.
' WHERE slug = 'jvm-production-cpu-spike';
UPDATE interview_questions SET title = 'LeetCode 102 — Binary Tree Level Order Traversal', spoken_answer = 'The problem wants the node values grouped by depth. They go top to bottom, and left to right inside each depth. So the natural tool is breadth-first search with a queue. I push the root, then loop while the queue is not empty. At the start of each round, I take a snapshot of the queue size. That number is exactly how many nodes belong to the current level. I poll that many nodes and collect their values into a level list. I also add their non-null children to the queue, and those all belong to the next level. When the inner loop ends, I add the level list to the result. Every node goes into the queue once and out once, so time is O of n. The queue holds at most one full level plus part of the next. So space is O of the maximum width, which is about n over two for a complete tree. I would also mention the DFS option. There I pass the depth down the recursion and add to the result at that index. It uses O of height stack instead. The level size snapshot is the trick you can reuse. The same template solves right side view, zigzag order, level averages, and minimum depth with a one line change.', content = '## TL;DR

Use **BFS with an `ArrayDeque`**, and take a **snapshot of `queue.size()`** at the start of every outer round. That snapshot is the number of nodes on the current level. Poll exactly that many, collect their values, and enqueue their children. You get O(n) time and O(w) extra space, where w is the widest level. A **DFS that carries the depth** is an equally valid option, and it is worth mentioning. It trades O(width) queue memory for O(height) stack memory.

## Problem restatement

You get the root of a binary tree. Return a list of lists. The first inner list holds the root''s value. The second holds the values of the root''s children, from left to right. The third holds the grandchildren, and so on. An empty tree returns an empty list.

Example: the tree `3 → (9, 20)`, `20 → (15, 7)` gives `[[3], [9, 20], [15, 7]]`.

## Brute force to optimal

| Approach | Idea | Time | Extra space | Notes |
|---|---|---|---|---|
| Height + per-level DFS | Compute the height h, then for each depth d run a DFS that collects the nodes at depth d | O(n·h), O(n²) on a skewed tree | O(h) | Classic textbook version, wasteful |
| BFS with marker | Enqueue a sentinel after each level | O(n) | O(w) | Works, but handling the sentinel is fiddly |
| **BFS with size snapshot** | Read `queue.size()` before you process a level | O(n) | O(w) | Cleanest, and what interviewers expect |
| DFS with depth index | Preorder recursion, `result.get(depth).add(val)` | O(n) | O(h) stack | Good for wide trees, but can overflow the stack on very deep ones |

## Intuition

A FIFO queue handles nodes in the order you found them. Say you start with only the root. Then everything you enqueue while you process level d is on level d+1. And all of it lands behind the level-d nodes that are still waiting. So when you begin a level, the queue holds **exactly** that level and nothing else. If you read the size at that moment, you get a clean boundary. No sentinel needed.

```mermaid
flowchart TD
    A["Start: queue = [root]"] --> B{"queue empty?"}
    B -- yes --> Z["return result"]
    B -- no --> C["size = queue.size()"]
    C --> D["poll size nodes"]
    D --> E["add each value to level list"]
    E --> F["enqueue non-null left and right"]
    F --> G["result.add(level)"]
    G --> B
```

## Java solution (BFS)

```java
import java.util.*;

class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        List<List<Integer>> result = new ArrayList<>();
        if (root == null) return result;               // empty tree edge case

        Deque<TreeNode> queue = new ArrayDeque<>();    // circular array, no per-element node allocation
        queue.offer(root);

        while (!queue.isEmpty()) {
            int size = queue.size();                   // nodes on the current level
            List<Integer> level = new ArrayList<>(size);
            for (int i = 0; i < size; i++) {
                TreeNode node = queue.poll();
                level.add(node.val);
                if (node.left != null)  queue.offer(node.left);
                if (node.right != null) queue.offer(node.right);
            }
            result.add(level);
        }
        return result;
    }
}
```

Why `ArrayDeque` and not `LinkedList`? It is a circular array. So it does not allocate a node object per element, and it has better cache locality. It also rejects `null`, which is actually helpful here. We only enqueue non-null children, so a stray null would be a bug, and it should fail fast.

## Java solution (DFS with depth)

```java
class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        List<List<Integer>> result = new ArrayList<>();
        dfs(root, 0, result);
        return result;
    }

    private void dfs(TreeNode node, int depth, List<List<Integer>> result) {
        if (node == null) return;
        if (depth == result.size()) result.add(new ArrayList<>()); // first visit to this depth
        result.get(depth).add(node.val);
        dfs(node.left, depth + 1, result);   // left before right keeps left-to-right order
        dfs(node.right, depth + 1, result);
    }
}
```

Preorder visits the left subtree before the right one. So inside any depth, values are added left to right, even though the recursion jumps between levels.

## Dry run

Tree: `3 → (9, 20)`, `20 → (15, 7)`.

| Iteration | Queue at start | size | Polled | Enqueued | level | result |
|---|---|---|---|---|---|---|
| 1 | [3] | 1 | 3 | 9, 20 | [3] | [[3]] |
| 2 | [9, 20] | 2 | 9, 20 | 15, 7 (from 20) | [9, 20] | [[3], [9, 20]] |
| 3 | [15, 7] | 2 | 15, 7 | none | [15, 7] | [[3], [9, 20], [15, 7]] |
| 4 | [] | loop exits | | | | |

## Complexity

- **Time:** O(n). Each node is offered once and polled once. Each of those is O(1) amortized for `ArrayDeque`.
- **Space:** O(w) for the queue, where w is the maximum width. In a complete binary tree, the last level holds about n/2 nodes, so the worst case is O(n). In a skewed tree, w = 1. The output itself is O(n), but people usually do not count it as extra space.
- **DFS variant:** O(n) time and O(h) recursion stack. h is about log n for a balanced tree and n for a skewed one.

## Edge cases

- `root == null` returns `[]`, not `[[]]`.
- A single node returns `[[val]]`.
- A fully skewed tree (every node only has a right child): each level has one element. BFS is fine. But recursive DFS on around 10⁵ nodes can throw `StackOverflowError` with a default thread stack, so mention that.
- Negative or duplicate values do not matter. We never compare values.

## Variants and follow-ups

The size snapshot template solves a whole family of problems with small changes:

| Problem | Change to the template |
|---|---|
| 107 Level Order II (bottom-up) | Reverse the result at the end (avoid `add(0, …)` on `ArrayList`, which shifts everything each time) |
| 103 Zigzag | Flip a flag each level; use a `Deque` per level and `addFirst` on odd levels |
| 199 Right Side View | Record the value only when `i == size - 1` |
| 637 Average of Levels | Sum as a `long` to avoid overflow, then divide by `size` |
| 111 Minimum Depth | Return the depth at the first leaf you poll; BFS stops early, DFS cannot |
| 515 Largest per row | Track a max instead of a list |
| 116 Populating Next Pointers | Link `prev.next = node` inside the level |
| 429 N-ary tree | Loop over `node.children` instead of left/right |

## Common follow-ups

- **"Can you do it without the size variable?"** Yes. You can use two lists (current and next) and swap them each level. Or you can use a sentinel marker. Both are O(n). The snapshot is just the cleanest.
- **"BFS or DFS, which do you prefer?"** BFS maps directly to the definition, and it never overflows the stack. DFS uses less memory on wide, shallow trees. In Java production code on untrusted structures that may be deep, I prefer iterative BFS.
- **"What if the tree does not fit in memory?"** Then it is really a graph stored somewhere, like an org chart in a database. You run level-by-level queries. Fetch the children of all IDs on level d in one `WHERE parent_id = ANY(?)` batch. It is the same BFS, but with one round trip per level instead of one per node. PostgreSQL''s `WITH RECURSIVE` CTE does a similar breadth-first expansion on the server.
- **"Return levels lazily?"** Write an `Iterator<List<Integer>>` that keeps the queue as its state and produces one level per `next()` call.

## Production story

On an internal admin tool, we drew a company org chart from an `employees` table with a `manager_id` column. The first version loaded each manager''s reports with a separate query inside a recursive DFS. For large departments, that meant thousands of queries, and it was painfully slow. We rewrote it as a level-order BFS, which made it one query per level. You collect all IDs on the current level and run `SELECT ... WHERE manager_id = ANY(?)`. Those rows form the next level. An org of a few thousand people is only about eight to ten levels deep. So thousands of round trips became about ten. And the UI got natural "expand to level N" behavior for free. It is the same size-snapshot idea, with the queue replaced by a batch of IDs.

## How to talk through it in the interview

1. Restate it: values grouped by depth, left to right.
2. Say "level by level means BFS", and name the key trick (the size snapshot) before you code.
3. Code the BFS, and point out the null root check and `ArrayDeque`.
4. Dry run on the example tree, and show the queue contents for each level.
5. State the complexity. Be precise that space is O(width), not O(height).
6. Offer the DFS option and the variant table, to show you recognize the pattern.

## Pitfalls

- Using `queue.size()` directly in the `for` condition. The size changes as you enqueue children, so you mix levels. Take the snapshot first.
- Forgetting the null root check, and then returning `[[]]` or throwing an NPE.
- Enqueuing null children into a `LinkedList` (which allows nulls) and then dereferencing them.
- Using `result.add(0, level)` in a loop for the bottom-up variant. That quietly adds quadratic shifting.
- Claiming space is O(log n). That is the height, not the width. A complete tree''s last level has about n/2 nodes.
' WHERE slug = 'lc-binary-tree-level-order';
UPDATE interview_questions SET title = 'LeetCode 322 — Coin Change (dynamic programming)', spoken_answer = 'My first instinct might be greedy: always take the biggest coin. But that only works for canonical coin systems, like real currencies. Take coins one, three, and four, and an amount of six. Greedy picks four plus one plus one, which is three coins. But three plus three is only two. So I use dynamic programming. I define dp of a as the minimum number of coins needed to make amount a. The base case is dp of zero equals zero. For every amount from one up to the target, dp of a is one plus the minimum of dp of a minus c. I take that minimum over every coin c that is not larger than a. I fill the array with amount plus one as a safe infinity. No answer can need more than amount coins. It also avoids integer overflow from adding one to max value. At the end, if dp of amount is still above amount, it is unreachable, and I return minus one. Time is O of amount times the number of coins. Space is O of amount. In the interview, I would state the recurrence first. Maybe I would sketch the top down memoized version. Then I would show the bottom up table. I would also mention that you can see it as a shortest path, so BFS over amounts works too.', content = '## TL;DR

This is an **unbounded knapsack / shortest path** problem. Greedy fails for non-canonical coin sets. So define `dp[a]` as the fewest coins that sum to `a`. Set `dp[0] = 0` and `dp[a] = 1 + min(dp[a - c])` over coins `c ≤ a`. Fill it bottom-up, with `amount + 1` as infinity. It runs in O(amount × k) time and O(amount) space, where k is the number of coin types.

## Problem restatement

You get a list of coin values, with an unlimited supply of each, and a target amount. Return the smallest number of coins whose values add up exactly to the target. If no combination works, return -1. A target of 0 needs 0 coins.

Examples: coins `[1, 2, 5]` and amount `11` give `3` (5 + 5 + 1). Coins `[2]` and amount `3` give `-1`.

## Why greedy fails

| Coins | Amount | Greedy (largest first) | Optimal |
|---|---|---|---|
| 1, 5, 10, 25 | 30 | 25 + 5 = 2 coins | 2 coins (greedy happens to work) |
| 1, 3, 4 | 6 | 4 + 1 + 1 = 3 coins | 3 + 3 = 2 coins |
| 2, 5 | 6 | 5, then stuck at 1 → fails | 2 + 2 + 2 = 3 coins |

Greedy is only correct for **canonical** coin systems, and the problem gives you any coin set. The best way to justify DP to the interviewer is to show a counterexample quickly.

## Brute force to optimal

1. **Plain recursion:** `f(a) = 1 + min(f(a - c))`. It computes the same sub-amounts again and again. In the worst case it is exponential (roughly k^(amount / minCoin)).
2. **Top-down memoization:** cache `f(a)`. Each amount is solved once, and each solve tries k coins. That gives O(amount × k). But the recursion depth can reach `amount` (for example coin 1, amount 10⁴). That is a real stack overflow risk in Java.
3. **Bottom-up tabulation:** the same complexity, but iterative, with no stack risk. This is the version to code.
4. **BFS over amounts:** the nodes are the amounts 0..target. An edge `a → a + c` costs one coin. The fewest coins is the shortest path in an unweighted graph. So BFS finds it, and it can stop early when it hits the target.

## Intuition

Look at the **last coin** used in an optimal solution for amount `a`. Call it `c`. The other coins must form an optimal solution for `a - c`. If they did not, you could swap in a better one. So the answer for `a` is one coin plus the best of the sub-answers. All the sub-answers are for smaller amounts. That gives you a natural fill order, from left to right.

```mermaid
flowchart LR
    A["dp[11]"] --> B["dp[10] + 1 (coin 1)"]
    A --> C["dp[9] + 1 (coin 2)"]
    A --> D["dp[6] + 1 (coin 5)"]
    D --> E["dp[1] + 1 (coin 5)"]
    E --> F["dp[0] + 1 (coin 1)"]
    F --> G["dp[0] = 0"]
```

## Java solution (bottom-up)

```java
import java.util.Arrays;

class Solution {
    public int coinChange(int[] coins, int amount) {
        // dp[a] = fewest coins to make a; amount + 1 acts as infinity.
        // It is safe because the answer can never exceed amount (smallest coin is at least 1),
        // and unlike Integer.MAX_VALUE it does not overflow when we add 1.
        int[] dp = new int[amount + 1];
        Arrays.fill(dp, amount + 1);
        dp[0] = 0;

        for (int a = 1; a <= amount; a++) {
            for (int c : coins) {
                if (c <= a) {
                    dp[a] = Math.min(dp[a], dp[a - c] + 1);
                }
            }
        }
        return dp[amount] > amount ? -1 : dp[amount];
    }
}
```

You can swap the loops (coins outer, amounts inner) and get the same answer for the minimum-count problem. Why? The min does not care in which order you find the combinations. Coins-outer is a bit more cache friendly. It is also the order you need for the counting variant below.

## Java solution (top-down, for discussion)

```java
import java.util.Arrays;

class Solution {
    private int[] memo;

    public int coinChange(int[] coins, int amount) {
        memo = new int[amount + 1];
        Arrays.fill(memo, -2);            // -2 = not computed yet
        return solve(coins, amount);
    }

    private int solve(int[] coins, int a) {
        if (a == 0) return 0;
        if (a < 0) return -1;
        if (memo[a] != -2) return memo[a];
        int best = Integer.MAX_VALUE;
        for (int c : coins) {
            int sub = solve(coins, a - c);
            if (sub >= 0) best = Math.min(best, sub + 1);
        }
        return memo[a] = (best == Integer.MAX_VALUE) ? -1 : best;
    }
}
```

## Dry run

Coins `[1, 2, 5]`, amount `11`. INF = 12.

| a | candidates (c → dp[a-c]+1) | dp[a] |
|---|---|---|
| 0 | base | 0 |
| 1 | 1 → 1 | 1 |
| 2 | 1 → 2, 2 → 1 | 1 |
| 3 | 1 → 2, 2 → 2 | 2 |
| 4 | 1 → 3, 2 → 2 | 2 |
| 5 | 1 → 3, 2 → 3, 5 → 1 | 1 |
| 6 | 1 → 2, 2 → 3, 5 → 2 | 2 |
| 7 | 1 → 3, 2 → 2, 5 → 2 | 2 |
| 8 | 1 → 3, 2 → 3, 5 → 3 | 3 |
| 9 | 1 → 4, 2 → 3, 5 → 3 | 3 |
| 10 | 1 → 4, 2 → 4, 5 → 2 | 2 |
| 11 | 1 → 3, 2 → 4, 5 → 3 | **3** |

## Complexity

- **Time:** O(amount × k). With LeetCode limits (amount up to 10⁴, up to 12 coins), that is about 120,000 operations.
- **Space:** O(amount) for the table. You cannot cut it to O(1) like you can with Fibonacci. `dp[a]` depends on `dp[a - c]` for any `c`, not just the previous cell.
- This is **pseudo-polynomial**. It is polynomial in the numeric value of `amount`, but exponential in its bit length. Say this if the interviewer asks "what if amount is 10¹²?". The general problem is NP-hard.

## Edge cases

- `amount == 0` returns 0, even if `coins` is strange.
- No coin fits (`coins = [5]`, `amount = 3`): return -1.
- Coins larger than the amount are simply skipped by the `c <= a` check.
- If you use `Integer.MAX_VALUE` as infinity and then do `+ 1`, it overflows to a negative number and breaks the min. That is why we use `amount + 1`.
- Duplicate coins do no harm. Remove them if you want a tiny speedup.

## Variants and follow-ups

| Problem | Twist | Key change |
|---|---|---|
| 518 Coin Change II | Count the number of combinations | `dp[a] += dp[a - c]`, with the **coins as the outer loop**, so each combination is counted once, whatever the order |
| 377 Combination Sum IV | Count ordered sequences | Amounts as the outer loop, so permutations are counted separately |
| Bounded coins | Each coin can be used at most n times | 0/1 knapsack with the amount going downwards, or binary splitting of the counts |
| Reconstruct the coins | Return which coins you used | Keep `parent[a] = c` when `dp[a]` improves, then walk back from `amount` |
| 279 Perfect Squares | The coins are 1, 4, 9, ... | Same DP, or BFS |

## Common follow-ups

- **"Why is the loop order irrelevant here but important for 518?"** A minimum does not care about order. For counting, amount-outer counts `1+2` and `2+1` as different paths to 3. That is the permutation count. Coin-outer only allows coins in a fixed order, so it gives combinations.
- **"BFS vs DP?"** BFS explores amounts in order of the number of coins. So it can stop as soon as it reaches the target, which is faster when the answer is small. DP always fills the whole table, but its loops are simpler and cache friendly.
- **"How would you return the actual coins?"** Store the coin that produced each improved `dp[a]`, then backtrack.

## Production story

A payments team I worked with had to split a payout into the fewest transfers. They used a set of fixed-value prepaid voucher values that a partner supported. The first version was greedy. It worked for years, because the values were canonical (10, 20, 50, 100). Then the partner added a 30 unit voucher. Some amounts started to fail or to use more vouchers than needed. For example, 60 became 50 + 10 instead of 30 + 30. We replaced it with this exact DP, plus a parent array to rebuild the vouchers, capped by the maximum payout. We also added a property-based test that compares the DP against brute force for small amounts. The lesson I bring to interviews: whether greedy is correct depends on the input set, and inputs change.

## How to talk through it in the interview

1. Restate the problem, and right away offer the `[1, 3, 4]`, 6 counterexample to rule out greedy.
2. Define the state in words: "dp of a is the fewest coins for amount a."
3. Give the recurrence and the base case. Then say the fill order (small to large).
4. Code the bottom-up version, and explain the `amount + 1` infinity.
5. Dry run a few cells. State the complexity and the pseudo-polynomial detail.
6. Mention Coin Change II and the loop-order difference to show depth.

## Pitfalls

- Going with greedy by default.
- The `Integer.MAX_VALUE + 1` overflow.
- Returning `dp[amount]` without turning the sentinel into -1.
- Recursive memoization without thinking about stack depth for large amounts.
- Mixing up combinations and permutations when you move to the counting variant.
' WHERE slug = 'lc-coin-change';
UPDATE interview_questions SET title = 'LeetCode 207 — Course Schedule (cycle detection / topological sort)', spoken_answer = 'I model courses as nodes. Each prerequisite pair is a directed edge from the prerequisite to the course that needs it. You can finish all courses exactly when this graph has no cycle. A cycle means every course in it waits on another course in the same loop. I use Kahn''s algorithm. I build an adjacency list and an in-degree array. Then I put every course with in-degree zero into a queue, because those have no unmet prerequisites. Again and again, I poll a course and count it as taken. Then I lower the in-degree of each course that depends on it, and I add any course that drops to zero to the queue. When the queue is empty, I compare the number taken with the number of courses. If they match, the graph has no cycle and I return true. Anything left with a positive in-degree is on a cycle, or after one. It is O of V plus E for time and space. The other option is DFS with three colors. If you meet a gray node, that is a back edge, and so a cycle. But in Java it can run into stack depth problems. The same algorithm returns a valid order for Course Schedule Two. And it is the core of build tools like Gradle, workflow engines, database migration ordering, and detecting circular bean dependencies.', content = '## TL;DR

Courses are vertices. Prerequisites are directed edges `prereq → course`. You can finish everything **if and only if the graph is a DAG** (a directed graph with no cycles). Run **Kahn''s algorithm** (BFS on in-degrees): keep removing nodes with in-degree 0. If you remove all V nodes, there is no cycle. It takes O(V + E) time and space. The DFS three-color method is the standard alternative.

## Problem restatement

There are `n` courses, numbered `0` to `n - 1`. You get a list of pairs `[a, b]`. Each pair means you must finish course `b` before course `a`. Decide whether you can finish every course.

Examples: `n = 2`, `[[1, 0]]` is possible (take 0, then 1). `n = 2`, `[[1, 0], [0, 1]]` is impossible, because each one needs the other.

## Brute force to optimal

| Approach | Idea | Time | Notes |
|---|---|---|---|
| Brute force simulation | Scan all courses again and again, take any whose prerequisites are all taken, stop when nothing changes | O(V · (V + E)) | Correct but slow; it is really a naive Kahn |
| DFS from every node, no memo | From each node, run a DFS and see if you get back to it | O(V · (V + E)) | Does the same work many times |
| **Kahn''s algorithm** | Queue of in-degree 0 nodes | O(V + E) | Iterative, and gives you an order too |
| **DFS three colors** | White/gray/black, hitting gray = back edge | O(V + E) | Recursive and elegant, but watch the stack depth |

## Intuition

Every DAG has at least one node with no incoming edges. That is a course with no prerequisites. Take it, and delete its outgoing edges. What is left is a smaller DAG, which again has such a node. Repeat until it is empty. Now say at some point nodes remain, but none has in-degree 0. Then every remaining node has an incoming edge from another remaining node. If you follow those edges backwards, you must visit some node twice. That is a cycle.

```mermaid
flowchart LR
    C0["0 (in=0)"] --> C1["1 (in=1)"]
    C0 --> C2["2 (in=1)"]
    C1 --> C3["3 (in=2)"]
    C2 --> C3
    C4["4 (in=1)"] --> C5["5 (in=1)"]
    C5 --> C4
```

Here, 0, 1, 2, and 3 get processed in Kahn order. But 4 and 5 never reach in-degree 0, so the answer is false.

## Java solution (Kahn''s algorithm)

```java
import java.util.*;

class Solution {
    public boolean canFinish(int numCourses, int[][] prerequisites) {
        // Adjacency list: prereq -> courses that depend on it
        List<List<Integer>> graph = new ArrayList<>(numCourses);
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        int[] indegree = new int[numCourses];

        for (int[] p : prerequisites) {
            int course = p[0], prereq = p[1];
            graph.get(prereq).add(course);
            indegree[course]++;
        }

        Deque<Integer> queue = new ArrayDeque<>();
        for (int i = 0; i < numCourses; i++) {
            if (indegree[i] == 0) queue.offer(i);   // no unmet prerequisites
        }

        int taken = 0;
        while (!queue.isEmpty()) {
            int course = queue.poll();
            taken++;
            for (int next : graph.get(course)) {
                if (--indegree[next] == 0) queue.offer(next);
            }
        }
        return taken == numCourses;                 // leftovers are on or behind a cycle
    }
}
```

## Java solution (DFS, three colors)

```java
import java.util.*;

class Solution {
    private static final int WHITE = 0, GRAY = 1, BLACK = 2;

    public boolean canFinish(int numCourses, int[][] prerequisites) {
        List<List<Integer>> graph = new ArrayList<>(numCourses);
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        for (int[] p : prerequisites) graph.get(p[1]).add(p[0]);

        int[] color = new int[numCourses];
        for (int i = 0; i < numCourses; i++) {
            if (color[i] == WHITE && hasCycle(i, graph, color)) return false;
        }
        return true;
    }

    private boolean hasCycle(int u, List<List<Integer>> graph, int[] color) {
        color[u] = GRAY;                       // on the current DFS path
        for (int v : graph.get(u)) {
            if (color[v] == GRAY) return true; // back edge -> cycle
            if (color[v] == WHITE && hasCycle(v, graph, color)) return true;
        }
        color[u] = BLACK;                      // fully explored, known safe
        return false;
    }
}
```

The key detail is the difference between **gray** (on the current recursion path) and **black** (finished). A plain boolean `visited` cannot tell two cases apart. One is a back edge (a cycle). The other is a cross edge into a subtree that is already finished (no cycle). So it reports false cycles on diamond shapes like `0→1, 0→2, 1→3, 2→3`.

## Dry run (Kahn)

`n = 4`, prerequisites `[[1,0],[2,0],[3,1],[3,2]]`. Edges: 0→1, 0→2, 1→3, 2→3. In-degrees: `[0,1,1,2]`.

| Step | Polled | taken | In-degree updates | Queue after |
|---|---|---|---|---|
| init | | 0 | | [0] |
| 1 | 0 | 1 | 1: 1→0, 2: 1→0 | [1, 2] |
| 2 | 1 | 2 | 3: 2→1 | [2] |
| 3 | 2 | 3 | 3: 1→0 | [3] |
| 4 | 3 | 4 | none | [] |

`taken == 4`, so return true. The polling order `0, 1, 2, 3` is also a valid topological order.

## Complexity

- **Time:** O(V + E). Building the graph is O(E). The first scan is O(V). And each edge is relaxed exactly once.
- **Space:** O(V + E) for the adjacency list. Add O(V) for the in-degree array and the queue (or the color array and recursion stack for DFS).

## Edge cases

- No prerequisites: every in-degree is 0, so return true.
- Self loop `[a, a]`: in Kahn, the in-degree of a never reaches 0. In DFS, a is gray when you visit it again. Both correctly give false.
- Duplicate edges: Kahn still works. Each duplicate adds one to the in-degree and later takes one away.
- Disconnected components: both methods handle them. Kahn seeds all nodes with in-degree zero. DFS loops over all start nodes.
- Deep chains (`0→1→2→…→99999`): recursive DFS may overflow the Java stack. Kahn is iterative, so it is safe.

## Variants and follow-ups

| Problem | What changes |
|---|---|
| 210 Course Schedule II | Record polled nodes in an order array; return it if it is complete, else an empty array |
| 269 Alien Dictionary | Build edges from the first different chars of neighboring words, then topo sort |
| 1136 Parallel Courses | BFS level by level; the number of levels is the minimum number of semesters |
| 802 Find Eventual Safe States | Reverse the graph + Kahn, or DFS colors |
| Lexicographically smallest order | Replace the queue with a `PriorityQueue` (O(V log V + E)) |

## Common follow-ups

- **"Return the cycle itself."** Use DFS and keep a parent array. When you hit a gray node, walk the parents back from the current node to that gray node.
- **"Which courses can be taken in parallel?"** Run Kahn level by level (size snapshot). Each level is a semester. This is the critical path idea from project scheduling.
- **"What if the graph is huge and changes over time?"** There are incremental topological ordering algorithms. But in practice you usually re-run Kahn on each change, because O(V + E) is cheap until you reach millions of edges.

## Production story

We had a data platform where nightly jobs declared their upstream dependencies in YAML. The scheduler loaded them into an in-memory graph. One day, someone added a dependency that created a cycle through three jobs. The old scheduler used a naive recursive resolver. It recursed until a `StackOverflowError` took down the whole scheduler process at 2 a.m. The fix was to validate the graph at deploy time with Kahn''s algorithm. If `taken < jobCount`, the CI check failed and printed the jobs with remaining in-degree. Then it ran a DFS on just those nodes to print the exact cycle. Spring does a similar check at startup, when it reports a circular reference between beans with constructor injection. Gradle and Maven do it to order tasks and modules.

## How to talk through it in the interview

1. Translate it to graph terms: "this is cycle detection in a directed graph".
2. State the edge direction clearly (prereq to course). Getting it backwards is a common bug, even though either direction works for pure cycle detection.
3. Choose Kahn, and explain that it is iterative and gives you an order for free.
4. Code it. Dry run on a small DAG, then on a two-node cycle.
5. Mention the three-color DFS, and why a plain visited set is wrong.
6. Link it to real systems: build tools, migrations, job schedulers.

## Pitfalls

- Using a single visited boolean in DFS, and reporting cycles on diamond-shaped DAGs.
- Forgetting to seed the queue with **all** nodes with in-degree zero, so you miss disconnected parts.
- Building `List<Integer>[]` with raw generic arrays and fighting compiler warnings. `List<List<Integer>>` is cleaner.
- Recursion depth on long chains in Java.
- Mixing up `p[0]` and `p[1]` when you later need the real order (Course Schedule II).
' WHERE slug = 'lc-course-schedule';
UPDATE interview_questions SET title = 'LeetCode 215 — Kth Largest Element in an Array', spoken_answer = 'The simplest answer is to sort and take the element at index n minus k. That is O of n log n, and I would say it first as the baseline. I can do better in two ways. The first is a min heap capped at size k. I push every number. Whenever the heap grows past k, I pop the smallest. So the heap always holds the k largest values seen so far, and its top is the kth largest. That is O of n log k time and O of k space. It also works on a stream, where I cannot hold the whole array. The second is quickselect, which is quicksort that only recurses into one side. I partition around a random pivot. If the pivot lands at index n minus k, I am done. If not, I continue only on the side that contains that index. Average time is O of n, because the work shrinks geometrically. But the worst case is O of n squared. That is why I pick a random pivot. For arrays with many duplicates, I use a three way partition. I usually code the heap first, because it is short and hard to get wrong. Then I do quickselect if they push for linear time.', content = '## TL;DR

There are three answers. Present them in this order:

1. **Sort**, then return `nums[n - k]`. This is O(n log n), the baseline.
2. **Min-heap of size k**: O(n log k) time and O(k) space. It works on streams.
3. **Quickselect with a random pivot**: O(n) on average, O(n²) in the worst case, O(1) extra space. It changes the array.

The k-th largest is the element at index `n - k` in ascending sorted order, with duplicates counted.

## Problem restatement

You get an unsorted integer array and an integer k (1 ≤ k ≤ n). Return the value that would sit in position k if the array were sorted from largest to smallest. Duplicates count separately. For example, in `[3, 2, 3, 1, 2, 4, 5, 5, 6]` with k = 4, the answer is 4 (6, 5, 5, 4).

## Approaches compared

| Approach | Time | Extra space | Streaming? | Mutates input? | Notes |
|---|---|---|---|---|---|
| Full sort | O(n log n) | O(log n) for dual-pivot quicksort on `int[]` | No | Yes | Trivial, often good enough |
| Max-heap of all n, pop k times | O(n + k log n) | O(n) | No | No | Heapify is O(n) |
| **Min-heap of size k** | O(n log k) | O(k) | **Yes** | No | Best default |
| **Quickselect (random)** | O(n) avg, O(n²) worst | O(1) iterative | No | Yes | Fastest on average |
| Median of medians | O(n) worst | O(log n) | No | Yes | Theoretical, large constants |
| Counting sort | O(n + range) | O(range) | No | No | Only when values are bounded, e.g. -10⁴..10⁴ |

## Intuition

**Heap:** think of a min-heap of size k as a bouncer at the door of the "top k club". The smallest member sits at the top. A new number only gets in if it beats that smallest member. Then the smallest member gets kicked out. At the end, the weakest member of the club is exactly the k-th largest overall.

**Quickselect:** partitioning puts the pivot at its final sorted position p. Everything smaller goes to the left, and everything larger or equal goes to the right. If p is the target index, we are done. If not, the answer is surely on one side, so we throw the other side away. With a random pivot, each step drops a constant fraction on average. So the total work is roughly n + n/2 + n/4 + ... = 2n.

```mermaid
flowchart TD
    A["lo=0, hi=n-1, target=n-k"] --> B["pick random pivot, partition"]
    B --> C{"pivot index p vs target"}
    C -- "p == target" --> D["return nums[p]"]
    C -- "p < target" --> E["lo = p + 1"]
    C -- "p > target" --> F["hi = p - 1"]
    E --> B
    F --> B
```

## Java solution 1: min-heap of size k

```java
import java.util.PriorityQueue;

class Solution {
    public int findKthLargest(int[] nums, int k) {
        PriorityQueue<Integer> heap = new PriorityQueue<>(k + 1); // natural order = min-heap
        for (int x : nums) {
            if (heap.size() < k) {
                heap.offer(x);
            } else if (x > heap.peek()) {      // only pay log k when x actually enters the top k
                heap.poll();
                heap.offer(x);
            }
        }
        return heap.peek();
    }
}
```

The `x > heap.peek()` check is a small but real win over "offer, then poll if too big". On random input, most elements are rejected in O(1).

## Java solution 2: quickselect (iterative, random pivot)

```java
import java.util.concurrent.ThreadLocalRandom;

class Solution {
    public int findKthLargest(int[] nums, int k) {
        int target = nums.length - k;          // index in ascending order
        int lo = 0, hi = nums.length - 1;
        while (lo < hi) {
            int pivotIdx = ThreadLocalRandom.current().nextInt(lo, hi + 1);
            int p = partition(nums, lo, hi, pivotIdx);
            if (p == target) return nums[p];
            if (p < target) lo = p + 1; else hi = p - 1;
        }
        return nums[lo];
    }

    // Lomuto partition: returns the final index of the pivot.
    private int partition(int[] a, int lo, int hi, int pivotIdx) {
        int pivot = a[pivotIdx];
        swap(a, pivotIdx, hi);                 // park pivot at the end
        int store = lo;
        for (int i = lo; i < hi; i++) {
            if (a[i] < pivot) swap(a, i, store++);
        }
        swap(a, store, hi);                    // pivot to its final place
        return store;
    }

    private void swap(int[] a, int i, int j) { int t = a[i]; a[i] = a[j]; a[j] = t; }
}
```

**Duplicates matter.** With Lomuto, an array of 10⁵ identical values always puts the pivot at `lo`. That drops you to O(n²). LeetCode added test cases like this, and plain Lomuto quickselect can time out. The fix is a **three-way (Dutch national flag) partition**. It returns the range `[lt, gt]` of elements equal to the pivot. If the target falls inside that range, return right away.

```java
// Three-way partition variant of the loop body
int pivot = nums[ThreadLocalRandom.current().nextInt(lo, hi + 1)];
int lt = lo, i = lo, gt = hi;
while (i <= gt) {
    if (nums[i] < pivot) swap(nums, lt++, i++);
    else if (nums[i] > pivot) swap(nums, i, gt--);
    else i++;
}
// now [lo, lt) < pivot, [lt, gt] == pivot, (gt, hi] > pivot
if (target < lt) hi = lt - 1;
else if (target > gt) lo = gt + 1;
else return pivot;
```

## Dry run (heap)

`nums = [3, 2, 1, 5, 6, 4]`, k = 2.

| x | Action | Heap after |
|---|---|---|
| 3 | size < 2, offer | [3] |
| 2 | size < 2, offer | [2, 3] |
| 1 | 1 > 2? no, skip | [2, 3] |
| 5 | 5 > 2, poll 2, offer 5 | [3, 5] |
| 6 | 6 > 3, poll 3, offer 6 | [5, 6] |
| 4 | 4 > 5? no, skip | [5, 6] |

Answer: `peek()` = 5.

## Complexity

- **Heap:** O(n log k) time, O(k) space. When k is close to n, flip it. Use a max-heap of size n - k + 1, or just sort.
- **Quickselect:** expected O(n). The worst case is O(n²) with adversarial pivots, which is very unlikely with randomization. The iterative version uses O(1) extra space.
- **Sort:** `Arrays.sort(int[])` uses dual-pivot quicksort. It is O(n log n) and very fast in practice for n around 10⁵.

## Edge cases

- k = 1 is the max, and k = n is the min.
- All elements equal: the Lomuto trap described above.
- Negative numbers: no problem. But never use `a - b` comparators in Java for large ints, because they can overflow. Use `Integer.compare`.
- Input mutation: quickselect reorders the caller''s array. In production, copy it first or document it.

## Variants and follow-ups

| Problem | Approach |
|---|---|
| 703 Kth Largest in a Stream | Keep the size-k min-heap as class state |
| 347 Top K Frequent Elements | Count with a map, then a size-k heap on frequency, or bucket sort in O(n) |
| 973 K Closest Points | Size-k max-heap on distance, or quickselect |
| 295 Median from Data Stream | Two heaps |
| p99 latency in monitoring | Exact selection costs too much at scale; use HdrHistogram, t-digest, or Micrometer''s percentile histograms |

## Common follow-ups

- **"Why random pivot?"** A fixed first-element pivot hits O(n²) on sorted input, and sorted input is common in real data. With randomization, the expected time is O(n) whatever the input order.
- **"Can you guarantee O(n)?"** Median of medians gives a worst-case linear bound, but its constant factor is large. Introselect falls back to it only when quickselect behaves badly.
- **"Data is 1 TB on disk?"** If k is small, stream it through a size-k heap. If k is large, split it by value ranges into files. Count each bucket, then recurse into the bucket that holds the target rank.

## Production story

A reporting job I reviewed computed "top 100 merchants by volume". It loaded 30 million rows into a `List`, sorted them, and took the first 100. It ran fine until heap pressure caused long GC pauses on the batch node. We rewrote it to stream rows from a JDBC cursor into a `PriorityQueue` of size 100. (We set a fetch size, so the PostgreSQL driver really streams.) Memory went from gigabytes to almost nothing, and the job became I/O bound. Later we moved it fully into the database with `ORDER BY volume DESC LIMIT 100`. PostgreSQL runs that with a bounded top-N heapsort, which is the same idea.

## How to talk through it in the interview

1. Clarify: k-th largest with duplicates counted, 1-based k. Can I change the array?
2. Give sort as the baseline in one sentence.
3. Code the size-k min-heap, and explain the bouncer idea.
4. Offer quickselect for O(n) on average. Explain the random pivot and the duplicates trap.
5. Compare them by streaming support, mutation, and worst case.

## Pitfalls

- Using a max-heap of all n and popping k times, when a size-k min-heap was the point.
- Off-by-one on the target index. It is `n - k`, not `k` or `k - 1`.
- A fixed pivot that leads to O(n²) on sorted input.
- Lomuto partition on many duplicates.
- The comparator `(a, b) -> b - a` overflowing for extreme values.
' WHERE slug = 'lc-kth-largest';
UPDATE interview_questions SET title = 'LeetCode 128 — Longest Consecutive Sequence', spoken_answer = 'The obvious solution is to sort, then scan for runs while you skip duplicates. That is O of n log n. The problem asks for linear time, so I use a HashSet instead. I load every number into the set. Then I loop over the set. For each number, I first check whether number minus one is also there. If it is, this number sits in the middle of some run, so I skip it. If it is not, this number starts a run. Only then do I count upward, while number plus one, plus two, and so on are in the set. I track the best length. The start check is what makes it linear. The outer loop touches every number once. And each number is touched at most once more, as part of the single run that contains it. So the total is O of n expected time, with O of n space. Without that check, a long run gets counted again from every element, and it becomes quadratic. I loop over the set, not the original array, so duplicates are not processed again. I also mention that a HashSet of Integer boxes the values. So for very large inputs, sorting a primitive array can actually be faster in practice.', content = '## TL;DR

Put all values in a `HashSet`. Only start counting from numbers `x` where `x - 1` is **not** in the set. These are the starts of sequences. From each start, walk `x + 1, x + 2, ...` while they are present. Each value is visited O(1) times overall. So the algorithm is **O(n) expected time, O(n) space**. Sorting is the O(n log n) baseline. Union-find also works, but it is heavier.

## Problem restatement

You get an unsorted array of integers. It may have duplicates and negatives. Return the length of the longest set of values that form an unbroken run of consecutive integers. Their positions in the array do not matter. The goal is linear time.

Example: `[100, 4, 200, 1, 3, 2]` returns 4, from the values 1, 2, 3, 4. An empty array returns 0.

## Brute force to optimal

| Approach | Idea | Time | Space |
|---|---|---|---|
| Naive | For each x, check x+1, x+2 ... by scanning the array each time | O(n³) | O(1) |
| Naive + set | For each x, walk upward using the set | O(n²) worst case (a long run is counted again from every element) | O(n) |
| Sort + scan | Sort, then count runs, skipping equal neighbors | O(n log n) | O(1) to O(log n) |
| **Set + start check** | Only walk from the starts of sequences | **O(n)** expected | O(n) |
| Union-find | Union x with x±1 if present, track component sizes | ~O(n · α(n)) | O(n) |

## Intuition

Picture the values as dots on a number line. The consecutive runs are islands. Every island has exactly one leftmost dot: the one whose left neighbor is empty. If you only start walking from leftmost dots, you walk every island exactly once. So the total walking is bounded by the number of distinct values.

```mermaid
flowchart TD
    A["for x in set"] --> B{"set contains x - 1?"}
    B -- yes --> C["skip: x is inside a run"]
    B -- no --> D["x starts a run, len = 1"]
    D --> E{"set contains x + len?"}
    E -- yes --> F["len++"]
    F --> E
    E -- no --> G["best = max(best, len)"]
    C --> A
    G --> A
```

## Java solution (HashSet)

```java
import java.util.*;

class Solution {
    public int longestConsecutive(int[] nums) {
        // Pre-size to avoid rehashing: HashSet default load factor is 0.75
        Set<Integer> set = new HashSet<>((int) (nums.length / 0.75f) + 1);
        for (int x : nums) set.add(x);

        int best = 0;
        for (int x : set) {                    // iterate set, not array, to skip duplicates
            if (set.contains(x - 1)) continue; // not the start of a run
            int len = 1;
            while (set.contains(x + len)) len++;
            best = Math.max(best, len);
        }
        return best;
    }
}
```

On Java 19+, you can write `HashSet.newHashSet(nums.length)`. It computes the right capacity for you.

A note on integer overflow: with `x = Integer.MAX_VALUE`, `x + len` wraps around to `Integer.MIN_VALUE`. In theory, that could wrongly extend a run if `MIN_VALUE` is present. With LeetCode limits (values within ±10⁹), it cannot happen. But in production code, compute with `long` or stop at `MAX_VALUE`.

## Java solution (sort, the practical baseline)

```java
import java.util.Arrays;

class Solution {
    public int longestConsecutive(int[] nums) {
        if (nums.length == 0) return 0;
        int[] a = nums.clone();
        Arrays.sort(a);                        // primitive sort, no boxing
        int best = 1, cur = 1;
        for (int i = 1; i < a.length; i++) {
            if (a[i] == a[i - 1]) continue;    // duplicate, run unchanged
            if (a[i] == a[i - 1] + 1) cur++;
            else cur = 1;
            best = Math.max(best, cur);
        }
        return best;
    }
}
```

This is O(n log n) in theory. But in Java, it often beats the HashSet version on wall clock time. It does not allocate an `Integer` per element, and it avoids chasing pointers through hash buckets. If you say that out loud, you show that you understand constant factors, not just Big O.

## Java solution (union-find, for completeness)

```java
import java.util.*;

class Solution {
    public int longestConsecutive(int[] nums) {
        Map<Integer, Integer> parent = new HashMap<>(), size = new HashMap<>();
        for (int x : nums) { parent.putIfAbsent(x, x); size.putIfAbsent(x, 1); }
        int best = nums.length == 0 ? 0 : 1;
        for (int x : parent.keySet()) {
            if (parent.containsKey(x + 1)) best = Math.max(best, union(parent, size, x, x + 1));
        }
        return best;
    }

    private int find(Map<Integer, Integer> p, int x) {
        while (p.get(x) != x) { p.put(x, p.get(p.get(x))); x = p.get(x); } // path halving
        return x;
    }

    private int union(Map<Integer, Integer> p, Map<Integer, Integer> s, int a, int b) {
        int ra = find(p, a), rb = find(p, b);
        if (ra == rb) return s.get(ra);
        if (s.get(ra) < s.get(rb)) { int t = ra; ra = rb; rb = t; }      // union by size
        p.put(rb, ra);
        s.put(ra, s.get(ra) + s.get(rb));
        return s.get(ra);
    }
}
```

Union-find is at its best in the **online** version. There, numbers arrive one at a time, and you must report the current longest run after each insert.

## Dry run (HashSet)

Input `[100, 4, 200, 1, 3, 2]`, set = {100, 4, 200, 1, 3, 2}.

| x | x-1 in set? | Action | len | best |
|---|---|---|---|---|
| 100 | 99 no | walk: 101 no | 1 | 1 |
| 4 | 3 yes | skip | | 1 |
| 200 | 199 no | walk: 201 no | 1 | 1 |
| 1 | 0 no | walk: 2, 3, 4 yes, 5 no | 4 | 4 |
| 3 | 2 yes | skip | | 4 |
| 2 | 1 yes | skip | | 4 |

Total `contains` calls: about 2n. That is the amortized argument in concrete form.

## Complexity

- **Time:** O(n) expected. The outer loop does one `contains` per distinct value. The inner `while` only runs from starts, and all inner runs together cover each value once. Hash operations are O(1) expected. Since Java 8, a `HashMap` bucket with many collisions turns into a red-black tree. That limits the bad case to O(log n) per lookup.
- **Space:** O(n) for the set. Each boxed `Integer` plus its hash node costs tens of bytes. So 10⁵ elements take a few megabytes.

## Edge cases

- Empty array: return 0 (the set loop never runs, so `best` stays 0).
- All duplicates `[7, 7, 7]`: the answer is 1.
- Negatives and zero: `[-1, 0, 1]` gives 3. Nothing special here.
- Values near `Integer.MAX_VALUE`: see the overflow note above.

## Variants and follow-ups

- **Return the sequence itself:** remember the start of the best run. Then emit `start..start+best-1`.
- **Streaming inserts:** use union-find, or a `TreeMap` of intervals that merges neighbors on insert, as in LeetCode 352 (Data Stream as Disjoint Intervals).
- **Longest consecutive path in a binary tree (298):** the same idea of "extend if the value is parent plus one", done with DFS.
- **Distributed data:** sort-based approaches parallelize well (sort, then fix the runs that cross partition boundaries). Hash sets do not.

## Common follow-ups

- **"Why iterate over the set instead of the array?"** With heavy duplicates like `[1,1,1,...,2,3,...]`, looping over the array would check the same start many times. It is still bounded, but looping over the set is cleaner and avoids the extra work.
- **"Is HashSet really O(1)?"** It is expected O(1) with a decent hash. `Integer.hashCode` is the value itself, and `HashMap` spreads the high bits. So for integers it behaves well.
- **"When would you choose sorting in production?"** When the data is already sorted (for example from an index), when memory is tight, or when n is moderate and you care more about real latency than about asymptotics.

## Production story

We had a job that found gaps in event sequence numbers for each device. It decided whether a device needed to resync. The first version loaded sequence numbers into a `HashSet<Long>`. Then it did a "start of run" walk exactly like this to compute contiguous ranges. It worked, but with millions of rows it caused heavy allocation. The numbers came from PostgreSQL anyway, so we moved the logic into SQL with the classic gaps-and-islands trick. `seq - ROW_NUMBER() OVER (PARTITION BY device ORDER BY seq)` stays constant inside a consecutive run. So a `GROUP BY` on that expression gives you each island and its length. Same insight, one query, and the database used the existing index for ordering.

## How to talk through it in the interview

1. Clarify duplicates, negatives, and that the order in the array does not matter.
2. Give sort plus scan as the baseline.
3. Introduce the set and the "only start from run starts" rule. Then explain the amortized O(n).
4. Code it, dry run the example, and mention the boxing cost compared to sorting.
5. Mention union-find for the streaming follow-up.

## Pitfalls

- Missing the start check, and quietly writing an O(n²) solution.
- Not handling the empty input.
- Counting duplicates as part of the run in the sort-based version.
- Overflow with `x + 1` at `Integer.MAX_VALUE` in production code.
- Claiming worst-case O(n) for hashing. It is expected O(n).
' WHERE slug = 'lc-longest-consecutive-sequence';
UPDATE interview_questions SET title = 'LeetCode 3 — Longest Substring Without Repeating Characters', spoken_answer = 'This is a sliding window of variable size. I keep a window between a left pointer and a right pointer. The window never contains a repeated character. I move right across the string, one character at a time. For every character, I also keep the last index where I saw it. Say the character at right was last seen at an index inside the current window, which means greater than or equal to left. Then I jump left to one past that index. That drops the earlier copy and brings back the no repeat rule. The important detail is that left only ever moves forward. So an old last index from before the window must not pull it back. After that, I record the current index for the character. I update the best length as right minus left plus one. Each character is handled once, so it is O of n time. Space is bounded by the alphabet. For ASCII, I use an int array of 128 instead of a HashMap. It is faster and avoids boxing. A simpler version uses a set and shrinks left one step at a time. That is still O of n, because each pointer moves at most n times. I would mention it if the jump version feels risky to explain.', content = '## TL;DR

Use a **sliding window** `[left, right]` of variable size. Its rule (invariant) is "no repeated characters inside". Store the **last index** of every character. When you see a repeat inside the window, jump `left = last[c] + 1`. Never move `left` backwards. The answer is the max of `right - left + 1`. It runs in O(n) time and O(alphabet) space. For ASCII, an `int[128]` beats a `HashMap`.

## Problem restatement

You get a string. Find the length of the longest contiguous piece of it where every character appears at most once. Note that it is a **substring** (contiguous), not a subsequence.

Examples: `"abcabcbb"` → 3 (`"abc"`), `"bbbbb"` → 1, `"pwwkew"` → 3 (`"wke"`; `"pwke"` is a subsequence, not a substring), `""` → 0.

## Brute force to optimal

| Approach | Idea | Time | Space |
|---|---|---|---|
| All substrings + check | Generate O(n²) substrings, check each one for duplicates in O(n) | O(n³) | O(alphabet) |
| Extend from each start | For each i, extend j with a set until a repeat | O(n²) worst, O(n · alphabet) bounded | O(alphabet) |
| **Window with set, shrink step by step** | Move right; while there is a duplicate, remove `s[left++]` | O(2n) = O(n) | O(alphabet) |
| **Window with last index, jump** | Move right; `left = max(left, last[c] + 1)` | O(n), single pass | O(alphabet) |

## Intuition

Say `s[left..right-1]` has no repeats, and `s[right]` repeats something at index j inside the window. Then **any** window that contains both j and right is invalid. So there is no point in trying start positions `left..j`. The next valid start is `j + 1`. On the other hand, if the duplicate''s last index is **before** `left`, it is not in the window, and you can ignore it. That is the whole algorithm.

```mermaid
flowchart TD
    A["right = 0..n-1, c = s[right]"] --> B{"last[c] >= left?"}
    B -- "yes, repeat inside window" --> C["left = last[c] + 1"]
    B -- "no" --> D["window still valid"]
    C --> E["last[c] = right"]
    D --> E
    E --> F["best = max(best, right - left + 1)"]
    F --> A
```

## Java solution 1: last-index array (optimal)

```java
import java.util.Arrays;

class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] last = new int[128];             // ASCII; LeetCode input is letters, digits, symbols, spaces
        Arrays.fill(last, -1);                 // -1 = never seen
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            if (last[c] >= left) {             // previous copy is inside the window
                left = last[c] + 1;            // jump past it; only ever moves forward
            }
            last[c] = right;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

The `last[c] >= left` check does the same thing as the common `left = Math.max(left, last[c] + 1)`. Both protect you from the classic bug: moving `left` backwards because of an old index, as in `"abba"`.

## Java solution 2: set and shrink (easier to explain)

```java
import java.util.HashSet;
import java.util.Set;

class Solution {
    public int lengthOfLongestSubstring(String s) {
        Set<Character> window = new HashSet<>();
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            while (window.contains(c)) {       // shrink until c is no longer inside
                window.remove(s.charAt(left++));
            }
            window.add(c);
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

Each character is added once and removed at most once. So the total work is O(2n). In an interview, this is a great fallback if you want to be sure it is correct first.

## Java solution 3: full Unicode

`charAt` returns UTF-16 code units. So an emoji (a surrogate pair) counts as two "characters". If the interviewer cares, loop over code points and use a `HashMap<Integer, Integer>`:

```java
import java.util.HashMap;
import java.util.Map;

class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] cps = s.codePoints().toArray();
        Map<Integer, Integer> last = new HashMap<>();
        int best = 0, left = 0;
        for (int right = 0; right < cps.length; right++) {
            Integer prev = last.put(cps[right], right);   // put returns previous index
            if (prev != null && prev >= left) left = prev + 1;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

## Dry run

`s = "abba"`. This is the case that breaks naive code.

| right | c | last[c] before | left before | left after | window | best |
|---|---|---|---|---|---|---|
| 0 | a | -1 | 0 | 0 | "a" | 1 |
| 1 | b | -1 | 0 | 0 | "ab" | 2 |
| 2 | b | 1 | 0 | 2 | "b" | 2 |
| 3 | a | 0 | 2 | 2 (0 < 2, old index, ignored) | "ba" | 2 |

What if you always wrote `left = last[c] + 1`, with no check? Then step 3 would move `left` back to 1. The window would become `"bba"`, and you would wrongly report 3.

## Complexity

- **Time:** O(n). Version 1 is a strict single pass. Version 2 does at most 2n set operations.
- **Space:** O(min(n, m)), where m is the alphabet size. With `int[128]`, it is constant: 512 bytes.

## Edge cases

- Empty string → 0.
- All the same character → 1.
- All distinct → n.
- Spaces and punctuation are characters too (`" "` → 1).
- Non-ASCII input with the `int[128]` version throws `ArrayIndexOutOfBoundsException`. Use `int[256]` for Latin-1, or the map version.

## Variants and follow-ups

The same window template solves many problems: "expand right, shrink left while invalid, record the answer".

| Problem | Window invariant |
|---|---|
| 159 / 340 At most K distinct characters | Count map size ≤ k; shrink while it is above k |
| 424 Longest repeating character replacement | Window length minus max frequency ≤ k |
| 76 Minimum window substring | Window covers all required chars; record the answer while shrinking |
| 438 Find all anagrams | Fixed-size window with a frequency diff |
| 209 Minimum size subarray sum | Sum ≥ target; shrink while true (positive numbers only) |

## Common follow-ups

- **"Return the substring, not just the length."** Track `bestStart` whenever `best` improves. Then return `s.substring(bestStart, bestStart + best)`.
- **"Why is the shrink-loop version still linear?"** Because of amortization. `left` only increases, and it cannot go past n. So all inner loop iterations together are at most n.
- **"What changes for a stream of characters?"** The jump version only needs the last-index table and two integers, so it works on a stream. To return the actual substring, you would need to buffer the current window.

## Production story

A rate limiter I worked on had to detect bursts of unique request IDs in a sliding time window. The first version recomputed the window from scratch for every event. That is the O(n²) "extend from each start" approach in disguise. We rewrote it with a two-pointer window over a time-ordered deque, plus a map from ID to last timestamp. That made it O(1) amortized per event. The lesson carries over: whenever you recompute something for overlapping ranges, ask if a window can keep it up to date step by step.

## How to talk through it in the interview

1. Confirm substring versus subsequence, and the character set.
2. Mention brute force in one line. Then say "sliding window with a no-repeat invariant".
3. Code the set version or the jump version. Explain why `left` never moves backwards.
4. Dry run `"abba"` on purpose, since it proves you handled old indices.
5. State O(n) and the alphabet-bounded space. Then list related window problems.

## Pitfalls

- Moving `left` backwards because of an old last index (`"abba"`).
- Off-by-one: the window length is `right - left + 1`.
- Using `int[26]` when the input has digits, spaces, or symbols.
- Boxing overhead from `HashMap<Character, Integer>` when an array would do.
- Mixing up substring and subsequence, and answering 4 for `"pwwkew"`.
' WHERE slug = 'lc-longest-substring';
UPDATE interview_questions SET title = 'LeetCode 146 — LRU Cache', spoken_answer = 'I need both get and put in constant time, so I combine two structures. A HashMap from key to node gives me O of one lookup. A doubly linked list keeps the entries ordered by recency. The most recently used entry sits right after a head sentinel. The least recently used entry sits right before a tail sentinel. With the sentinels, I never have to check for null when I link or unlink. On get, if the key is missing, I return minus one. If not, I unlink the node, put it back at the front, and return its value. On put, if the key exists, I update the value and move it to the front. If not, I create a node and add it to the map and to the front of the list. If the size is now above capacity, I evict the node just before the tail and remove its key from the map. That is why each node stores its key. Every step is a pointer swap or a hash operation, so both calls are O of one. In real Java code, I would not write this by hand. LinkedHashMap with access order set to true, plus an overridden removeEldestEntry, is a ten line LRU. For anything concurrent, I would use Caffeine. It uses a W TinyLFU policy, which has a better hit rate than pure LRU.', content = '## TL;DR

Use a **HashMap + doubly linked list**, with head and tail **sentinels**. The map gives you O(1) key → node. The list gives you O(1) "move to front" and "evict from back". Each node stores its key, so eviction can remove it from the map. In production Java, use `LinkedHashMap(cap, 0.75f, true)` + `removeEldestEntry` for single-threaded code, and **Caffeine** for concurrent caches.

## Problem restatement

Build a cache object that you create with a positive capacity. `get(key)` returns the stored value, or -1 if it is missing. It counts as a use. `put(key, value)` inserts or updates, and it also counts as a use. When an insert would push the size above capacity, you throw away the least recently used entry first. Both operations must run in O(1) average time.

## Brute force to optimal

| Approach | get | put | Problem |
|---|---|---|---|
| HashMap + a timestamp per entry, scan for the min on evict | O(1) | O(n) | Eviction scans everything |
| HashMap + `ArrayList`/`ArrayDeque` of keys | O(n) (remove from the middle) | O(n) | Move-to-front is linear |
| HashMap + `TreeMap<timestamp, key>` | O(log n) | O(log n) | Correct, but not O(1) |
| **HashMap + doubly linked list** | **O(1)** | **O(1)** | The intended answer |

Here is the key insight. We only need three list operations: "remove this specific node", "insert at front", and "remove last". A doubly linked list does all three in O(1), **if you already hold a pointer to the node**. And the hash map gives you exactly that pointer.

## Structure

```mermaid
flowchart LR
    subgraph Map["HashMap key to node"]
        K1["key 3"]
        K2["key 1"]
        K3["key 2"]
    end
    H["HEAD sentinel"] <--> N3["3 (MRU)"] <--> N1["1"] <--> N2["2 (LRU)"] <--> T["TAIL sentinel"]
    K1 -.-> N3
    K2 -.-> N1
    K3 -.-> N2
```

## Java solution (hand-rolled, what the interviewer wants)

```java
import java.util.HashMap;
import java.util.Map;

class LRUCache {
    private static final class Node {
        final int key;             // needed to remove from map on eviction
        int value;
        Node prev, next;
        Node(int key, int value) { this.key = key; this.value = value; }
    }

    private final int capacity;
    private final Map<Integer, Node> map;
    private final Node head = new Node(0, 0);   // sentinel: head.next is MRU
    private final Node tail = new Node(0, 0);   // sentinel: tail.prev is LRU

    public LRUCache(int capacity) {
        this.capacity = capacity;
        this.map = new HashMap<>((int) (capacity / 0.75f) + 1); // avoid rehashing
        head.next = tail;
        tail.prev = head;
    }

    public int get(int key) {
        Node node = map.get(key);
        if (node == null) return -1;
        moveToFront(node);
        return node.value;
    }

    public void put(int key, int value) {
        Node node = map.get(key);
        if (node != null) {                    // update existing
            node.value = value;
            moveToFront(node);
            return;
        }
        node = new Node(key, value);
        map.put(key, node);
        addFirst(node);
        if (map.size() > capacity) {           // evict LRU
            Node lru = tail.prev;
            unlink(lru);
            map.remove(lru.key);
        }
    }

    private void moveToFront(Node node) { unlink(node); addFirst(node); }

    private void unlink(Node node) {
        node.prev.next = node.next;
        node.next.prev = node.prev;
    }

    private void addFirst(Node node) {
        node.prev = head;
        node.next = head.next;
        head.next.prev = node;
        head.next = node;
    }
}
```

## Java solution (idiomatic, what you write at work)

```java
import java.util.LinkedHashMap;
import java.util.Map;

final class LruCache<K, V> extends LinkedHashMap<K, V> {
    private final int capacity;

    LruCache(int capacity) {
        super(16, 0.75f, true);        // accessOrder = true: get() moves entry to the end
        this.capacity = capacity;
    }

    @Override
    protected boolean removeEldestEntry(Map.Entry<K, V> eldest) {
        return size() > capacity;      // called after every put/putAll
    }
}
```

`LinkedHashMap` is really a `HashMap` whose entries are also linked through a doubly linked list. With `accessOrder = true`, `get`, `put`, and `getOrDefault` move the entry to the tail. So the head is the eldest. That is the opposite direction from my hand-rolled version, but it does not matter.

## Dry run

Capacity 2.

| Op | Result | List (MRU → LRU) | Notes |
|---|---|---|---|
| put(1, 1) | | 1 | |
| put(2, 2) | | 2, 1 | |
| get(1) | 1 | 1, 2 | 1 moves to the front |
| put(3, 3) | | 3, 1 | size 3 > 2, evict tail.prev = 2 |
| get(2) | -1 | 3, 1 | evicted |
| put(4, 4) | | 4, 3 | evict 1 |
| get(1) | -1 | 4, 3 | |
| get(3) | 3 | 3, 4 | |
| get(4) | 4 | 4, 3 | |

## Complexity

- **Time:** O(1) average for both operations. The hash map is expected O(1), and the list operations are O(1).
- **Space:** O(capacity). Each entry costs a `Node` (object header plus two ints and two references, roughly 32 bytes with compressed oops). It also costs a boxed `Integer` key for most values, and a `HashMap` node. So in practice it is about 80 to 100 bytes per entry.

## Edge cases

- Updating an existing key must not trigger eviction, and it must refresh recency.
- Capacity 1: every new key evicts the previous one.
- `get` on a missing key must not change anything.
- If you forget to store the key in the node, eviction is impossible without a reverse lookup.

## Thread safety and production caches

The LeetCode version is **not thread-safe**. Even `get` changes the list. Here are the options, from simplest to best:

| Option | Behavior | Downside |
|---|---|---|
| `Collections.synchronizedMap(new LruCache<>(n))` | One lock around everything | Every read is a write under the lock, so contention scales badly |
| `ReentrantLock` around a hand-rolled cache | Same as above, but explicit | Same |
| Lock striping (N segments, each with its own LRU) | Less contention | LRU is only approximate, per segment |
| **Caffeine** | Lock-free reads, recency updates buffered and applied in batches, W-TinyLFU eviction | An extra dependency (worth it) |

Caffeine records accesses into ring buffers. It replays them later, asynchronously, under a lock, so reads do not fight each other. Its W-TinyLFU policy uses a small admission window plus a frequency sketch. Together they decide if a new entry is worth evicting an existing one. This protects you from scan pollution, where one large sequential read evicts your whole hot set. In Spring Boot 3, you get it with `spring-boot-starter-cache` plus the `caffeine` dependency and `spring.cache.caffeine.spec=maximumSize=10000,expireAfterWrite=10m`.

```java
Cache<String, Product> cache = Caffeine.newBuilder()
        .maximumSize(10_000)
        .expireAfterWrite(Duration.ofMinutes(10))
        .recordStats()                 // hit rate for Micrometer
        .build();

Product p = cache.get(sku, productRepository::load); // atomic compute-if-absent, no stampede per key
```

## Common follow-ups

- **"Add TTL."** Store an expiry timestamp in each node and check it on `get`. For proactive cleanup, use a timer wheel or a priority queue ordered by expiry. Caffeine uses a hierarchical timer wheel.
- **"LFU instead?"** That is LeetCode 460. Use a map key → node, plus a map frequency → doubly linked list, plus a `minFreq` pointer. All of it is O(1).
- **"Why not just LRU everywhere?"** LRU is weak against scans, and it ignores frequency. Databases use variants. PostgreSQL''s shared buffers use a clock-sweep with usage counts, which approximates LRU cheaply.
- **"Distributed?"** Redis supports `maxmemory-policy allkeys-lru` and `allkeys-lfu`. The LRU is approximated by sampling a handful of keys, and you can tune it with `maxmemory-samples`.

## Production story

A service I worked on had a hand-written `synchronized` LRU around `LinkedHashMap`, in front of a pricing lookup. Under load, profiling showed most request threads blocked on that monitor. Why? Every `get` reorders the list, so it needs the lock. Replacing it with Caffeine removed the contention. There was a bonus, too. A nightly batch scanned all products through the same cache. With W-TinyLFU, the scan no longer flushed the hot set, so the daytime hit rate went up noticeably. The interview lesson: implement the data structure to show you understand it. Then say clearly that you would use the library in production, and why.

## How to talk through it in the interview

1. Restate the O(1) requirement and say "this needs two structures".
2. Explain why you use a map plus a doubly linked list, and why the node stores the key.
3. Code it with sentinels and three small helpers. Keep `get` and `put` short.
4. Dry run the capacity 2 sequence.
5. Mention `LinkedHashMap` access order, then thread safety and Caffeine.

## Pitfalls

- A singly linked list: you cannot unlink a node in O(1) without its predecessor.
- Not refreshing recency on a `put` of an existing key.
- Evicting before inserting, and by accident evicting the key you are updating.
- Forgetting `accessOrder = true` in `LinkedHashMap`. That gives you FIFO, not LRU.
- Assuming `synchronized` on the outer methods is cheap under high read concurrency.
' WHERE slug = 'lc-lru-cache';
UPDATE interview_questions SET title = 'LeetCode 56 — Merge Intervals', spoken_answer = 'The key observation is simple. Once the intervals are sorted by start, any interval that overlaps the current merged block must come right after it. So I only ever compare with the last interval in my output. I sort by start using Integer compare, not a subtraction comparator, to avoid overflow. Then I walk through the intervals and keep a result list. If the result is empty, or the current interval starts strictly after the end of the last merged interval, there is a gap. So I add it as a new block. If not, they overlap, and I extend the last block''s end to the max of the two ends. The max matters, because one interval can sit fully inside the previous one, like one to ten and then two to three. I must not shrink the end. Do touching intervals, such as one to three and three to five, merge? That is a definition question. LeetCode treats them as overlapping, so I use less than or equal, and I would confirm it with the interviewer. Sorting dominates, so it is O of n log n time and O of n for the output. If the input is already sorted, for example from a database index, the merge itself is a single linear pass.', content = '## TL;DR

**Sort by start, then sweep once.** Keep the last merged interval. If the next one starts at or before its end, extend `end = max(end, next.end)`. If not, start a new block. That is O(n log n) for the sort, O(n) for the sweep, and O(n) for the output. Ask the interviewer if touching intervals (`[1,3]` and `[3,5]`) count as overlapping. LeetCode says yes.

## Problem restatement

You get a list of closed intervals, in no particular order. Each one is a pair `[start, end]` with `start ≤ end`. Combine every group of overlapping intervals into one interval that spans the group. Return the resulting non-overlapping intervals in any order (sorted output comes out naturally).

Example: `[[1,3],[2,6],[8,10],[15,18]]` → `[[1,6],[8,10],[15,18]]`. `[[1,4],[4,5]]` → `[[1,5]]`.

## Brute force to optimal

| Approach | Idea | Time | Space |
|---|---|---|---|
| Pairwise merge until stable | Scan all pairs again and again, merge any overlapping pair, restart | O(n³) worst | O(n) |
| Graph components | An edge between every overlapping pair, then connected components | O(n²) | O(n²) |
| **Sort + sweep** | Sort by start, compare with the last merged one | **O(n log n)** | O(n) |
| Counting / bitmap | When coordinates are small integers, mark a difference array | O(n + range) | O(range) |

## Intuition

After you sort by start, the intervals form a left-to-right sequence. Say the current merged block is `[s, e]`. The next interval `[a, b]` has `a ≥ s`. There are two cases. If `a ≤ e`, it touches the block, and the block grows to `max(e, b)`. If `a > e`, then **no later interval can touch the block either**. Every later start is ≥ a > e. So the block is final, and we can emit it. That is why one comparison with the last element is enough.

```mermaid
flowchart TD
    A["sort intervals by start"] --> B["for each interval cur"]
    B --> C{"out empty OR last.end < cur.start?"}
    C -- "yes, gap" --> D["append cur as a new block"]
    C -- "no, overlap" --> E["last.end = max(last.end, cur.end)"]
    D --> B
    E --> B
    B --> F["return out"]
```

## Java solution

```java
import java.util.*;

class Solution {
    public int[][] merge(int[][] intervals) {
        if (intervals.length <= 1) return intervals;

        // Integer.compare avoids the overflow bug of (a, b) -> a[0] - b[0]
        Arrays.sort(intervals, (a, b) -> Integer.compare(a[0], b[0]));

        List<int[]> out = new ArrayList<>();
        int[] last = intervals[0].clone();          // clone: do not mutate caller''s arrays
        out.add(last);

        for (int i = 1; i < intervals.length; i++) {
            int[] cur = intervals[i];
            if (cur[0] <= last[1]) {                // overlap or touch
                last[1] = Math.max(last[1], cur[1]);// max handles containment
            } else {                                // gap: start a new block
                last = cur.clone();
                out.add(last);
            }
        }
        return out.toArray(new int[0][]);
    }
}
```

## Modern Java version with records

In application code, I would not pass `int[]` around. A record makes the intent clear and the comparator safe:

```java
import java.util.*;

record Interval(long start, long end) {
    Interval {
        if (start > end) throw new IllegalArgumentException("start > end");
    }
    boolean overlaps(Interval o) { return o.start <= end; } // assumes sorted order
    Interval span(Interval o) { return new Interval(start, Math.max(end, o.end)); }
}

final class Intervals {
    static List<Interval> merge(Collection<Interval> input) {
        List<Interval> sorted = input.stream()
                .sorted(Comparator.comparingLong(Interval::start))
                .toList();
        Deque<Interval> out = new ArrayDeque<>();
        for (Interval cur : sorted) {
            if (!out.isEmpty() && out.peekLast().overlaps(cur)) {
                out.addLast(out.pollLast().span(cur));
            } else {
                out.addLast(cur);
            }
        }
        return List.copyOf(out);
    }
}
```

## Dry run

Input `[[8,10],[1,3],[15,18],[2,6]]`. After the sort: `[1,3],[2,6],[8,10],[15,18]`.

| cur | last before | Check | Action | out |
|---|---|---|---|---|
| [1,3] | | first | seed | [1,3] |
| [2,6] | [1,3] | 2 ≤ 3 overlap | end = max(3,6) = 6 | [1,6] |
| [8,10] | [1,6] | 8 > 6 gap | append | [1,6],[8,10] |
| [15,18] | [8,10] | 15 > 10 gap | append | [1,6],[8,10],[15,18] |

Containment check: for `[[1,10],[2,3]]`, at `[2,3]` we have 2 ≤ 10, so end = max(10, 3) = 10. Without `max`, you would shrink it to `[1,3]`.

## Complexity

- **Time:** O(n log n). `Arrays.sort` on an object array (`int[][]`) uses TimSort. TimSort is stable, and it runs in O(n) on input that is already sorted.
- **Space:** O(n) for the output, plus O(n) in the worst case for TimSort''s merge buffer. The sweep itself uses O(1) extra.

## Edge cases

- Empty input or a single interval: return it as is.
- Touching intervals: `<=` merges them. Use `<` if the domain is half-open `[start, end)` and touching blocks should stay separate. For time slots, half-open is usually the right model. A meeting from 10:00 to 11:00 and another from 11:00 to 12:00 do not conflict.
- Fully contained intervals: the `max` handles them.
- Identical intervals and negative coordinates: nothing special needed.
- Comparator overflow: `a[0] - b[0]` breaks with values near `Integer.MIN_VALUE`/`MAX_VALUE`.

## Variants and follow-ups

| Problem | Approach |
|---|---|
| 57 Insert Interval | The input is already sorted: copy the ones that end before the new one, merge overlaps, copy the rest. O(n), no sort |
| 252 Meeting Rooms | Sort by start, check for any `cur.start < prev.end` |
| 253 Meeting Rooms II | Min-heap of end times, or sweep over sorted starts and ends; the answer is the max that run at the same time |
| 435 Non-overlapping Intervals | Sort by **end**, greedily keep the one that finishes earliest |
| 986 Interval List Intersections | Two pointers over two sorted lists |
| 352 Data Stream as Disjoint Intervals | `TreeMap` keyed by start, merge with floor/ceiling on insert |

## Common follow-ups

- **"Intervals arrive as a stream and you must query the merged set?"** Use a `TreeMap<start, end>`. On insert, look at `floorEntry` and the following `ceilingEntry`s to absorb overlaps. Each insert is O(log n) amortized.
- **"Data is too big for memory?"** Do an external sort by start. Then the sweep is a single streaming pass, and it only needs the current block in memory.
- **"Can you do it in place?"** Yes. Overwrite `intervals[write]` with the merged block and return `Arrays.copyOf(intervals, write + 1)`.

## Production story

A scheduling service stored technician availability as many small slots. They came from different sources: shift plans, manual overrides, and holidays as negative slots. The availability endpoint loaded everything and merged the slots per technician in Java. It worked, but there was a hidden bug. The original comparator was `(a, b) -> (int) (a.start - b.start)` on epoch-millisecond longs. The cast silently overflowed for slots far apart in time. So the sort order was sometimes wrong, and overlapping slots were not merged. We made three changes. We switched to `Comparator.comparingLong`. We modeled slots as half-open `[start, end)` records, so 10:00 to 11:00 and 11:00 to 12:00 stayed bookable as separate slots when needed. And we moved the sort into the SQL `ORDER BY start_at`, so the Java side became a pure linear sweep. PostgreSQL also has native range types (`tstzrange`) with an overlap operator. Since version 14, it also has multiranges with `range_agg`, which do exactly this merge in the database.

## How to talk through it in the interview

1. Clarify closed versus half-open intervals, and whether touching ones merge.
2. Explain why sorting by start means one comparison with the last block is enough.
3. Code it with a safe comparator and the `max`.
4. Dry run it, including a contained interval.
5. Discuss complexity. Then cover the Insert Interval and Meeting Rooms II variants.

## Pitfalls

- Forgetting to sort, or sorting by end for this problem.
- Writing `last.end = cur.end` instead of using `max`. That breaks on containment.
- Subtraction comparators that overflow.
- Changing the caller''s arrays when they do not expect it.
- Ignoring closed versus half-open meaning. In booking systems, that is a real business bug.
' WHERE slug = 'lc-merge-intervals';
UPDATE interview_questions SET title = 'LeetCode 23 — Merge k Sorted Lists', spoken_answer = 'Let N be the total number of nodes across all k lists. There are two naive ideas. The first is to dump everything into an array and sort it. That is O of N log N, and it ignores that the lists are already sorted. The second is to merge the lists one by one into an accumulator. That is O of N times k, because early nodes get walked again on every merge. The best approach is a k-way merge with a min-heap. I push the head of every non-empty list into a priority queue ordered by value. Then I keep polling the smallest node. I append it to the result with a dummy head and a tail pointer. If that node has a next node, I push the next node. The heap never holds more than k nodes. So each of the N nodes costs one log k operation. That gives O of N log k time and O of k extra space. I also reuse the existing nodes instead of creating new ones. The other option is divide and conquer. I merge pairs of lists, like merge sort. It has the same O of N log k time and needs no heap at all. This pattern shows up all over backend systems. Think of external sorting, LSM tree compaction in Cassandra or RocksDB, and merging sorted pages from database shards in a scatter gather query.', content = '## TL;DR

Use a **min-heap of size at most k**. It holds the current head of each list. Poll the smallest node, append it, and push the node that comes after it. This gives **O(N log k) time and O(k) space**, where N is the total number of nodes. There is an equal alternative: **divide and conquer**, where you merge lists in pairs. It is also O(N log k), with O(log k) space if recursive or O(1) if iterative. This is the textbook **k-way merge**. It is the same algorithm used in external sort and LSM-tree compaction.

## Problem restatement

You get an array of k singly linked lists. Each list is sorted in non-decreasing order. You must build one sorted linked list that contains every node from all of them. Some lists may be empty. The array itself may also be empty.

Example: `[1→4→5, 1→3→4, 2→6]` → `1→1→2→3→4→4→5→6`.

## Brute force to optimal

| Approach | Idea | Time | Extra space |
|---|---|---|---|
| Collect + sort | Copy all values into an array, sort, rebuild | O(N log N) | O(N) |
| Scan k heads each step | Scan all heads for the min, k comparisons per output node | O(N · k) | O(1) |
| Sequential merge | `acc = merge(acc, list[i])` for i = 1..k-1 | O(N · k) | O(1) |
| **Min-heap k-way merge** | Heap of current heads | **O(N log k)** | O(k) |
| **Divide and conquer** | Merge pairs, so the number of lists halves each round | **O(N log k)** | O(1) iterative |

Why is sequential merging O(N · k)? Say each list has N/k nodes. The accumulator grows to N/k, then 2N/k, and so on up to N. Each merge walks the whole accumulator. So the total work is about (N/k)(1 + 2 + ... + k) ≈ N·k/2.

## Intuition

Each list is sorted. So at any moment, the next node in the global sorted order must be one of the k current heads. The problem becomes this: "find the minimum of k candidates again and again, where one candidate changes each step". A binary heap does exactly that, in O(log k) per change.

```mermaid
sequenceDiagram
    participant L as k input lists
    participant H as Min-heap of size at most k
    participant R as Result list
    L->>H: push head of each non-empty list
    loop until heap empty
        H->>R: poll smallest node, append to tail
        R->>L: node.next exists?
        L->>H: push node.next
    end
```

## Java solution 1: min-heap

```java
import java.util.Comparator;
import java.util.PriorityQueue;

class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        if (lists == null || lists.length == 0) return null;

        PriorityQueue<ListNode> heap = new PriorityQueue<>(
                lists.length,
                Comparator.comparingInt(n -> n.val)   // safe: no subtraction overflow
        );
        for (ListNode head : lists) {
            if (head != null) heap.offer(head);       // skip empty lists
        }

        ListNode dummy = new ListNode(0);             // avoids special-casing the first node
        ListNode tail = dummy;
        while (!heap.isEmpty()) {
            ListNode node = heap.poll();
            tail.next = node;                          // reuse node, no allocation
            tail = node;
            if (node.next != null) heap.offer(node.next);
        }
        tail.next = null;                              // defensive; last node already points to null
        return dummy.next;
    }
}
```

## Java solution 2: divide and conquer (iterative, no heap)

```java
class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        if (lists == null || lists.length == 0) return null;
        int k = lists.length;
        // Merge lists at distance `step`: (0,1),(2,3)..., then (0,2),(4,6)..., and so on.
        for (int step = 1; step < k; step *= 2) {
            for (int i = 0; i + step < k; i += 2 * step) {
                lists[i] = mergeTwo(lists[i], lists[i + step]);
            }
        }
        return lists[0];
    }

    private ListNode mergeTwo(ListNode a, ListNode b) {
        ListNode dummy = new ListNode(0), tail = dummy;
        while (a != null && b != null) {
            if (a.val <= b.val) { tail.next = a; a = a.next; }   // <= keeps it stable
            else                { tail.next = b; b = b.next; }
            tail = tail.next;
        }
        tail.next = (a != null) ? a : b;
        return dummy.next;
    }
}
```

There are about log₂ k rounds. Every round touches each of the N nodes once. So the total is O(N log k), with O(1) extra memory and no recursion. Note that it changes the input array. That is fine here, but say it out loud in the interview.

## Dry run (heap)

Lists: A = `1→4→5`, B = `1→3→4`, C = `2→6`.

| Step | Heap before poll (values) | Polled | Pushed | Result so far |
|---|---|---|---|---|
| init | A1, B1, C2 | | | |
| 1 | 1, 1, 2 | A1 | A4 | 1 |
| 2 | 1, 2, 4 | B1 | B3 | 1 1 |
| 3 | 2, 3, 4 | C2 | C6 | 1 1 2 |
| 4 | 3, 4, 6 | B3 | B4 | 1 1 2 3 |
| 5 | 4, 4, 6 | A4 (tie with B4) | A5 | 1 1 2 3 4 |
| 6 | 4, 5, 6 | B4 | none (B done) | 1 1 2 3 4 4 |
| 7 | 5, 6 | A5 | none (A done) | 1 1 2 3 4 4 5 |
| 8 | 6 | C6 | none | 1 1 2 3 4 4 5 6 |

The heap does not promise which of two equal values comes out first. So this merge is **not stable**. If you need stability, break ties by list index.

## Complexity

- **Heap:** each of the N nodes is offered once and polled once, at O(log k) each. That is O(N log k). The heap holds at most k references, so space is O(k).
- **Divide and conquer:** O(N log k) time. Extra space is O(1) when iterative, or O(log k) when written recursively.
- When k = 1, both drop down nicely to O(N). When k ≈ N (lists of length 1), it becomes O(N log N). That matches a normal sort, as it should.

## Edge cases

- `lists` is empty or holds only nulls: return null.
- Only one list: return it as it is.
- Lists of very different lengths: the heap handles this on its own. When the short lists run out, the heap just gets smaller.
- Duplicate values across lists: they are kept, and all copies show up.
- The comparator `(a, b) -> a.val - b.val` can overflow for extreme values. Use `Comparator.comparingInt` instead.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| 21 Merge Two Sorted Lists | The building block that divide and conquer uses |
| 378 Kth Smallest in a Sorted Matrix | Rows are k sorted lists; heap of (value, row, col), stop at the k-th poll |
| 373 Find K Pairs with Smallest Sums | A hidden k-way merge over sequences of pairs |
| 632 Smallest Range Covering K Lists | Heap of heads plus the current max; shrink the range as you poll |
| Merge k sorted arrays / iterators | Heap of `(value, sourceIndex, position)` records instead of nodes |

## Common follow-ups

- **"Heap or divide and conquer, which do you prefer?"** Both have the same Big O. The heap version works on **streams and iterators**, where you cannot see the whole list. That is why databases and Kafka-style log readers use it. Divide and conquer has better constants and needs no extra memory for in-memory linked lists.
- **"The lists are huge files on disk."** Then it is external merge sort. Open k buffered readers. Keep one record per reader in the heap. Write the output in order. The fan-in k is limited by memory for buffers and by file handles. So very large merges run in several passes.
- **"Results come from k database shards, each returning sorted pages?"** This is scatter-gather. Ask every shard for page 1, sorted. Merge with a heap. To return the global top M, you need up to M rows from **each** shard. That is why deep pagination on sharded stores like Elasticsearch gets expensive. It is also why people prefer search-after or keyset cursors over large offsets.

## Production story

We had an API that listed a customer''s transactions across several regional databases. The list was sorted by timestamp and had paging. The first version fetched a full page from each region, joined the results in Java, and called `sort`. That was fine with three regions, but it wasted work. Then we moved to a cursor-based design. Each region returned a sorted stream. The aggregator became a heap-based k-way merge over k JDBC result iterators. It stopped once the page was full. Then it encoded the last timestamp plus ID for each region as the next cursor. Memory use dropped to O(k) rows instead of k pages. Also, the slowest region no longer had to send a full page before we could start returning results. The same pattern sits under LSM-tree compaction in RocksDB and Cassandra, where many sorted SSTables are merged into one.

## How to talk through it in the interview

1. Define N and k first, because the complexity uses both.
2. Rule out collect-and-sort and sequential merging. Show with numbers why sequential is O(N·k).
3. Explain that "the next output is always one of the k heads". Then code the heap with a dummy node.
4. Dry run a few steps. State O(N log k) time and O(k) space.
5. Offer divide and conquer and compare the two. Then connect it to external sort, LSM compaction, and shard merging.

## Pitfalls

- Pushing null heads into the `PriorityQueue` (it throws `NullPointerException`).
- Comparator overflow when you use subtraction.
- Creating a new node for every value instead of relinking the existing ones (this doubles memory).
- Using sequential merging and calling it optimal.
- Forgetting that heap merges are not stable when equal keys must keep their source order.
' WHERE slug = 'lc-merge-k-sorted-lists';
UPDATE interview_questions SET title = 'LeetCode 200 — Number of Islands', spoken_answer = 'I''d model the grid as a hidden graph. Every land cell is a node. It has an edge to each land cell directly up, down, left or right. An island is then just a connected component. So the question becomes how many components there are. I scan the grid row by row. When I hit a land cell I have not visited, it must be the first cell of a new island. So I add one to the count. Then I flood fill the whole island and mark every reachable land cell as visited, so I never count it again. To mark a cell, I either flip it to water, if I may change the input, or I keep a boolean visited grid. Each cell goes into the queue at most once and checks four neighbors. So the time is O of rows times columns. In Java I prefer BFS with an ArrayDeque over recursive DFS. A 300 by 300 grid that is all land means a recursion depth of about ninety thousand, and that can blow the default thread stack. I also mark cells when I add them to the queue, not when I take them out. That stops the same cell from being added many times. If the follow up is land being added one cell at a time, I''d switch to Union Find with path compression and union by rank. Then each addition is nearly constant time instead of a full rescan.', content = '## TL;DR

An island is a **connected component** in a hidden grid graph, where each cell links to its 4 neighbors. Scan every cell. Each time you find unvisited land, count one island and **flood-fill** it (with BFS, DFS, or Union-Find). That way, none of its cells get counted again. Time is O(R·C). In Java, prefer iterative BFS, because recursive DFS can throw `StackOverflowError` on large all-land grids. For the online version, where cells turn into land over time, use Union-Find.

## Problem in my own words

You get a 2D grid of characters. `''1''` is land and `''0''` is water. Land cells that touch horizontally or vertically (not diagonally) belong to the same island. Water surrounds the grid. Return the number of islands. The grid can be up to about 300 × 300.

## Brute force → optimal

There is no real brute force here that is worth talking about. The naive idea is "for each land cell, check if it connects to an island you already counted". Done properly, that *is* graph traversal. So the real choice is which traversal to use:

| Approach | Time | Extra space | Mutates input? | Notes |
|---|---|---|---|---|
| Recursive DFS | O(R·C) | O(R·C) call stack worst case | Optional | Shortest code, risk of stack overflow |
| **Iterative BFS** | O(R·C) | O(min(R, C)) queue typically, O(R·C) bound | Optional | Safe default in Java |
| Iterative DFS (explicit stack) | O(R·C) | O(R·C) worst | Optional | Same safety as BFS |
| Union-Find | O(R·C · α(R·C)) | O(R·C) parent array | No | Best when cells are added over time |

## Intuition

Think of painting. You sweep the map left to right, top to bottom. The first time your brush touches unpainted land, you know it''s a new island. So you add one to the counter and paint *everything you can reach from there*. Later, the sweep reaches other cells of that same island. They are already painted, so you skip them. The number of times you started painting is the number of islands.

```mermaid
flowchart TD
    A["for each cell r, c"] --> B{"grid r c is land and unvisited ?"}
    B -- no --> A
    B -- yes --> C["count++"]
    C --> D["mark r c visited, enqueue"]
    D --> E{"queue empty ?"}
    E -- yes --> A
    E -- no --> F["poll cell"]
    F --> G["for each of 4 neighbours in bounds"]
    G --> H{"land and unvisited ?"}
    H -- yes --> I["mark visited, enqueue"]
    H -- no --> E
    I --> E
```

## Java solution: BFS, mark on enqueue

```java
import java.util.ArrayDeque;

class Solution {
    private static final int[] DR = {1, -1, 0, 0};
    private static final int[] DC = {0, 0, 1, -1};

    public int numIslands(char[][] grid) {
        if (grid == null || grid.length == 0) return 0;
        int rows = grid.length, cols = grid[0].length;
        int islands = 0;
        // Encode (r, c) as a single int r * cols + c to avoid allocating int[] per cell
        ArrayDeque<Integer> queue = new ArrayDeque<>();

        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] != ''1'') continue;
                islands++;
                grid[r][c] = ''0'';                    // mark when ENQUEUING
                queue.add(r * cols + c);
                while (!queue.isEmpty()) {
                    int cell = queue.poll();
                    int cr = cell / cols, cc = cell % cols;
                    for (int d = 0; d < 4; d++) {
                        int nr = cr + DR[d], nc = cc + DC[d];
                        if (nr >= 0 && nr < rows && nc >= 0 && nc < cols && grid[nr][nc] == ''1'') {
                            grid[nr][nc] = ''0'';
                            queue.add(nr * cols + nc);
                        }
                    }
                }
            }
        }
        return islands;
    }
}
```

**Why mark on enqueue?** Say you mark when you *dequeue* instead. Then a cell with two land neighbors already in the queue can be added twice. The answer is still correct. But the queue can grow a lot, and the run gets clearly slower.

**Mutation:** flipping `''1''` to `''0''` is fine on LeetCode. In production code, changing the caller''s array is a surprising side effect. Use a `boolean[][] visited` (or a `BitSet` of size R·C) instead.

### Recursive DFS (shorter, but know the risk)

```java
private void sink(char[][] g, int r, int c) {
    if (r < 0 || c < 0 || r >= g.length || c >= g[0].length || g[r][c] != ''1'') return;
    g[r][c] = ''0'';
    sink(g, r + 1, c); sink(g, r - 1, c); sink(g, r, c + 1); sink(g, r, c - 1);
}
```

Picture a snake-shaped island in a 300 × 300 grid. It can push the recursion depth toward 90,000 frames. The default thread stack on 64-bit HotSpot is about 1 MB (`-Xss`). That usually holds somewhere around 10,000 to 20,000 simple frames. So this can throw `StackOverflowError`. Mention it. It shows senior-level thinking.

### Union-Find

```java
class UnionFind {
    private final int[] parent, rank;
    private int components;

    UnionFind(int n) {
        parent = new int[n];
        rank = new int[n];
        for (int i = 0; i < n; i++) parent[i] = i;
    }
    void addComponent() { components++; }
    int find(int x) {
        while (parent[x] != x) {
            parent[x] = parent[parent[x]];   // path halving
            x = parent[x];
        }
        return x;
    }
    void union(int a, int b) {
        int ra = find(a), rb = find(b);
        if (ra == rb) return;
        if (rank[ra] < rank[rb]) { int t = ra; ra = rb; rb = t; }
        parent[rb] = ra;
        if (rank[ra] == rank[rb]) rank[ra]++;
        components--;                        // two islands merged into one
    }
    int count() { return components; }
}
```

For the static problem, create one component per land cell. Then union each land cell with its right and down land neighbors. That covers every edge once. The answer is `count()`.

## Dry run

```
1 1 0 0
1 0 0 1
0 0 1 1
```

| Scan hits | Action | Count | Cells sunk |
|---|---|---|---|
| (0,0) | new island, BFS reaches (0,1), (1,0) | 1 | 3 |
| (0,1), (1,0) | already water | 1 | |
| (1,3) | new island, BFS reaches (2,3), then (2,2) | 2 | 3 |
| rest | water | 2 | |

Answer: **2**.

## Complexity

- **Time:** O(R·C). The outer scan looks at each cell once. Each cell is enqueued at most once. Each dequeue checks 4 neighbors.
- **Space:** O(R·C) in the worst case, for the queue or the visited array. For BFS on a grid, the frontier is usually about as long as the diagonal. So in practice it is closer to O(min(R, C)) to O(R + C). Still, quote O(R·C) as the safe bound.

## Edge cases

- Empty grid or zero columns: return 0 (guard `grid[0].length`).
- All water: 0. All land: 1. All land is also the case that kills DFS with deep recursion.
- A single row or a single column.
- Cells that touch only diagonally are **separate** islands under 4-connectivity. Ask the interviewer if they meant 8-connectivity.
- Jagged arrays: LeetCode promises a rectangle, but production input may not.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| Max Area of Island (LC 695) | Return the BFS size of each component, track the max |
| Number of Islands II (LC 305) | Cells become land online: Union-Find, O(α) per addition |
| Number of Distinct Islands (LC 694) | Store a canonical shape signature (relative coordinates or path string) in a `HashSet` |
| Surrounded Regions (LC 130) | Flood-fill from the border first, then flip the rest |
| Rotting Oranges (LC 994) | Multi-source BFS, count the levels |
| Pacific Atlantic Water Flow (LC 417) | Reverse BFS from both oceans |
| Making a Large Island (LC 827) | Label components, then try flipping each water cell |

## Common follow-ups

- **"The grid is too big for memory?"** Process it in strips of rows. Union-Find over one strip plus a boundary row is enough. Keep component labels only for the last row. Merge with the next strip, and count the components that close off. This is the classic two-pass connected-component labeling from image processing.
- **"Can you parallelize?"** Split the grid into tiles. Label each tile on its own. Then union the labels across tile borders. Union-Find makes this merge step easy.
- **"BFS or DFS?"** Both have the same complexity. BFS is iterative by nature, so it is safe in Java. Pick DFS only with an explicit stack.

## How to talk through it in the interview

1. Ask about 4- vs 8-connectivity, and whether you may change the grid.
2. Say "this is counting connected components in a hidden graph".
3. Code BFS. Point out mark-on-enqueue and the order of the bounds checks.
4. Dry-run a small grid and state O(R·C).
5. Bring up the DFS stack risk on your own, plus Union-Find for the dynamic follow-up.

## Pitfalls

- Marking on dequeue, which causes duplicate enqueues.
- Doing bounds checks after the array access, which causes `ArrayIndexOutOfBoundsException`.
- Comparing with the integer `1` instead of the char `''1''`.
- Using recursive DFS on large grids in Java.
- In Union-Find, forgetting to decrement the component count only when two *different* roots merge.
' WHERE slug = 'lc-number-of-islands';
UPDATE interview_questions SET title = 'LeetCode 1115 — Print FooBar Alternately (concurrency)', spoken_answer = 'Two threads share one object. One loops n times and calls foo. The other loops n times and calls bar. The combined output must be foo bar foo bar, n pairs, no matter how the scheduler mixes them. So this is really a turn taking problem, like a baton passed back and forth. My go to solution is two semaphores. The foo semaphore starts with one permit. The bar semaphore starts with zero. The foo thread acquires foo, prints, then releases bar. The bar thread acquires bar, prints, then releases foo. Exactly one permit moves between them, so strict alternation is guaranteed. And neither thread burns CPU while it waits. Semaphore release and acquire also give me a happens before edge. So anything written before the release is visible after the acquire. If the interviewer wants a lock based version, I''d use synchronized with a boolean flag. I wait in a while loop because of spurious wakeups, and I call notify all. Or I use a ReentrantLock with two conditions, so I only wake the thread that can actually go next. I''d avoid spinning on a volatile flag. It works, but it wastes a core. I''d also avoid an if instead of a while around wait. That is a classic bug. The same skills apply in production when you order work between threads. But there I''d usually pick a higher level tool, like a queue or a CompletableFuture.', content = '## TL;DR

This is a **baton-passing** problem. Only one thread may print at a time, and the turns must alternate. Model the baton as a single permit shared by two `Semaphore`s (`foo` starts with 1, `bar` with 0). Each thread acquires its own semaphore, prints, and releases the other one. There are other options: `synchronized` + `wait/notifyAll` with a `while` loop, `ReentrantLock` + two `Condition`s, or (the worst) busy-spinning on a `volatile` flag. What the interviewer really tests is your grasp of happens-before, signaling, and spurious wakeups.

## Problem in my own words

You build a class `FooBar` with a count `n`. It has two methods: `foo(Runnable printFoo)` and `bar(Runnable printBar)`. Each one runs a loop of `n` iterations and calls its runnable. Thread A calls `foo` and thread B calls `bar`. They can start in any order. Add synchronization so the output is `"foobar"` repeated `n` times. You may not change the print calls themselves.

## Approaches compared

| Approach | Blocking? | Wakes only the right thread? | Complexity of code | Verdict |
|---|---|---|---|---|
| Busy-spin on `volatile boolean` | No, burns CPU | n/a | Tiny | Works but wasteful; OK only with `Thread.onSpinWait()` for very short waits |
| `synchronized` + `wait`/`notifyAll` | Yes | No (wakes all waiters) | Medium | Classic, must use `while` |
| `ReentrantLock` + 2 `Condition`s | Yes | Yes | Medium | Precise signaling |
| **Two `Semaphore`s** | Yes | Yes | Smallest | Cleanest answer |
| `SynchronousQueue` / `Exchanger` handoff | Yes | Yes | Medium | Elegant, less obvious |
| `CyclicBarrier` | Yes | Yes | Tricky | Overkill |

## Intuition

Picture a single token. Whoever holds it prints, then hands it to the other thread. Semaphores model this directly. A permit *is* the token. `acquire()` waits for it, and `release()` hands it over. Giving `foo` one permit at the start means "foo goes first".

```mermaid
sequenceDiagram
    participant A as Thread A (foo)
    participant SF as fooSem
    participant SB as barSem
    participant B as Thread B (bar)
    Note over SF: permits = 1
    Note over SB: permits = 0
    B->>SB: acquire() blocks
    A->>SF: acquire() ok
    A->>A: print foo
    A->>SB: release()
    SB-->>B: wakes, permit taken
    A->>SF: acquire() blocks
    B->>B: print bar
    B->>SF: release()
    SF-->>A: wakes, permit taken
    A->>A: print foo
```

## Java solution: two semaphores

```java
import java.util.concurrent.Semaphore;

class FooBar {
    private final int n;
    // The "baton": exactly one permit circulates between these two semaphores.
    private final Semaphore fooTurn = new Semaphore(1); // foo goes first
    private final Semaphore barTurn = new Semaphore(0);

    public FooBar(int n) { this.n = n; }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            fooTurn.acquire();     // wait for my turn
            printFoo.run();
            barTurn.release();     // hand the baton to bar
        }
    }

    public void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            barTurn.acquire();
            printBar.run();
            fooTurn.release();
        }
    }
}
```

**Memory visibility:** the `java.util.concurrent` docs make a promise here. Actions before `release()` happen-before actions after a successful `acquire()` in another thread. So if `printFoo` wrote to shared state, `bar` sees it. It is the same guarantee you get from a `volatile` write and read, or from a monitor exit and enter.

## Alternative: `synchronized` + `wait`/`notifyAll`

```java
class FooBarMonitor {
    private final int n;
    private boolean fooTurn = true;           // guarded by "this"

    FooBarMonitor(int n) { this.n = n; }

    public synchronized void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            while (!fooTurn) wait();          // WHILE: spurious wakeups + re-check after notify
            printFoo.run();
            fooTurn = false;
            notifyAll();                      // wake bar
        }
    }

    public synchronized void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            while (fooTurn) wait();
            printBar.run();
            fooTurn = true;
            notifyAll();
        }
    }
}
```

You hold the monitor across the whole loop, and that is fine, because `wait()` releases it. With only two threads, `notify()` would also work. But `notifyAll()` is the safe default. When more threads share the monitor, `notify()` can wake the wrong waiter. That gives you a lost wakeup.

## Alternative: `ReentrantLock` with two conditions

```java
import java.util.concurrent.locks.*;

class FooBarLock {
    private final int n;
    private final Lock lock = new ReentrantLock();
    private final Condition fooCanRun = lock.newCondition();
    private final Condition barCanRun = lock.newCondition();
    private boolean fooTurn = true;

    FooBarLock(int n) { this.n = n; }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            lock.lock();
            try {
                while (!fooTurn) fooCanRun.await();
                printFoo.run();
                fooTurn = false;
                barCanRun.signal();           // targeted wakeup
            } finally {
                lock.unlock();
            }
        }
    }

    public void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            lock.lock();
            try {
                while (fooTurn) barCanRun.await();
                printBar.run();
                fooTurn = true;
                fooCanRun.signal();
            } finally {
                lock.unlock();
            }
        }
    }
}
```

## Dry run (n = 2)

| Step | fooTurn permits | barTurn permits | Event | Output |
|---|---|---|---|---|
| 0 | 1 | 0 | B tries `barTurn.acquire()`, blocks | |
| 1 | 0 | 0 | A acquires fooTurn | |
| 2 | 0 | 1 | A prints, releases barTurn | foo |
| 3 | 0 | 0 | B acquires barTurn; A blocks on fooTurn | |
| 4 | 1 | 0 | B prints, releases fooTurn | foobar |
| 5 | 0 | 1 | A acquires, prints, releases barTurn | foobarfoo |
| 6 | 1 | 0 | B acquires, prints, releases fooTurn | foobarfoobar |

Both loops finish after 2 iterations. One permit is left on `fooTurn` at the end. That does no harm.

## Complexity

- **Time:** O(n) prints plus O(n) synchronization operations. Each handoff needs a context switch. That usually takes a few microseconds, which is more than the print itself.
- **Space:** O(1).

## Edge cases and correctness checks

- **Thread start order:** bar may start first. It just blocks. The starting permits decide who goes first, not the start order.
- **Interruption:** `acquire()` and `wait()` throw `InterruptedException`. The LeetCode signature passes it up. In real code, restore the interrupt flag or let it pass up. Never swallow it.
- **Spurious wakeups:** the JLS allows them for `wait()`, and the `Condition` contract allows them too. That is why we use `while` loops.
- **Exceptions inside the runnable:** with semaphores, if `printFoo` throws, the baton is never released. Then bar hangs forever. A `try/finally` around the release prevents that deadlock. The cost is that output may print out of order. Decide which failure you prefer.

## Variants and follow-ups

| Problem | Primitive that fits |
|---|---|
| Print in Order (LC 1114) | Two `CountDownLatch(1)` or semaphores |
| Print Zero Even Odd (LC 1116) | Three semaphores |
| Building H2O (LC 1117) | Semaphores plus a `CyclicBarrier(3)` |
| Fizz Buzz Multithreaded (LC 1195) | Lock + condition per role, or semaphores |
| The Dining Philosophers (LC 1226) | Lock ordering, or a semaphore that limits diners to 4 |

## Common follow-ups

- **"Why not just a volatile flag and a spin loop?"** It works, and the volatile gives you visibility. But each waiting thread burns a full core. With virtual threads (Java 21), spinning is even worse. A spinning virtual thread never gives up its carrier.
- **"Would virtual threads change your answer?"** Semaphores and `ReentrantLock` park virtual threads cleanly. `synchronized` pinned the carrier thread before JDK 24 (JEP 491 removed most pinning). So on Java 21, I would prefer the `j.u.c` versions.
- **"How would you extend this to k threads in round-robin?"** Use an array of k semaphores. Thread i acquires `sem[i]` and releases `sem[(i + 1) % k]`.
- **"What does happens-before mean here?"** It guarantees ordering and visibility. Writes before `release()` are visible after `acquire()`. So you need no extra `volatile` for state passed between turns.

## How to talk through it in the interview

1. Restate it as turn-taking and say "single baton".
2. Write the semaphore version first. It is about 10 lines.
3. Explain the starting permits and the happens-before guarantee.
4. Offer the monitor version, and stress `while` vs `if`.
5. Mention how you handle interruption, and what happens if the runnable throws.

## Pitfalls

- Writing `if (!fooTurn) wait();` instead of `while`. Spurious or stale wakeups break it.
- Calling `wait()`/`notify()` without holding the monitor. That throws `IllegalMonitorStateException`.
- Starting both semaphores at 1. Then two foos can print before a bar.
- Releasing in a `finally` without thinking about what an exception does to the order.
- Busy-waiting with `Thread.sleep()` polling. It is slow, and without proper visibility it is still racy.
' WHERE slug = 'lc-print-foobar-alternately';
UPDATE interview_questions SET title = 'LeetCode 238 — Product of Array Except Self', spoken_answer = 'For each position, I need the product of every other element. I must do it in linear time and without division. Division is banned. It is also fragile. A single zero makes total divided by nums of i blow up, and two zeros make everything zero. The key idea is that the product of everything except i splits cleanly into two parts. One part is the product of everything to the left of i. The other is the product of everything to the right. Both are prefix computations. A simple version builds a left array and a right array and multiplies them. That is O of n time and O of n extra space. To get constant extra space, I reuse the output array. In the first pass, left to right, I write the running left product into answer of i, starting from one. In the second pass, right to left, I keep the running right product in one variable. I multiply it into answer of i, then fold nums of i into it. Zeros take care of themselves, with no special cases. On LeetCode the products are guaranteed to fit in an int. But in a real system I''d point out overflow and use long or Math multiply exact. It is the same prefix and suffix pattern you see in trapping rain water and in range queries.', content = '## TL;DR

`answer[i] = (product of nums[0..i-1]) × (product of nums[i+1..n-1])`. First, compute the left products in a forward pass, written straight into the output array. Then sweep backward with a single running right product. This is O(n) time and O(1) extra space (the output array doesn''t count). There is no division, and zeros need no special handling.

## Problem in my own words

You get an integer array of length n (at least 2). Build a new array of the same length. Each slot holds the product of all the *other* elements. It must run in O(n), and you may not use division. The problem promises that every prefix and suffix product fits in a 32-bit int. Follow-up: can you do it with constant extra space, not counting the output?

## Brute force → optimal

| Approach | Time | Extra space | Problem |
|---|---|---|---|
| For each i, multiply all j != i | O(n²) | O(1) | Too slow for n = 10^5 |
| Total product, then divide | O(n) | O(1) | Not allowed; breaks on zeros |
| Left array × right array | O(n) | O(n) | Correct, but uses two extra arrays |
| **Output as left array + running suffix** | **O(n)** | **O(1)** | The expected answer |

### Why division is a trap even if allowed

- One zero at index z: the total is 0. So `total / nums[i]` gives 0 everywhere. But `answer[z]` should be the product of the rest. And dividing by `nums[z]` throws `ArithmeticException`.
- Two or more zeros: everything is 0. The division version gets this right only by luck.
- To handle it properly, you need a count of zeros plus a product of the non-zeros. You can do it, but it is more fiddly than prefix and suffix. Mention it, but don''t code it.

## Intuition

Lay out the array and draw a hole at i. Everything left of the hole is a prefix. Everything right of it is a suffix. Prefix products build on each other: `left[i] = left[i-1] * nums[i-1]`. Suffixes work the same way, going the other direction.

```mermaid
flowchart LR
    subgraph Pass1["pass 1, left to right"]
        L0["ans 0 = 1"] --> L1["ans 1 = n0"] --> L2["ans 2 = n0 n1"] --> L3["ans 3 = n0 n1 n2"]
    end
    subgraph Pass2["pass 2, right to left, suffix var"]
        R3["ans 3 times 1"] --> R2["ans 2 times n3"] --> R1["ans 1 times n3 n2"] --> R0["ans 0 times n3 n2 n1"]
    end
    Pass1 --> Pass2
```

## Java solution: O(1) extra space

```java
class Solution {
    public int[] productExceptSelf(int[] nums) {
        int n = nums.length;
        int[] ans = new int[n];

        // Pass 1: ans[i] = product of everything strictly LEFT of i
        ans[0] = 1;                                // empty product
        for (int i = 1; i < n; i++) {
            ans[i] = ans[i - 1] * nums[i - 1];
        }

        // Pass 2: multiply in the product of everything strictly RIGHT of i
        int suffix = 1;                            // empty product
        for (int i = n - 1; i >= 0; i--) {
            ans[i] *= suffix;                      // use suffix BEFORE including nums[i]
            suffix *= nums[i];
        }
        return ans;
    }
}
```

The order inside pass 2 is the whole trick. First, multiply `ans[i]` by the suffix that *excludes* i. Then extend the suffix with `nums[i]`, ready for the next index to the left.

### Readable O(n) space version (good first step on a whiteboard)

```java
int[] left = new int[n], right = new int[n], ans = new int[n];
left[0] = 1;
for (int i = 1; i < n; i++) left[i] = left[i - 1] * nums[i - 1];
right[n - 1] = 1;
for (int i = n - 2; i >= 0; i--) right[i] = right[i + 1] * nums[i + 1];
for (int i = 0; i < n; i++) ans[i] = left[i] * right[i];
```

If you feel nervous, write this one first. Then say, "I can fold `right` into a variable and `left` into `ans`".

### Production version with overflow detection

```java
static long[] productExceptSelfChecked(int[] nums) {
    int n = nums.length;
    long[] ans = new long[n];
    ans[0] = 1L;
    for (int i = 1; i < n; i++) ans[i] = Math.multiplyExact(ans[i - 1], (long) nums[i - 1]);
    long suffix = 1L;
    for (int i = n - 1; i >= 0; i--) {
        ans[i] = Math.multiplyExact(ans[i], suffix);   // throws ArithmeticException on overflow
        suffix = Math.multiplyExact(suffix, (long) nums[i]);
    }
    return ans;
}
```

Silent `int` overflow wraps around with no error. That is the worst kind of bug in financial or metrics code. If you truly need results with no limit, `BigInteger` works, but it costs a lot more per operation.

## Dry run

`nums = [2, 3, 0, 4]`

Pass 1 (prefix into `ans`):

| i | ans[i] | meaning |
|---|---|---|
| 0 | 1 | empty |
| 1 | 2 | 2 |
| 2 | 6 | 2·3 |
| 3 | 0 | 2·3·0 |

Pass 2 (suffix variable):

| i | suffix before | ans[i] after | suffix after |
|---|---|---|---|
| 3 | 1 | 0·1 = **0** | 4 |
| 2 | 4 | 6·4 = **24** | 0 |
| 1 | 0 | 2·0 = **0** | 0 |
| 0 | 0 | 1·0 = **0** | 0 |

The result is `[0, 0, 24, 0]`. Let''s check. Index 2 excludes the zero, so 2·3·4 = 24. Every other index includes the zero. We needed no special case for zeros.

## Complexity

- **Time:** O(n), two linear passes.
- **Space:** O(1) beyond the output array (one `int` variable). The O(n) version uses two helper arrays.

## Edge cases

- **n = 2:** `[a, b]` returns `[b, a]`. The general code handles it.
- **One zero:** only the zero''s slot is non-zero.
- **Two or more zeros:** all zeros.
- **Negative numbers:** multiplication handles the sign on its own.
- **Overflow:** LeetCode promises it won''t happen. In production, it is real.

## Variants and follow-ups

| Problem | Same idea |
|---|---|
| Trapping Rain Water (LC 42) | Prefix max and suffix max per index |
| Range Sum Query, immutable (LC 303) | Prefix sums, `sum(i, j) = P[j+1] - P[i]` |
| Subarray Sum Equals K (LC 560) | Prefix sums + hash map of counts |
| Maximum Product Subarray (LC 152) | Track running max and min, because negatives flip the sign |
| Candy (LC 135) | Left pass and right pass, take the max |
| Find Pivot Index (LC 724) | Prefix sum compared with total minus prefix |

## Common follow-ups

- **"Can you parallelize it?"** Yes. A prefix product is a *scan* over an associative operation. So `Arrays.parallelPrefix(arr, (a, b) -> a * b)` computes inclusive prefixes in parallel. Run it on a shifted copy for the left side and on a reversed copy for the right side. Then combine. This only pays off for very large arrays.
- **"What if the data is a stream, and you need the product of the last k elements except one?"** Prefix tricks need division to "remove" elements. Without division, use a two-stack queue that holds running aggregates, or a segment tree.
- **"Why doesn''t the output array count as extra space?"** It is a convention, because you must return it anyway. Say this out loud so the interviewer knows you know.

## How to talk through it in the interview

1. Restate the problem. Explain why division is banned, and why it is also fragile with zeros.
2. Sketch "left part times right part" with a hole in the array.
3. Code the two-array version, or go straight to the O(1) version. Narrate the "use suffix before you extend it" order.
4. Dry-run an array that has a zero.
5. State the complexity. Mention overflow and `Math.multiplyExact`.

## Pitfalls

- Starting the prefix from `nums[0]` instead of the empty product 1. That shifts everything by one.
- Updating `suffix` before multiplying it into `ans[i]`. Then `nums[i]` ends up in its own answer.
- Special-casing zeros with division logic and getting the one-zero case wrong.
- Ignoring silent integer overflow outside the LeetCode guarantee.
' WHERE slug = 'lc-product-except-self';
UPDATE interview_questions SET title = 'LeetCode 33 — Search in Rotated Sorted Array', spoken_answer = 'The array started out sorted ascending, with distinct values. Then it got rotated at some unknown point. So it looks like two sorted runs glued together, for example four five six seven zero one two. I need to find a target in O of log n. So it has to be binary search, and the question is which invariant still holds. Here is the key idea. Whenever I split the current range at mid, at least one of the two halves is fully sorted. That is because the rotation point can only be in one of them. I can tell which half by comparing nums of lo with nums of mid. If nums of lo is less than or equal to nums of mid, the left half is sorted. Then a simple range check tells me if the target is inside it. If it is, I go left. Otherwise I go right. If the left half is not sorted, the right half must be, and I do the mirror check. Each step halves the range. So it is O of log n time and constant space. I''m careful with a few details. I use less than or equal for the case where lo equals mid in a two element range. I compute mid as lo plus half the distance. And I keep the bounds inclusive everywhere. If duplicates were allowed, that is problem 81. Then the worst case drops to O of n, because nums of lo, mid and hi can all be equal, and I can''t tell which side is sorted.', content = '## TL;DR

A rotated sorted array is two ascending runs. Split any range at `mid`, and **at least one half is sorted**. Find out which with `nums[lo] <= nums[mid]`. Check if the target falls inside that sorted half''s value range. Then throw away the other half. This is O(log n) time and O(1) space. With duplicates (LC 81), the worst case becomes O(n).

## Problem in my own words

You have an array of *distinct* integers. It was sorted ascending and then rotated left by some unknown amount k (maybe 0). Given a target, return its index, or -1 if it is not there. It must run in O(log n).

Example: `[4, 5, 6, 7, 0, 1, 2]` with target `0` gives index 4. Target `3` gives -1.

## Brute force → optimal

| Approach | Time | Space | Comment |
|---|---|---|---|
| Linear scan | O(n) | O(1) | Ignores the structure |
| Find the pivot with binary search, then binary search the right run | O(log n) | O(1) | Two passes, very clear, easy to get right |
| **Single modified binary search** | **O(log n)** | **O(1)** | One pass, the expected answer |

The two-pass approach is a perfectly good interview answer. Mention it if the one-pass invariant is not clicking for you.

## Intuition

Plot the values. You get a rising line, then a cliff down, then another rising line. Every value in the second run is smaller than every value in the first. Any window `[lo, hi]` either contains the cliff or it doesn''t. If you cut it at `mid`, the cliff sits in at most one half. So the other half is a clean ascending segment. And in a clean ascending segment, "is the target here?" is just `nums[start] <= target < nums[end]`.

```mermaid
flowchart TD
    A["lo = 0, hi = n - 1"] --> B{"lo <= hi ?"}
    B -- no --> R["return -1"]
    B -- yes --> C["mid = lo + (hi - lo) / 2"]
    C --> D{"nums mid == target ?"}
    D -- yes --> F["return mid"]
    D -- no --> E{"nums lo <= nums mid ?"}
    E -- "yes, left sorted" --> G{"nums lo <= target < nums mid ?"}
    G -- yes --> H["hi = mid - 1"]
    G -- no --> I["lo = mid + 1"]
    E -- "no, right sorted" --> J{"nums mid < target <= nums hi ?"}
    J -- yes --> I
    J -- no --> H
    H --> B
    I --> B
```

## Java solution: one pass

```java
class Solution {
    public int search(int[] nums, int target) {
        int lo = 0, hi = nums.length - 1;              // inclusive bounds
        while (lo <= hi) {
            int mid = lo + (hi - lo) / 2;              // or (lo + hi) >>> 1
            if (nums[mid] == target) return mid;

            if (nums[lo] <= nums[mid]) {
                // Left half [lo..mid] is sorted (<= handles lo == mid)
                if (nums[lo] <= target && target < nums[mid]) {
                    hi = mid - 1;                      // target inside sorted left half
                } else {
                    lo = mid + 1;
                }
            } else {
                // Right half [mid..hi] is sorted
                if (nums[mid] < target && target <= nums[hi]) {
                    lo = mid + 1;                      // target inside sorted right half
                } else {
                    hi = mid - 1;
                }
            }
        }
        return -1;
    }
}
```

**Why `<=` in `nums[lo] <= nums[mid]`?** When the range has two elements, `mid == lo`. The "left half" is just the single element `nums[lo]`, which is sorted by definition. With a strict `<`, we would wrongly decide that the right half is sorted. Then we could throw away the target. Example: `[3, 1]`, target 1.

**Why `lo + (hi - lo) / 2`?** `(lo + hi) / 2` overflows when `lo + hi > Integer.MAX_VALUE`. This was a real bug in the JDK''s own `Arrays.binarySearch` until it was fixed around 2006. `(lo + hi) >>> 1` is the other safe way to write it.

## Alternative: find the pivot, then search

```java
class SolutionTwoPass {
    public int search(int[] nums, int target) {
        int n = nums.length;
        int pivot = minIndex(nums);                    // index of smallest element
        // Choose which sorted run can contain target
        if (target >= nums[pivot] && target <= nums[n - 1]) {
            return binarySearch(nums, pivot, n - 1, target);
        }
        return binarySearch(nums, 0, pivot - 1, target);
    }

    // LC 153: Find Minimum in Rotated Sorted Array
    private int minIndex(int[] a) {
        int lo = 0, hi = a.length - 1;
        while (lo < hi) {
            int mid = (lo + hi) >>> 1;
            if (a[mid] > a[hi]) lo = mid + 1;          // min is strictly right of mid
            else hi = mid;                             // min is at mid or left
        }
        return lo;
    }

    private int binarySearch(int[] a, int lo, int hi, int t) {
        while (lo <= hi) {
            int mid = (lo + hi) >>> 1;
            if (a[mid] == t) return mid;
            if (a[mid] < t) lo = mid + 1; else hi = mid - 1;
        }
        return -1;
    }
}
```

In `minIndex`, we compare with `a[hi]` (not `a[lo]`) on purpose. That way it works the same whether the array is rotated or not.

## Dry run

`nums = [4, 5, 6, 7, 0, 1, 2]`, target `0`

| lo | hi | mid | nums[mid] | sorted half | target in it? | move |
|---|---|---|---|---|---|---|
| 0 | 6 | 3 | 7 | left [4..7] | 4 <= 0? no | lo = 4 |
| 4 | 6 | 5 | 1 | left [0..1] (nums[4]=0 <= 1) | 0 <= 0 < 1 yes | hi = 4 |
| 4 | 4 | 4 | 0 | match | | return **4** |

Now target `3`. Step 1: (0,6), mid 3, left is sorted, 3 is not in [4,7), so lo=4. Step 2: (4,6), mid 5, left [0,1] is sorted, 3 is not in [0,1), so lo=6. Step 3: (6,6), mid 6, value 2, left is trivially sorted, 3 is not in [2,2), so lo=7. The loop ends and we return **-1**.

## Complexity

- **Time:** O(log n), because the range halves on every iteration.
- **Space:** O(1), since it is iterative.

## Edge cases

- A single element, whether it matches or not.
- No rotation (k = 0): the left half is always sorted, so it acts like plain binary search.
- Rotation by n - 1: `[2, 3, 4, 5, 1]`, where the cliff sits at the end.
- Two elements in both orders, such as `[3, 1]` and `[1, 3]`. These test the `<=`.
- A target smaller than all values, or larger than all: returns -1.
- Empty array: `hi = -1`, so the loop never runs and we return -1.

## Variants and follow-ups

| Problem | Change |
|---|---|
| LC 81, duplicates allowed | If `nums[lo] == nums[mid] == nums[hi]`, shrink with `lo++, hi--`; worst case O(n), e.g. `[1,1,1,1,0,1,1]` |
| LC 153, find minimum | Compare `mid` with `hi` |
| LC 154, minimum with duplicates | On equality, `hi--`; worst case O(n) |
| Find rotation count | Equals the index of the minimum |
| LC 162, find peak element | Binary search on the direction of the slope |
| LC 875, Koko eating bananas | Binary search on the *answer space* with a monotonic predicate |

## Common follow-ups

- **"Why can''t you handle duplicates in O(log n)?"** Look at `[1,1,1,1,1,0,1]` and `[1,0,1,1,1,1,1]`. In both, `nums[lo]`, `nums[mid]` and `nums[hi]` are the same. Yet the cliff is on different sides. No fixed number of probes can tell them apart. So an adversary can force linear work.
- **"How do you avoid off-by-one errors in binary search in general?"** Pick one convention and stick to it. Use inclusive `[lo, hi]` with `while (lo <= hi)`, or half-open `[lo, hi)` with `while (lo < hi)`. State the loop invariant out loud. Every update must make the range strictly smaller.
- **"Does Java have a library function for this?"** `Arrays.binarySearch` and `Collections.binarySearch` expect fully sorted input. On a rotated array, their result is undefined. You would find the pivot first and then search each run on its own.

## How to talk through it in the interview

1. Restate the problem. Confirm the values are distinct and that O(log n) is required.
2. Draw the two-runs picture. State the invariant: "one half is always sorted".
3. Code the one-pass version. Explain the `<=` and the overflow-safe mid.
4. Dry-run one hit and one miss.
5. Discuss duplicates (LC 81) and why the worst case becomes linear.

## Pitfalls

- Using a strict `<` to test if the left half is sorted. This fails on two-element ranges.
- Using inclusive bounds on both ends of the range check (`target <= nums[mid]`). It does no harm only because `mid` was already tested. But it shows unclear reasoning.
- Mixing inclusive and half-open conventions, which leads to infinite loops.
- `(lo + hi) / 2` overflow on huge arrays.
- Calling `Arrays.binarySearch` on the whole rotated array.
' WHERE slug = 'lc-search-rotated-sorted-array';
UPDATE interview_questions SET title = 'LeetCode 239 — Sliding Window Maximum', spoken_answer = 'I have an array and a window of size k that slides one step at a time. I need the maximum of every window. Brute force scans each window again, which is O of n times k. With n around a hundred thousand and a large k, that is too slow. A max heap of value and index pairs gets me to O of n log n. I just lazily throw away heap tops whose index has left the window. The best solution is a monotonic deque. It stores indices whose values strictly decrease from front to back. When a new element arrives, I pop from the back every index whose value is less than or equal to it. Those elements are older and not bigger, so they can never be a maximum again while the new one is around. Then I push the new index. I also pop from the front if that index has slid out of the window. After that, the front of the deque is always the maximum of the current window. Once I''ve seen k elements, I record it on every step. Each index enters and leaves the deque at most once. So the total work is O of n amortized, and the deque never holds more than k entries. In Java I use an int array as a buffer, or an ArrayDeque of Integer. The same monotonic idea powers sliding window rate statistics and stock span style problems.', content = '## TL;DR

Keep a **deque of indices whose values strictly decrease**. For each new element, do three things. Evict the front if it fell out of the window. Pop from the back every value `<=` the newcomer, because those can never be the max again. Push the newcomer. The front is now the current window''s maximum. Every index is pushed and popped at most once. That gives **O(n) amortized** time and O(k) space. A heap gives O(n log n), and it is a fine stepping stone.

## Problem in my own words

You get an integer array and a window length k (1 <= k <= n). Slide the window from the left edge to the right edge, one position at a time. At each position, report the largest value inside the window. There are n - k + 1 windows. n can be up to 10^5.

Example: `[1, 3, -1, -3, 5, 3, 6, 7]` with k = 3 gives `[3, 3, 5, 5, 6, 7]`.

## Brute force → optimal

| Approach | Time | Space | Notes |
|---|---|---|---|
| Rescan each window | O(n·k) | O(1) | 10^5 × 10^5 = 10^10, too slow |
| `TreeMap<value, count>` multiset | O(n log k) | O(k) | Supports remove-by-value cleanly |
| Max-heap with lazy deletion | O(n log n) | O(n) | Stale entries are removed only when they reach the top |
| Block decomposition (left/right max arrays) | O(n) | O(n) | Clever, no deque |
| **Monotonic deque** | **O(n)** | **O(k)** | The expected answer |

## Intuition

Imagine people joining a line in order of arrival. Each person has a height. You only care who is the tallest among the last k people. Now a tall person arrives. Everyone behind them in line who is shorter is *useless forever*. They are older, so they will leave the window sooner. And they are shorter, so they can never beat the newcomer. So drop them. What''s left is a line of decreasing heights, and the tallest is always at the front. The only other reason to remove someone is that they aged out of the window. That only ever happens at the front, because the front is the oldest.

```mermaid
flowchart TD
    A["read nums i"] --> B{"front index <= i - k ?"}
    B -- yes --> C["pollFirst, expired"]
    C --> D
    B -- no --> D{"back value <= nums i ?"}
    D -- yes --> E["pollLast, dominated"]
    E --> D
    D -- no --> F["offerLast i"]
    F --> G{"i >= k - 1 ?"}
    G -- yes --> H["record nums at front"]
    G -- no --> A
    H --> A
```

## Java solution: monotonic deque

```java
import java.util.ArrayDeque;
import java.util.Deque;

class Solution {
    public int[] maxSlidingWindow(int[] nums, int k) {
        int n = nums.length;
        int[] result = new int[n - k + 1];
        Deque<Integer> dq = new ArrayDeque<>(k + 1); // indices; values strictly decreasing

        for (int i = 0; i < n; i++) {
            // 1. Expire: front index is outside window [i - k + 1, i]
            if (!dq.isEmpty() && dq.peekFirst() <= i - k) {
                dq.pollFirst();                      // at most one expires per step
            }
            // 2. Dominate: smaller-or-equal elements behind us are useless
            while (!dq.isEmpty() && nums[dq.peekLast()] <= nums[i]) {
                dq.pollLast();
            }
            // 3. Push the newcomer
            dq.offerLast(i);
            // 4. Record once the first full window is formed
            if (i >= k - 1) {
                result[i - k + 1] = nums[dq.peekFirst()];
            }
        }
        return result;
    }
}
```

Store **indices**, not values. You need the index to know when an element expires. You can always read the value from `nums`. If you store only values, it breaks with duplicates.

### Primitive int buffer (no boxing)

```java
int[] dq = new int[n];          // simple array-backed deque; head/tail only move forward
int head = 0, tail = 0;         // elements live in dq[head..tail)
for (int i = 0; i < n; i++) {
    if (head < tail && dq[head] <= i - k) head++;
    while (head < tail && nums[dq[tail - 1]] <= nums[i]) tail--;
    dq[tail++] = i;
    if (i >= k - 1) result[i - k + 1] = nums[dq[head]];
}
```

`tail` is at most k ahead of `head`, and both stay within n. So an array of size n needs no wraparound. This also avoids allocating an `Integer` for indices above 127. In a tight loop, that matters.

### Heap alternative (what to code if you blank on the deque)

```java
PriorityQueue<int[]> pq = new PriorityQueue<>((a, b) -> Integer.compare(b[0], a[0])); // max by value
for (int i = 0; i < n; i++) {
    pq.offer(new int[]{nums[i], i});
    while (pq.peek()[1] <= i - k) pq.poll();        // lazy delete expired tops
    if (i >= k - 1) result[i - k + 1] = pq.peek()[0];
}
```

Use `Integer.compare`, not `b[0] - a[0]`. The subtraction overflows for values near the int limits.

## Dry run

`nums = [1, 3, -1, -3, 5, 3, 6, 7]`, k = 3. The deque is shown as `index(value)`, with the front on the left.

| i | nums[i] | expire? | pop back | deque after | output |
|---|---|---|---|---|---|
| 0 | 1 | | | 0(1) | |
| 1 | 3 | | 0(1) | 1(3) | |
| 2 | -1 | | | 1(3) 2(-1) | **3** |
| 3 | -3 | | | 1(3) 2(-1) 3(-3) | **3** |
| 4 | 5 | 1 expires | 3, 2 | 4(5) | **5** |
| 5 | 3 | | | 4(5) 5(3) | **5** |
| 6 | 6 | | 5, 4 | 6(6) | **6** |
| 7 | 7 | | 6 | 7(7) | **7** |

The output is `[3, 3, 5, 5, 6, 7]`.

## Complexity

- **Time:** O(n). The `while` loop looks nested. But over the whole run, each index is popped from the back at most once. So the total number of pops is at most n. This is amortized analysis: the total is linear, even if one single step pops many items.
- **Space:** O(k) for the deque, since it holds only in-window indices. Plus O(n - k + 1) for the output.

## Edge cases

- k = 1: the output equals the input.
- k = n: there is a single window, so the answer is the global max.
- Strictly increasing input: every push pops everything before it. The deque size stays at 1.
- Strictly decreasing input: nothing is popped from the back. The front expires on each step. The deque size stays at k.
- Duplicates: popping with `<=` keeps the newest copy, which lives the longest. Using `<` also works, but it keeps extra entries.
- Negative values: no special handling needed.

## Variants and follow-ups

| Problem | Twist |
|---|---|
| Sliding window minimum | Flip the comparison: increasing deque |
| Shortest Subarray with Sum at Least K (LC 862) | Monotonic deque over prefix sums |
| Longest subarray with max - min <= limit (LC 1438) | Two deques (max and min) with a variable window |
| Constrained Subsequence Sum (LC 1425) | DP with a sliding window max over dp values |
| Jump Game VI (LC 1696) | Same DP + deque pattern |
| Sliding Window Median (LC 480) | Two heaps or two `TreeMap`s, no monotonic trick |
| Daily Temperatures (LC 739), Next Greater Element | The monotonic **stack** cousin |

## Common follow-ups

- **"What if the data is a stream?"** The deque algorithm already works online. It only needs the next element, and it outputs one max per step. Memory stays at O(k).
- **"What about a time-based window, like max latency over the last 60 seconds?"** Store `(timestamp, value)` in the deque. Expire by timestamp instead of by index. That is how you build a rolling max for metrics without keeping every sample sorted.
- **"Can you support any range-max query?"** Use a sparse table (O(1) query, O(n log n) build, static data). Or use a segment tree (O(log n) query and update).
- **"Why not a TreeMap?"** It works in O(n log k) and handles deletions cleanly. But the constant factors are heavy (red-black tree nodes, boxing) compared with an int array.

## How to talk through it in the interview

1. Restate the problem with the example and the number of windows.
2. Give brute force at O(n·k), then the heap at O(n log n) with lazy deletion.
3. Introduce the idea that "dominated elements are useless". That leads you to the decreasing deque.
4. Code it in four steps: expire, dominate, push, record.
5. Dry-run the first five indices. Then explain the amortized O(n).

## Pitfalls

- Storing values instead of indices, so you can''t expire correctly.
- Recording output before the first full window (`i >= k - 1`).
- Using `b[0] - a[0]` comparators in the heap version.
- Expiring with `<` instead of `<=` in `dq.peekFirst() <= i - k`. That keeps one stale index.
- Claiming O(n·k) for the deque because of the nested `while`. Explain the amortized bound instead.
' WHERE slug = 'lc-sliding-window-maximum';
UPDATE interview_questions SET title = 'LeetCode 347 — Top K Frequent Elements', spoken_answer = 'I get an int array and a k. I return the k values that occur most often, in any order. The answer is guaranteed to be unique. Step one is always the same. I count frequencies with a HashMap, using merge with Integer sum. That is O of n. Then I need the k largest counts out of m distinct values, and I have three options. Sorting all entries by count is O of m log m, and it is simple. A better option is a min heap of size k, ordered by count. I offer each entry and poll whenever the size goes over k. So the smallest of the current top k gets evicted, and what remains is the answer. That is O of m log k time and O of k heap space. This is what I usually code, because it also works when the counts arrive as a stream. The best option in theory is bucket sort. No count can go above n. So I make an array of lists indexed by count, and I walk it from the top until I have k values. That is O of n. Quickselect is another option, O of n on average. Beyond the interview, top k over an endless stream, like trending hashtags, can''t keep exact counts for every key. So I''d mention Count Min Sketch plus a small heap, or the Space Saving algorithm. I''d compute it per time window in something like Kafka Streams or Flink.', content = '## TL;DR

1. Count with `HashMap<Integer, Integer>` (O(n)).
2. Pick the k largest counts:
   - **Min-heap of size k**: O(m log k). This is the default answer, and it works for streams.
   - **Bucket sort by count**: O(n), because counts can''t be more than n.
   - **Quickselect**: O(m) on average, O(m²) in the worst case.

At internet scale, exact counting gives way to **Count-Min Sketch + heap** or **Space-Saving**, computed per time window.

## Problem in my own words

You get an integer array and an integer k. Return the k distinct values that appear most often. The output order does not matter. The problem promises that the top k is clear, with no tie at the boundary. Follow-up: can you beat O(n log n)?

Example: `[1, 1, 1, 2, 2, 3]` with k = 2 returns `[1, 2]`.

## Brute force → optimal

Let n be the array length, and m the number of distinct values (m <= n).

| Approach | Time | Extra space | When to use |
|---|---|---|---|
| Count, then sort all entries by count | O(n + m log m) | O(m) | Small inputs, quickest to write |
| **Count + min-heap of size k** | **O(n + m log k)** | O(m + k) | Default; k much smaller than m; streaming |
| Count + max-heap of all, poll k | O(n + m + k log m) | O(m) | Heapify is O(m) if built in bulk |
| **Count + bucket sort** | **O(n)** | O(n) | Strict linear bound |
| Count + quickselect | O(n) average | O(m) | Linear on average, mostly in place, trickier |

## Intuition

You can''t skip counting. You can''t know frequencies without reading every element once. The interesting part is "top k out of m, without a full sort".

- **Heap:** keep a small "leaderboard" of size k, with the *weakest* member on top. A newcomer only gets in if it beats the weakest, who then gets kicked out. The surprising part is that you use a min-heap, not a max-heap.
- **Buckets:** counts are integers in [1, n]. You can sort integers in a bounded range in linear time, by using them directly as indexes.

```mermaid
flowchart LR
    A["nums"] --> B["HashMap value to count, O(n)"]
    B --> C{"pick selector"}
    C --> D["min-heap size k, O(m log k)"]
    C --> E["buckets indexed by count, O(n)"]
    C --> F["quickselect, O(m) avg"]
    D --> G["k values"]
    E --> G
    F --> G
```

## Java solution: min-heap of size k

```java
import java.util.*;

class Solution {
    public int[] topKFrequent(int[] nums, int k) {
        // 1. Frequency count
        Map<Integer, Integer> freq = new HashMap<>();
        for (int x : nums) freq.merge(x, 1, Integer::sum);

        // 2. Min-heap by count: the root is the weakest of the current top k
        PriorityQueue<Map.Entry<Integer, Integer>> heap =
                new PriorityQueue<>(k + 1, Map.Entry.comparingByValue());
        for (Map.Entry<Integer, Integer> e : freq.entrySet()) {
            heap.offer(e);
            if (heap.size() > k) heap.poll();      // evict the weakest
        }

        // 3. Drain (comes out least frequent first; fill from the back for descending order)
        int[] res = new int[k];
        for (int i = k - 1; i >= 0; i--) res[i] = heap.poll().getKey();
        return res;
    }
}
```

A small speed-up: only call `offer` when `heap.size() < k`, or when the entry''s count beats `heap.peek()`. That saves a push and a pop for every loser.

## Java solution: bucket sort, O(n)

```java
import java.util.*;

class SolutionBuckets {
    public int[] topKFrequent(int[] nums, int k) {
        Map<Integer, Integer> freq = new HashMap<>();
        for (int x : nums) freq.merge(x, 1, Integer::sum);

        // buckets[c] = values that occur exactly c times; c is in [1, n]
        @SuppressWarnings("unchecked")
        List<Integer>[] buckets = new List[nums.length + 1];
        freq.forEach((value, count) -> {
            if (buckets[count] == null) buckets[count] = new ArrayList<>();
            buckets[count].add(value);
        });

        int[] res = new int[k];
        int idx = 0;
        for (int c = buckets.length - 1; c > 0 && idx < k; c--) {
            if (buckets[c] == null) continue;
            for (int value : buckets[c]) {
                res[idx++] = value;
                if (idx == k) break;
            }
        }
        return res;
    }
}
```

### Streams one-liner (readable, O(m log m))

```java
return freq.entrySet().stream()
        .sorted(Map.Entry.<Integer, Integer>comparingByValue().reversed())
        .limit(k)
        .mapToInt(Map.Entry::getKey)
        .toArray();
```

This is good for production code when m is small and clarity matters most. Just be honest about its complexity.

## Dry run (heap)

`nums = [4, 4, 4, 6, 6, 7, 8, 8, 8, 8]`, k = 2. Counts: 4 to 3, 6 to 2, 7 to 1, 8 to 4.

| offer | heap (min on left) | size > k? | after poll |
|---|---|---|---|
| (4,3) | [(4,3)] | no | [(4,3)] |
| (6,2) | [(6,2), (4,3)] | no | same |
| (7,1) | [(7,1), (6,2), (4,3)] | yes | [(6,2), (4,3)] |
| (8,4) | [(6,2), (4,3), (8,4)] | yes | [(4,3), (8,4)] |

Drain into `res` from the back: `[8, 4]`. (HashMap iteration order may be different, but the final heap is the same.)

## Complexity

- **Counting:** O(n) expected time, O(m) space.
- **Heap:** O(m log k) time, O(k) heap space. When k = m, it turns into a full heap sort, O(m log m).
- **Buckets:** O(n + m) time, O(n) space for the bucket array.
- **Quickselect:** O(m) on average. O(m²) in the worst case without random pivots.

## Edge cases

- k equals the number of distinct values: return all of them.
- All elements are the same, and k = 1.
- Negative numbers: fine as map keys. Bucket sort indexes by *count*, not by value.
- Ties at the k-th position: LeetCode rules them out. In real life, you must define a tie-breaker (for example, lexicographic value, as in LC 692 Top K Frequent Words) and build it into the comparator.

## Variants and follow-ups

| Problem | Change |
|---|---|
| Top K Frequent Words (LC 692) | Tie-break by lexicographic order; comparator must reverse for the min-heap |
| Kth Largest Element (LC 215) | Same heap / quickselect on values |
| K Closest Points (LC 973) | Max-heap of size k by distance |
| Sort Characters by Frequency (LC 451) | Buckets over counts |
| Find K Pairs with Smallest Sums (LC 373) | Heap over a frontier |

## Common follow-ups

- **"The data is a stream of billions of events. Show the top 10 hashtags per minute."** Exact counts for every key don''t fit in memory. Use a **Count-Min Sketch** to estimate counts. It is a few rows of hashed counters. It can overestimate, but it never underestimates. Pair it with a min-heap of the current top k candidates. Or use **Space-Saving / Misra-Gries**. These keep only about k/ε counters and give a bounded error. Partition by key in Kafka. Aggregate per tumbling window in Kafka Streams or Flink. Then merge the partial top-k lists from each partition.
- **"Can you merge partial top-k results from shards?"** Only roughly. A value can be 11th on every shard and still be 1st globally. To fix this, have each shard send more than k candidates. Or, in a second round, ask for counts for a candidate set.
- **"Why a min-heap for the top-k largest?"** Because you need fast access to the element you would evict. That is the smallest among the leaders.
- **"How does Redis do it?"** A sorted set with `ZINCRBY` and `ZREVRANGE 0 k-1` gives an exact top-k when the number of keys is moderate. RedisBloom also ships a Count-Min Sketch and a TopK structure.

## How to talk through it in the interview

1. Ask about output order, ties, and how big k is compared with n.
2. Do the counting step. Then say, "now it''s a selection problem".
3. Explain the min-heap of size k, and code it.
4. Mention bucket sort as the O(n) answer to the follow-up. Code it if asked.
5. Close with the streaming and system design angle in two sentences.

## Pitfalls

- Using a max-heap with all m entries and calling it O(n log k).
- Writing the comparator as `a.getValue() - b.getValue()`. It is fine for counts, but it is a bad habit (it overflows for arbitrary ints).
- Sizing the bucket array `n` instead of `n + 1`. Then an element that appears n times goes past the end.
- Forgetting that `HashMap` iteration order is unspecified, when tests expect a specific output order.
' WHERE slug = 'lc-top-k-frequent';
UPDATE interview_questions SET title = 'LeetCode 1 — Two Sum', spoken_answer = 'Let me restate it first. I get an int array and a target. I return the indices of two different positions whose values add up to the target. I''m told exactly one answer exists. The brute force checks every pair. That is O of n squared. It is fine for a hundred elements, but not for a million. Here is the key idea. For each number x, I don''t need to search for anything. I know exactly which partner I need. It is target minus x. So I walk the array once. I keep a HashMap from value to index for everything I''ve already seen. For each element, I first look up its complement. If it is there, I return the stored index and the current one. Only after the lookup do I put the current value in. That order stops me from pairing an element with itself, for example target six with a single three. This is O of n time and O of n space. Duplicates are fine, because I check before I overwrite. If the input were already sorted, or if memory mattered more than the index positions, I''d switch to two pointers from both ends. That uses O of one extra space. I''d also mention that target minus x can overflow an int in theory. So in a production API I''d compute it as a long.', content = '## TL;DR

For every element `x`, the partner you need is fixed: `target - x`. So don''t *search* for it. Instead, **remember what you''ve already seen** in a `HashMap<value, index>` and do an O(1) lookup. One pass, check before insert, O(n) time and O(n) space. If the array is sorted (or you can sort it and lose the original indices), two pointers give you O(1) extra space.

## Problem in my own words

You get an integer array and a target integer. Find two *distinct positions* `i != j` whose values add up to the target. Return those two positions. The problem promises exactly one valid pair. The order of the returned indices does not matter. Inputs can have around 10^4 elements, with values up to about ±10^9. So a quadratic solution is borderline, and the interviewer is clearly asking for something better.

## Brute force → optimal

| Approach | Time | Extra space | Keeps original indices? | Notes |
|---|---|---|---|---|
| Check every pair | O(n²) | O(1) | Yes | Correct, simple, too slow at scale |
| Sort + two pointers | O(n log n) | O(n) to keep index pairs | Only if you sort `(value, index)` pairs | Great when input is already sorted |
| Sort + binary search per element | O(n log n) | O(n) | Same caveat | Always worse than two pointers |
| **One-pass hash map** | **O(n)** | **O(n)** | Yes | The expected answer |

Spend 10 seconds stating the brute force out loud. It shows you understand the problem. Then move on.

## Intuition

For each `i`, the brute force asks: "is there a `j` with `nums[j] == target - nums[i]`?" That inner question is a **membership test**. Hash tables make membership tests O(1) on average. So we trade memory for time. We keep a map of the values we''ve visited and their positions.

Why one pass instead of two? Say the pair is `(i, j)` with `i < j`. When the loop reaches `j`, `nums[i]` is already in the map. So we never need to fill the map in advance. And checking *before* we insert the current element makes sure `i != j`, for free.

```mermaid
flowchart TD
    A["i = 0"] --> B{"i < n ?"}
    B -- no --> Z["no pair found"]
    B -- yes --> C["need = target - nums[i]"]
    C --> D{"map contains need ?"}
    D -- yes --> E["return map.get(need), i"]
    D -- no --> F["map.put(nums[i], i)"]
    F --> G["i++"]
    G --> B
```

## Java solution (one pass)

```java
import java.util.HashMap;
import java.util.Map;

class Solution {
    public int[] twoSum(int[] nums, int target) {
        // Presize to avoid rehashing: capacity / 0.75 load factor
        Map<Integer, Integer> seen = new HashMap<>(nums.length * 4 / 3 + 1);
        for (int i = 0; i < nums.length; i++) {
            int need = target - nums[i];          // the exact partner we need
            Integer j = seen.get(need);           // null if not seen yet
            if (j != null) {
                return new int[]{j, i};           // j < i always
            }
            seen.put(nums[i], i);                 // insert AFTER the lookup
        }
        throw new IllegalArgumentException("no two elements sum to " + target);
    }
}
```

A few notes a senior candidate can mention in passing:

- `HashMap<Integer, Integer>` boxes every value. Integers in [-128, 127] come from the `Integer` cache. Everything else allocates. For a hot path over primitives, you would pick a primitive map (Eclipse Collections `IntIntHashMap`, fastutil `Int2IntOpenHashMap`). That avoids allocation and pointer chasing. In an interview, `HashMap` is the right call. Just show that you know the cost.
- Presizing skips the resize-and-rehash steps that happen when the map grows past `capacity * 0.75`.
- Since Java 8, a `HashMap` bucket turns into a red-black tree after 8 collisions (when the table has at least 64 buckets). So with hostile keys, the worst case is O(log n) per operation, not O(n).

## Alternative: two pointers on a sorted copy

```java
import java.util.Arrays;

class SolutionSorted {
    public int[] twoSum(int[] nums, int target) {
        int n = nums.length;
        // Sort indices by value so we can recover original positions
        Integer[] idx = new Integer[n];
        for (int i = 0; i < n; i++) idx[i] = i;
        Arrays.sort(idx, (a, b) -> Integer.compare(nums[a], nums[b]));

        int lo = 0, hi = n - 1;
        while (lo < hi) {
            long sum = (long) nums[idx[lo]] + nums[idx[hi]]; // long: avoid overflow
            if (sum == target) return new int[]{idx[lo], idx[hi]};
            if (sum < target) lo++;   // need a bigger sum: move left pointer right
            else hi--;                // need a smaller sum: move right pointer left
        }
        throw new IllegalArgumentException("no solution");
    }
}
```

Why are two pointers correct? If `nums[lo] + nums[hi] < target`, then `nums[lo]` paired with *anything* at or left of `hi` is also too small. So you can drop `lo` forever. The same logic works for `hi` in the other direction. Each step removes one candidate. So it is O(n) after the sort.

## Dry run

`nums = [3, 8, 11, 4, 5]`, `target = 9`

| i | nums[i] | need | map before | found? | map after |
|---|---|---|---|---|---|
| 0 | 3 | 6 | {} | no | {3:0} |
| 1 | 8 | 1 | {3:0} | no | {3:0, 8:1} |
| 2 | 11 | -2 | {3:0, 8:1} | no | {3:0, 8:1, 11:2} |
| 3 | 4 | 5 | {...} | no | {..., 4:3} |
| 4 | 5 | 4 | {..., 4:3} | **yes, j = 3** | return `[3, 4]` |

Self-pair check: `nums = [3, 2, 4]`, `target = 6`. At `i = 0`, need is 3 and the map is empty. So we do **not** return `[0, 0]`. Then 3 goes into the map. Later, `2 + 4` is found at `i = 2`. Correct.

Duplicate check: `nums = [3, 3]`, `target = 6`. At `i = 1`, need 3 is in the map at index 0. We return `[0, 1]`.

## Complexity

- **Time:** O(n) expected. Each element does one `get` and at most one `put`.
- **Space:** O(n) for the map in the worst case (when the pair is found at the very end).
- Two-pointer version: O(n log n) time for the sort. It needs O(1) extra space if the input is already sorted and you only need values (LeetCode 167).

## Edge cases

- **Same element twice:** handled by doing the lookup before the insert.
- **Duplicates in the array:** `put` overwrites the older index. That is still fine, because any valid answer is accepted and the check came first.
- **Negative numbers and zero:** nothing special. The complement math works.
- **Overflow:** with values near `Integer.MAX_VALUE`, `target - nums[i]` can overflow. LeetCode''s limits keep it safe. In production code, compute in `long` or use `Math.subtractExact`.
- **No solution:** the problem promises one. But silently returning `null` is a code smell. Throw, or return `Optional` or an empty array, based on your API contract.

## Variants and follow-ups

| Variant | Approach |
|---|---|
| Input sorted, 1-indexed (LC 167) | Two pointers, O(1) space |
| Return all unique value pairs | Sort + two pointers, skip duplicates |
| 3Sum (LC 15) | Sort, fix one element, two pointers on the rest: O(n²) |
| 4Sum / kSum | Reduce recursively to 2Sum, O(n^(k-1)) |
| Two Sum on a BST (LC 653) | In-order iterator from both ends, or a hash set |
| Data structure with `add` and `find` (LC 170) | Count map; choose which operation is O(1) |
| Count pairs with sum = target | Map of value to count, add up as you go |
| Pairs whose difference is k | Same idea, look up `x - k` and `x + k` |

## Common follow-ups

- **"What if the array doesn''t fit in memory?"** Partition values and complements by hash into buckets on disk. That way `x` and `target - x` land in matching partitions. Or sort externally and run two pointers over the sorted runs. In a data system, this is literally a hash join.
- **"What if numbers arrive as a stream?"** Keep the map as long-lived state. To limit memory, add a time window and evict old entries.
- **"Why not sort first?"** Sorting loses the original indices unless you sort index pairs. It also costs O(n log n). It only wins when memory is tight or the data is already sorted.
- **"Is HashMap lookup really O(1)?"** It is expected O(1) when the hash spreads keys well. Java''s treeified bins cap the worst case at O(log n) per bucket.

## How to talk through it in the interview

1. Restate the problem and confirm: exactly one answer, you can''t reuse an element, and you return indices.
2. State the O(n²) brute force in one sentence.
3. Name the key idea: "the partner is fixed, so this is a lookup problem."
4. Code the one-pass map. Explain the check-before-insert order as you go.
5. Dry-run a tiny example, including the `[3, 2, 4], 6` self-pair trap.
6. Give the complexity. Then offer the sorted two-pointer option and the overflow note.

## Pitfalls

- Inserting before looking up. Then `target = 2 * x` matches an element with itself.
- Filling the map in a first pass, then forgetting to check `j != i`.
- Sorting the array in place and returning indices from the sorted order.
- Using `int` math where the complement can overflow in a real system.
- Returning `new int[0]` or `null` when no pair exists, without stating the contract.
' WHERE slug = 'lc-two-sum';
UPDATE interview_questions SET title = 'LeetCode 20 — Valid Parentheses', spoken_answer = 'The string has only the six bracket characters. It is valid when every opener is closed by the same type, in the right nesting order. The natural structure is a stack. The bracket opened most recently is the one that must close first. That is exactly last in, first out. I scan left to right. On an opening bracket, I push the closing character I''ll expect later. That saves me a lookup table when I close. On a closing bracket, the stack must not be empty, and its top must equal this character. Otherwise I return false right away. At the end, the stack must be empty, or some opener was never closed. That is O of n time, and O of n space in the worst case, like a long run of opening brackets. A cheap early exit is an odd length, which can never be balanced. In Java I use ArrayDeque, not the old Stack class. Stack extends Vector and synchronizes every call. If the interviewer asks about only one bracket type, I''d drop the stack. I''d keep a single counter that must never go below zero. This is the same idea a JSON or expression parser uses for nesting. So I''d also mention limiting the depth to protect against malicious input.', content = '## TL;DR

Brackets nest. The bracket opened **most recently** must be the **first one closed**. That is LIFO, so use a stack. On every opener, push the *expected closer*. On every closer, pop and compare. The string is valid if and only if there is no mismatch and the stack ends empty. O(n) time, O(n) space. Use `ArrayDeque` instead of `java.util.Stack`.

## Problem in my own words

You get a string made only of `(`, `)`, `[`, `]`, `{`, `}`. Decide if it is well-formed. That means three things. Every opening bracket has a matching closing bracket of the same kind. Pairs close in the reverse order they opened. And there are no stray closers. The length is up to about 10^4.

Examples: `"([]{})"` is valid. `"(]"` is not (wrong type). `"([)]"` is not (wrong order). `"(("` is not (never closed). `"))"` is not (nothing to close).

## Brute force → optimal

| Approach | Time | Space | Comment |
|---|---|---|---|
| Keep deleting `()`, `[]`, `{}` until nothing changes | O(n²) | O(n) | Correct, but each pass rebuilds the string |
| Counter per bracket type | O(n) | O(1) | **Wrong**: accepts `"([)]"` because it ignores order |
| **Stack of expected closers** | **O(n)** | **O(n)** | Correct and standard |

It is useful to *reject the counter idea out loud*. It shows you know why order matters.

## Intuition

Read `"{ [ ( ) ] }"` from left to right. When you see `)`, the only bracket it can legally close is the latest unclosed one, `(`. Once that pair is gone, `]` must close `[`, and so on. The set of "currently open" brackets acts like a stack. You only ever touch the top.

Pushing the **closer** instead of the opener is a small trick. When a closer arrives, you compare characters directly. You don''t need a map from `)` to `(`.

```mermaid
flowchart TD
    S["read next char c"] --> O{"c is an opener ?"}
    O -- yes --> P["push matching closer"]
    P --> S
    O -- no --> E{"stack empty ?"}
    E -- yes --> F["return false"]
    E -- no --> M{"pop equals c ?"}
    M -- no --> F
    M -- yes --> S
    S -- "end of string" --> Z{"stack empty ?"}
    Z -- yes --> T["return true"]
    Z -- no --> F
```

## Java solution

```java
import java.util.ArrayDeque;
import java.util.Deque;

class Solution {
    public boolean isValid(String s) {
        int n = s.length();
        if ((n & 1) == 1) return false;              // odd length can never balance

        Deque<Character> stack = new ArrayDeque<>(n / 2);
        for (int i = 0; i < n; i++) {
            char c = s.charAt(i);
            switch (c) {
                case ''('' -> stack.push('')'');         // remember what must close it
                case ''['' -> stack.push('']'');
                case ''{'' -> stack.push(''}'');
                default -> {
                    // closer: must match the most recent unclosed opener
                    if (stack.isEmpty() || stack.pop() != c) return false;
                }
            }
            if (stack.size() > n - i - 1) return false; // optional: too many opens left to close
        }
        return stack.isEmpty();
    }
}
```

`stack.pop()` returns a `Character`. When you compare it with a `char` using `!=`, Java unboxes it. So this is a value comparison, not a reference comparison. Comparing two `Character` objects with `!=` would be a bug outside the -128..127 cache range. All ASCII brackets are inside that range, which is exactly why such bugs stay hidden.

### Allocation-free version with a char array

`Deque<Character>` boxes values. The boxes are cached, so that is cheap, but it still chases pointers. A `char[]` used as a stack is faster. That is what I would write in the hot path of a parser:

```java
class SolutionArray {
    public boolean isValid(String s) {
        char[] stack = new char[s.length()];
        int top = 0;                                   // next free slot
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case ''('' -> stack[top++] = '')'';
                case ''['' -> stack[top++] = '']'';
                case ''{'' -> stack[top++] = ''}'';
                default -> {
                    if (top == 0 || stack[--top] != c) return false;
                }
            }
        }
        return top == 0;
    }
}
```

## Why not `java.util.Stack`?

| | `java.util.Stack` | `ArrayDeque` |
|---|---|---|
| Since | JDK 1.0 | JDK 6 |
| Backing | extends `Vector` (array) | circular array |
| Synchronization | every method `synchronized` | none |
| Null elements | allowed | rejected (fail fast) |
| API leakage | exposes `get(index)`, `insertElementAt` etc. | clean `Deque` contract |

The Javadoc of `Stack` itself recommends `Deque` implementations instead. Locks with no contention are cheap on modern JVMs. But inheriting from `Vector` breaks the stack abstraction. It also tells a reviewer that your Java is out of date.

## Dry run

`s = "{[()]}"`

| i | c | action | stack (top on right) |
|---|---|---|---|
| 0 | `{` | push `}` | `}` |
| 1 | `[` | push `]` | `} ]` |
| 2 | `(` | push `)` | `} ] )` |
| 3 | `)` | pop `)` equals c | `} ]` |
| 4 | `]` | pop `]` equals c | `}` |
| 5 | `}` | pop `}` equals c | empty |
| end | | stack empty | **true** |

`s = "([)]"`: push `)`, push `]`. Then `)` arrives. Pop gives `]`. That is a mismatch, so the answer is **false**.

## Complexity

- **Time:** O(n). Each character is pushed and popped at most once.
- **Space:** O(n) in the worst case. An input like `"(((())))"` really does hold n/2 entries at its peak. The optional "too many opens left" check also caps the stack at about n/2 for invalid input.

## Edge cases

- Empty string: valid (the stack is empty). Confirm this with the interviewer. LeetCode''s limits say the length is at least 1.
- A leading closer, like `")("`: the stack is empty on the first char, so false.
- Only openers: the loop finishes with a non-empty stack, so false.
- Odd length: it can''t balance, so return early.
- Other characters (if the input were not restricted): decide whether to ignore or reject them. My `default` branch treats anything else as a closer. That would be wrong for letters. So in a general version, I would add explicit cases.

## Variants and follow-ups

| Variant | Idea |
|---|---|
| Single bracket type | Counter: `++` on `(`, `--` on `)`, fail if negative, end at zero. O(1) space |
| Minimum additions to make valid (LC 921) | Counter of unmatched opens plus count of unmatched closes |
| Minimum removals to make valid (LC 1249) | Stack of indices, remove the leftover indices |
| Longest valid parentheses substring (LC 32) | Stack of indices with a sentinel `-1`, or two-pass counters |
| Generate all valid strings (LC 22) | Backtracking with open/close counts |
| Valid with `*` wildcards (LC 678) | Track a range [minOpen, maxOpen] greedily |
| Expression evaluation (LC 224) | Stack of operators/operands, same nesting idea |

## Common follow-ups

- **"How would you check brackets in a huge file you can''t load?"** Stream it one character at a time. Memory is O(max nesting depth), not O(file size).
- **"Can it be parallelized?"** Yes. Each chunk shrinks to a pair: a prefix of unmatched closers and a suffix of unmatched openers. Chunks combine associatively, so a parallel reduce works. For a single bracket type, the summary is just two counts.
- **"Where does this show up in real systems?"** JSON and XML parsers, template engines, and SQL tokenizers. Jackson, for example, has a configurable maximum nesting depth (through `StreamReadConstraints`, default 1000 in recent 2.x versions). It exists so that deeply nested input can''t exhaust the stack or memory.

## How to talk through it in the interview

1. Ask about the allowed characters, and whether empty is valid.
2. Reject per-type counters, with `"([)]"` as the counterexample.
3. Introduce the stack and the push-the-closer trick.
4. Code it. Mention `ArrayDeque` vs `Stack` in one line.
5. Dry-run one valid and one invalid input. State O(n)/O(n). Offer the counter optimization for one bracket type.

## Pitfalls

- Forgetting the final `isEmpty()` check, so `"(("` passes.
- Calling `pop()` on an empty `ArrayDeque`. It throws `NoSuchElementException` instead of returning false.
- Comparing two boxed `Character` objects with `==`.
- Using a recursive descent parser with no depth limit on untrusted input.
' WHERE slug = 'lc-valid-parentheses';
UPDATE interview_questions SET title = 'LeetCode 98 — Validate Binary Search Tree', spoken_answer = 'The trap in this problem is checking each node only against its own children. A tree can pass that local check and still be invalid. For example, take root five, right child six, and six has a left child of four. Four is fine next to six. But it sits in five''s right subtree, so it must be greater than five. The BST rule is global. Every node must sit strictly inside an open interval set by its ancestors. So I do a DFS that carries a lower bound and an upper bound. The root has no bounds. When I go left, the upper bound becomes the current value. When I go right, the lower bound becomes the current value. If any node falls outside its interval, I return false. To handle values equal to Integer min or max, I use long bounds or nullable Integer bounds, not the int sentinels. That is O of n time, since I visit every node once. It is O of h space for the recursion. That is log n for a balanced tree, but n for a skewed one. The other option is an in order traversal. For a valid BST, it must produce a strictly increasing sequence. So I only need to remember the previous value. For very deep trees, I''d write that traversal iteratively with an explicit stack, to avoid a StackOverflowError.', content = '## TL;DR

The BST rule is **global**. It is not just about parent and child. Pass an open interval `(low, high)` down the recursion. When you go left, tighten `high` to the node''s value. When you go right, tighten `low`. Any node outside its interval fails. Use `long` or nullable bounds, so nodes with `Integer.MIN_VALUE` / `MAX_VALUE` still work. An equal approach: an in-order traversal must be **strictly increasing**. O(n) time, O(h) space.

## Problem in my own words

You get the root of a binary tree of `int` values. Decide if it follows the binary search tree definition used here. For every node, *all* values in its left subtree are strictly smaller. *All* values in its right subtree are strictly larger. And both subtrees are BSTs too. So duplicates are invalid. The tree has up to about 10^4 nodes, and values cover the full `int` range.

## Brute force → optimal

| Approach | Time | Space | Correct? |
|---|---|---|---|
| Compare each node with its direct children | O(n) | O(h) | **No**, misses violations deeper down |
| For each node, scan its whole left subtree for the max and right subtree for the min | O(n²) worst (skewed) | O(h) | Yes, slow |
| Post-order returning (min, max, valid) per subtree | O(n) | O(h) | Yes |
| **Top-down bounds** | **O(n)** | **O(h)** | Yes, simplest |
| **In-order, strictly increasing** | **O(n)** | **O(h)** | Yes, elegant |
| Morris in-order traversal | O(n) | O(1) | Yes, changes the tree for a while |

## Intuition

Each node inherits limits from every ancestor where the path turned. Walk from the root to a node. Each "went left at value v" means "must be < v". Each "went right at value v" means "must be > v". Only the tightest limit of each kind matters. So two numbers, `low` and `high`, sum up the whole path.

```mermaid
flowchart TD
    R["5 : (-inf, +inf)"] --> A["3 : (-inf, 5)"]
    R --> B["8 : (5, +inf)"]
    A --> C["1 : (-inf, 3)"]
    A --> D["4 : (3, 5)"]
    B --> E["6 : (5, 8)"]
    B --> F["9 : (8, +inf)"]
```

Here is a counterexample for the local check. Root 5 has right child 6, and 6 has left child 4. Node 4 inherits the interval (5, 6), so it fails, even though 4 < 6 locally.

## Java solution: recursive bounds

```java
class Solution {
    public boolean isValidBST(TreeNode root) {
        return valid(root, Long.MIN_VALUE, Long.MAX_VALUE);
    }

    // Node value must lie in the OPEN interval (low, high)
    private boolean valid(TreeNode node, long low, long high) {
        if (node == null) return true;                     // empty subtree is a BST
        if (node.val <= low || node.val >= high) return false;
        return valid(node.left, low, node.val)             // left: tighten upper bound
            && valid(node.right, node.val, high);          // right: tighten lower bound
    }
}
```

**Why `long`?** Say you used `Integer.MIN_VALUE` as the starting lower bound. Then a node with value `Integer.MIN_VALUE` would fail `val <= low`, even though it is legal. Widening to `long` puts the sentinels out of reach. Another option, which works for any comparable type, is nullable bounds:

```java
private boolean valid(TreeNode node, Integer low, Integer high) {
    if (node == null) return true;
    if ((low != null && node.val <= low) || (high != null && node.val >= high)) return false;
    return valid(node.left, low, node.val) && valid(node.right, node.val, high);
}
```

That version extends to `T extends Comparable<T>`. It is what you''d write for a generic BST library.

## Java solution: iterative in-order

```java
import java.util.ArrayDeque;
import java.util.Deque;

class SolutionInorder {
    public boolean isValidBST(TreeNode root) {
        Deque<TreeNode> stack = new ArrayDeque<>();
        TreeNode cur = root;
        Integer prev = null;                       // null until the first visited node
        while (cur != null || !stack.isEmpty()) {
            while (cur != null) {                  // go as far left as possible
                stack.push(cur);
                cur = cur.left;
            }
            cur = stack.pop();                     // visit
            if (prev != null && cur.val <= prev) return false; // must strictly increase
            prev = cur.val;
            cur = cur.right;                       // then the right subtree
        }
        return true;
    }
}
```

The iterative traversal keeps its stack in heap memory. So a degenerate tree of 10^5 nodes (basically a linked list) won''t hit `StackOverflowError`. It also exits early at the first inversion.

## Dry run

Tree: root 5, left 1, right 6. Node 6 has children 4 (left) and 7 (right).

| Call | val | interval | in range? | next |
|---|---|---|---|---|
| root | 5 | (-inf, +inf) | yes | left with (-inf, 5) |
| left | 1 | (-inf, 5) | yes | children null, true |
| right | 6 | (5, +inf) | yes | left with (5, 6) |
| 6.left | 4 | (5, 6) | **no, 4 <= 5** | return false |

The short-circuit `&&` means we never visit 7. The in-order version would produce `1, 5, 4, ...` and fail at 4 <= 5.

## Complexity

- **Time:** O(n), since each node is checked once.
- **Space:** O(h) for the recursion or the explicit stack. That is O(log n) for a balanced tree and O(n) for a skewed one. Morris traversal gets to O(1) by threading right pointers for a while. The cost is that it changes the tree during the walk, which is not safe if other threads read it.

## Edge cases

- Empty tree: valid by convention.
- A single node with value `Integer.MIN_VALUE` or `Integer.MAX_VALUE`: valid. This is the test that the `int` sentinel version fails.
- Duplicates: `[2, 2, 2]` is invalid under the strict definition. Confirm with the interviewer. Some definitions allow duplicates on one side, which changes `<=` to `<` on that side.
- Skewed trees: valid but deep, which affects recursion depth.

## Variants and follow-ups

| Problem | Relation |
|---|---|
| Recover Binary Search Tree (LC 99) | In-order, find the two swapped nodes, swap them back |
| Kth Smallest Element in a BST (LC 230) | In-order, stop at k |
| Largest BST Subtree (LC 333) | Post-order returning (isBst, min, max, size) |
| Lowest Common Ancestor of a BST (LC 235) | Use the ordering to pick a direction |
| Inorder Successor in BST (LC 285) | Walk with bounds |
| Convert Sorted Array to BST (LC 108) | Build a balanced tree from the middle |

## Common follow-ups

- **"Why is the in-order approach correct?"** In-order visits the left subtree, then the node, then the right subtree. By induction, a tree is a BST if and only if that sequence is strictly increasing.
- **"Where does this matter in real Java code?"** `TreeMap` is a red-black tree. Its correctness depends on a consistent comparator. Say a comparator breaks transitivity, or a key changes after insertion. That breaks the BST invariant, and lookups silently miss entries. The validator above is how you''d write a debug assertion for a custom tree.
- **"Can you do it bottom-up?"** Yes. Return `(valid, min, max)` from each subtree and check `left.max < node.val < right.min`. This helps when you need subtree info anyway (largest BST subtree).
- **"What about very large trees in production?"** Use iterative traversal. Or validate subtrees in parallel with a `ForkJoinPool`, because the left and right checks are independent once you know their bounds.

## How to talk through it in the interview

1. Restate the problem and confirm it is strict (duplicates are invalid).
2. Give the 5 / 6 / 4 counterexample to show the local check is wrong.
3. Explain the interval idea. Code the recursive version with `long` bounds.
4. Dry-run the failing example.
5. Offer in-order as an alternative, plus the iterative version for deep trees.

## Pitfalls

- Comparing only with direct children.
- Using `Integer.MIN_VALUE` / `MAX_VALUE` as sentinels.
- Using `<` instead of `<=` in the bound check, which accepts duplicates.
- Starting `prev` at `Integer.MIN_VALUE` in the in-order version. It fails on a tree whose smallest value is exactly that.
- Deep recursion on degenerate trees without thinking about stack size.
' WHERE slug = 'lc-validate-bst';
UPDATE interview_questions SET title = 'Distributed transactions — why not two-phase commit (2PC), and what do you use instead?', spoken_answer = 'In two phase commit, a coordinator asks every participant to prepare. That means each one writes its changes durably, keeps its locks, and promises it can commit. If everyone votes yes, the coordinator logs the decision and tells them all to commit. Otherwise it tells them to abort. This gives real atomicity, but it is a blocking protocol. Participants hold row locks for the whole round trip, so throughput drops. And if the coordinator crashes after prepare, participants are stuck in doubt, still holding locks, until it comes back. On top of that, much of what we use in microservices does not speak XA at all. Think of Kafka, most NoSQL stores, and every third party HTTP API. 2PC also ties the availability of all services together. So in microservices I use sagas. A saga is a sequence of local transactions, where each step has a compensating action. I combine it with the transactional outbox, so events are never lost, and with idempotent consumers, so retries are safe. When I need reservations, I use try confirm cancel. There, the try step holds a resource with an expiry. And the first thing I check is the boundary itself. If two pieces of data must always change together, they probably belong in the same service and database. Then a plain local transaction does the job.', content = '## TL;DR

2PC gives you **atomicity across resources**. The price is **blocking, held locks, and tied-together availability**. That trade is OK inside one application that talks to two XA-capable resources on a reliable network. It is almost never OK between microservices that deploy on their own. Between services, you replace atomicity with **eventual consistency you can reason about**. That means local transactions + transactional outbox + idempotent consumers + sagas (or TCC when you need reservations). The best distributed transaction is the one you design away, by putting the invariant inside one service.

## How 2PC actually works

There is one **coordinator**. This is a transaction manager such as Narayana, Atomikos, or an app server''s JTA TM. There are also several **participants**. These are resource managers, like a PostgreSQL database or an IBM MQ queue.

```mermaid
sequenceDiagram
    participant TM as Coordinator
    participant A as DB A
    participant B as DB B
    TM->>A: PREPARE
    TM->>B: PREPARE
    A-->>TM: vote YES, changes durable, locks held
    B-->>TM: vote YES, changes durable, locks held
    Note over TM: force-write COMMIT decision to its log
    TM->>A: COMMIT
    TM->>B: COMMIT
    A-->>TM: ack, locks released
    B-->>TM: ack, locks released
```

Here is how it works:

1. **Phase 1 (prepare / vote).** Each participant writes its redo information durably and keeps its locks. Voting YES is a *promise*: "whatever happens, I can commit if you tell me to." After it votes YES, it may no longer abort on its own.
2. **Decision.** The coordinator force-writes COMMIT or ABORT to its own log. That write is the real commit point of the global transaction.
3. **Phase 2 (commit / abort).** Participants apply the decision and release their locks.

In PostgreSQL, this is `PREPARE TRANSACTION ''gid''` followed by `COMMIT PREPARED ''gid''`. It is off by default (`max_prepared_transactions = 0`). That tells you how often the PostgreSQL community expects people to use it. Prepared transactions survive a restart. They keep their locks until someone resolves them. You can see them in `pg_prepared_xacts`.

### The failure that makes 2PC "blocking"

Say the coordinator dies **after** participants voted YES, but **before** they heard the decision. Now they are *in doubt*. They can''t commit, because maybe someone else voted NO. They can''t abort, because maybe the coordinator already logged COMMIT. So they wait, holding row locks, until the coordinator recovers. Every other transaction that touches those rows queues up behind them. In production, this looks like "a few rows are locked forever after a deploy". Then someone has to run `ROLLBACK PREPARED` by hand at 3 a.m. That risks a heuristic outcome, where A committed and B rolled back.

Three-phase commit and consensus-based commit remove the single-coordinator blocking. Examples are Paxos Commit, or what Spanner does with Paxos groups as participants. But you can''t just bolt these onto a set of Spring Boot services with different databases.

## Why it does not fit microservices

| Problem | Why it hurts |
|---|---|
| Lock duration | Locks span network round trips to every participant; the slowest participant''s p99 becomes your lock hold time |
| Coupled availability | Availability is about the product of all participants'' availability; one sick service blocks commits everywhere |
| Protocol support | Kafka transactions are not XA; MongoDB, DynamoDB, Redis, S3, Stripe and any REST API have no XA |
| Encapsulation | The coordinator needs direct access to every service''s database, which breaks "each service owns its data" |
| Operations | Heuristic outcomes, in-doubt transactions, TM recovery logs to back up and monitor |
| Scale | Throughput is limited by the most contended row across all participants |

## What to use instead

### 1. Local transaction + transactional outbox

Make each service''s state change atomic with its *intent to notify others*. The business row and the outbox row go into the same local transaction. A relay (Debezium CDC or a poller) then publishes to Kafka. You get "if it committed, the event will be published sooner or later", with no distributed protocol at all.

### 2. Saga

A saga is a business process written as a sequence of local transactions `T1..Tn`. Each one has a compensating transaction `C1..Cn-1`. If `Tk` fails, you run `Ck-1..C1`. Sagas give you **ACD without the I**. Other parts of the system can see the in-between states. So you add countermeasures, such as a `PENDING` status (a semantic lock).

```java
// Orchestrated saga step, Spring Boot 3 style. State is persisted per saga instance.
@Service
@RequiredArgsConstructor
class CheckoutSaga {
    private final SagaRepository sagas;

    @Transactional
    public void onInventoryReserved(UUID sagaId) {
        Saga saga = sagas.findByIdForUpdate(sagaId).orElseThrow();
        if (saga.step() != Step.RESERVING) return;        // duplicate or late event: ignore
        saga.moveTo(Step.CHARGING);
        // the command goes to the outbox in the same tx, never sent directly to the broker
        saga.enqueue(new ChargePayment(saga.orderId(), saga.amount(), saga.idempotencyKey()));
    }

    @Transactional
    public void onPaymentFailed(UUID sagaId, String reason) {
        Saga saga = sagas.findByIdForUpdate(sagaId).orElseThrow();
        if (saga.step() != Step.CHARGING) return;
        saga.moveTo(Step.COMPENSATING);
        saga.enqueue(new ReleaseInventory(saga.orderId()));  // compensation C1
    }
}
```

### 3. TCC (Try-Confirm-Cancel)

TCC is a business-level 2PC that uses **timeouts instead of locks**. `Try` reserves a resource with an expiry. For example, it holds seats, authorizes a card, or moves stock into a `reserved` bucket. `Confirm` turns the reservation into the real thing. `Cancel`, or the expiry, releases it. Card authorization and capture is TCC in the real world. An authorization that is never captured simply expires after some days.

```sql
-- Try: reserve stock without overselling; holds no DB lock after commit
UPDATE stock
   SET available = available - :qty,
       reserved  = reserved  + :qty
 WHERE sku = :sku AND available >= :qty;     -- 0 rows updated = cannot reserve

INSERT INTO reservation(id, sku, qty, expires_at, status)
VALUES (:rid, :sku, :qty, now() + interval ''15 minutes'', ''HELD'');
```

A sweeper job cancels `HELD` reservations that are past `expires_at`. Confirm and Cancel must be idempotent. Cancel must also cope with arriving *before* Try (the "empty rollback" case), because messages can arrive out of order.

### 4. Redesign the boundary

Say stock allocation must always be atomic with the order. Then maybe allocation belongs in the Order service. Or maybe you can relax the invariant ("we may oversell by a few units and backorder"). Ask the business what a short-lived inconsistency really costs. It is often less than the cost of distributed locking.

## Comparison

| | 2PC / XA | Saga | TCC |
|---|---|---|---|
| Atomicity | Yes, all or nothing | Eventual, via compensations | Business-level, via reservations |
| Isolation | Locks held during the protocol | None, in-between states visible | Reserved state is visible but explicit |
| Availability | Blocked if the coordinator fails | High | High, timeouts release |
| Latency | High, extra round trips and fsyncs | Low per step | Medium, two calls per participant |
| Works with Kafka / HTTP APIs | No | Yes | Yes, if participants expose the three operations |
| Complexity lives in | Infrastructure (TM, recovery) | Application (compensations, state) | Application (reservation model, sweepers) |
| Typical use | Legacy app server: DB + JMS | Checkout, onboarding, booking | Seats, inventory, payment auth/capture |

## When 2PC is still reasonable

- One service with two XA resources (a database + IBM MQ / ActiveMQ) in a legacy Jakarta EE stack, with modest throughput on a reliable LAN.
- Inside a distributed SQL database that runs 2PC internally (Spanner, CockroachDB, YugabyteDB). You get distributed atomicity. But the database runs the protocol on top of consensus replication, not you.
- Back-office batch jobs, where throughput does not matter and the simplicity of "all or nothing" wins.

Even then, think about "best-effort 1PC". Commit the database last, make the message consumer idempotent, and skip the TM completely.

## Production story

A travel platform booked flight + hotel through an XA transaction. It spanned two databases owned by two teams. During a database failover, the TM lost its connection after prepare. About 40 hotel inventory rows stayed locked in `pg_prepared_xacts` for 25 minutes. Every booking for those hotels timed out. The on-call engineer could not tell whether to commit or roll back. Here is what replaced it. A Booking service now orchestrates a saga. The hotel and flight services expose `hold / confirm / release` with a 15-minute hold. Every command carries an idempotency key. Events flow through outbox + Debezium. Lock time dropped from "the length of the slowest network call" to "one local transaction". And a failure now shows up as a visible `COMPENSATING` saga instance, not as invisible locks.

## Common follow-ups

- **"Is Kafka exactly-once a distributed transaction?"** Only inside Kafka. It covers consume-transform-produce across topics with a `transactional.id`. It does not include your database, so it does not replace the outbox.
- **"What if a compensation fails?"** Retry it with backoff. Compensations must be idempotent and built so they succeed in the end. If one truly cannot succeed, park the saga in a `NEEDS_ATTENTION` state and alert a human. Never drop it silently.
- **"What is a pivot transaction?"** It is the step after which the saga can no longer roll back (for example, the shipment left the warehouse). Steps after it can only be retried. So put the risky, compensatable steps before it.
- **"How do you keep step order if messages arrive out of order?"** The orchestrator saves its state and checks the expected step before it acts. It ignores duplicates and stale messages.
- **"Does Spring''s `ChainedTransactionManager` solve this?"** No. It is best-effort 1PC (it commits in sequence), and it is deprecated. A crash between commits still leaves partial state.

## Pitfalls

- Calling another service over HTTP inside `@Transactional` and assuming it is part of the transaction. The remote side commits on its own.
- Designing compensations as "delete the row" instead of a semantic undo (refund, cancel, release). You lose the audit trail.
- No idempotency keys, so a retried `ChargePayment` charges twice.
- Ignoring the isolation gap: another saga reads stock that is reserved but not yet confirmed.
- Turning on `max_prepared_transactions` with no monitoring of `pg_prepared_xacts`.
- Splitting services so finely that a simple invariant now needs a saga.
' WHERE slug = 'ms-2pc-vs-saga';
UPDATE interview_questions SET title = 'Strong vs eventual consistency — how do you ensure data consistency across microservices?', spoken_answer = 'Inside one service and one database, I get strong consistency from ACID transactions. So I keep any invariant that must never break inside one aggregate and one transaction. An example is an account balance that can never go below zero. Across services there is no shared transaction. So I accept eventual consistency and build it to be safe. Changes are published reliably with the transactional outbox. Consumers are idempotent, so duplicates do nothing. They handle events that arrive out of order with version numbers, and by partitioning on the aggregate id. Business processes with many steps run as sagas with compensations. The user experience has to be honest about this. For example, show an order as pending until payment confirms. And give the user read your writes, so they see their own change right away. Sometimes the business truly needs a strong guarantee, like not overselling the last ticket. Then I keep that decision in a single owner service. I use a conditional update or a reservation, or I call the owner synchronously. And I always add a reconciliation job. It compares sources of truth and repairs drift. Eventually consistent systems need a safety net, and a way to prove they actually converged.', content = '## TL;DR

Consistency is not a single on/off switch. You pick **where** you need strong guarantees. Usually that is a handful of invariants: money, stock, uniqueness. You keep those inside **one service, one aggregate, one local transaction**. Everything that crosses a service boundary is **eventually consistent by design**. You make that safe with four tools: reliable publishing (outbox), idempotent consumers that handle ordering, sagas for multi-step processes, and reconciliation to catch what slips through. Then you make the UX show what is really going on (`PENDING`, read-your-writes).

## The consistency spectrum

Here they are from strongest to weakest, with what each one means for a client:

| Model | Guarantee | Where you meet it |
|---|---|---|
| Linearizable | Every operation seems to take effect at one instant between call and return; reads see the latest write | Single-leader DB on the primary, etcd/ZooKeeper, Spanner |
| Sequential | All clients see the same order of operations, but not always in real time | Some replicated logs |
| Causal | If A caused B, everyone sees A before B | Causal+ stores, carefully keyed Kafka partitions |
| Read-your-writes | A client always sees its own writes | Reading from the primary after a write, session tokens |
| Monotonic reads | A client never sees time go backwards | Sticky routing to one replica |
| Eventual | If writes stop, replicas converge | Async replicas, event-driven read models, caches |

Interviewers look for two points:

- **ACID "C" is not CAP "C".** ACID consistency means your invariants hold after a transaction. CAP consistency means linearizability.
- **Most user-facing flows only need read-your-writes and monotonic reads**, not global linearizability. Those are much cheaper to provide.

### CAP and PACELC

CAP says that during a network **P**artition, you choose **A**vailability or **C**onsistency. PACELC adds the part that matters 99.9% of the time. **E**lse, when there is no partition, you trade **L**atency against **C**onsistency. A synchronous replica in another region gives you stronger consistency, but it adds tens of milliseconds to every commit. An async replica is fast, but it may lag behind.

## Strong consistency inside a boundary

An aggregate is the unit of consistency. Invariants that must never break live in one place:

```java
@Entity
class Account {
    @Id UUID id;
    long balanceCents;
    @Version long version;            // optimistic lock: concurrent updates conflict

    void withdraw(long amount) {
        if (amount > balanceCents) throw new InsufficientFunds(id);
        balanceCents -= amount;
    }
}
```

For hot rows, a single conditional statement is even stronger, and cheaper than read-modify-write:

```sql
UPDATE ticket_stock
   SET remaining = remaining - 1
 WHERE event_id = :id AND remaining > 0;   -- 1 row = sold, 0 rows = sold out
```

No other service may write to `ticket_stock`. Other services ask the owner (with a sync call or a command), or they react to its events.

## Eventual consistency across boundaries, done safely

```mermaid
flowchart LR
    A["Order service<br/>local tx: order + outbox"] --> R["Relay<br/>Debezium / poller"]
    R --> K["Kafka topic<br/>key = orderId"]
    K --> B["Billing consumer<br/>idempotent, versioned"]
    K --> C["Search read model<br/>upsert if newer"]
    B --> REC["Nightly reconciliation"]
    A --> REC
```

### 1. Publish reliably

Never dual-write (`save()` then `kafka.send()`). Write an outbox row in the same transaction, and let a relay publish it. Delivery becomes at-least-once, and no events get lost.

### 2. Consume idempotently and in order

```java
@KafkaListener(topics = "orders")
@Transactional
public void on(OrderEvent e) {
    // 1. dedupe: insert fails silently if we''ve seen this event id
    if (inbox.insertIfAbsent(e.eventId()) == 0) return;
    // 2. ignore stale versions (out-of-order delivery after retries or replays)
    int updated = jdbc.update("""
        UPDATE order_view SET status = ?, version = ?
         WHERE order_id = ? AND version < ?""",
        e.status().name(), e.version(), e.orderId(), e.version());
    if (updated == 0) {
        jdbc.update("""
            INSERT INTO order_view(order_id, status, version) VALUES (?, ?, ?)
            ON CONFLICT (order_id) DO NOTHING""",
            e.orderId(), e.status().name(), e.version());
    }
}
```

Use the aggregate id as the Kafka key. That gives you ordering per aggregate, because Kafka only guarantees order within a partition. Version checks protect you when ordering breaks anyway (replays, multiple producers, rebalances).

### 3. Sagas for business processes

"Place order → reserve stock → charge card → confirm" is a saga. Each step is a local transaction with a compensation. Other parts of the system can see the in-between states. So mark them clearly (`PENDING_PAYMENT`), and make other flows respect them.

### 4. Reconcile

Even with all of the above, bugs, manual fixes, and replays cause drift. A reconciliation job compares two sources of truth. For example: orders vs payments vs the payment provider''s settlement file. It reports mismatches as a metric. Then it either repairs them on its own or opens a ticket. This is how you *prove* that the system converges.

## UX patterns for eventual consistency

| Situation | Pattern |
|---|---|
| User just submitted something | Return `202 Accepted` + resource id, show "processing", poll or push via WebSocket/SSE |
| User reloads and must see their change | Read-your-writes: read from the owner/primary for N seconds after a write, or pass a version token and wait until the read model catches up |
| List pages built from projections | Accept lag, show "last updated", optimistic UI updates |
| Money or stock shown to the user | Read from the owner service, not a cache |

Here is a neat trick for read-your-writes with CQRS. The command returns the new `version`. The query endpoint accepts `?minVersion=`. It waits briefly (or returns 409/retry) until the projection reaches that version.

## Choosing per use case

| Data | Consistency needed | Technique |
|---|---|---|
| Account balance, ticket stock | Strong, single writer | One service, conditional update or optimistic lock |
| Unique username / email | Strong | Unique constraint in the owner DB |
| Order status shown to buyer | Read-your-writes | Read from owner or version-aware query |
| Product search, recommendations | Eventual (seconds to minutes) | Event-fed read model |
| Analytics, reporting | Eventual (minutes to hours) | CDC into a warehouse |
| Cross-service totals (order paid = payment captured) | Eventual + verified | Saga + reconciliation |

## Production story

An e-commerce team had Order and Payment services. After commit, Payment sent `PaymentCaptured` with a direct `kafkaTemplate.send()`. During a rolling restart of the brokers, a few hundred sends failed. They were only logged. Customers were charged, but their orders stayed `PENDING_PAYMENT`. Support found out from complaints two days later. The fix had three parts. First, an outbox in Payment, so no more lost events. Second, version-checked idempotent consumers in Order, so replays became safe. Third, a reconciliation job every 15 minutes that compared captured payments with order status and emitted `reconciliation_mismatch_total`. The first run found 312 old mismatches. Since then, the metric sits at zero. When it doesn''t, someone gets paged before customers notice.

## Common follow-ups

- **"How do you handle a consumer that is an hour behind?"** Lag is a metric with an alert. The UX must tolerate it. Idempotent consumers let you scale out by partitions and catch up safely.
- **"Can''t you just use a distributed transaction?"** 2PC blocks and ties availability together. Kafka and most APIs don''t support it. Sagas + outbox are the practical answer.
- **"What about two services writing the same entity?"** Avoid it. Each piece of data has one owner. Everyone else sends commands or keeps a read-only copy.
- **"Can you get causal consistency with Kafka?"** Per key, yes: same key, same partition, one producer per key. Across keys, you need explicit causality metadata (versions, vector clocks) or a single partition.
- **"How do you test eventual consistency?"** Use contract tests for event schemas. Use integration tests with Testcontainers that assert convergence with Awaitility. And use chaos tests that drop or duplicate messages.

## Pitfalls

- Dual writes to the DB and the broker without an outbox.
- "Last write wins" by wall-clock timestamp across machines. Clock skew silently loses updates. Use versions from the owner instead.
- Caching data that needs strong consistency (balances, stock) and reading it to make decisions.
- Read replicas behind a "save, then redirect to view" flow. This leads to "my change disappeared" bug reports.
- No reconciliation, so customers are the ones who discover drift.
- Treating "eventual" as "someone will notice eventually". Define and measure a convergence SLO (for example, 99% of events applied within 5 seconds).
' WHERE slug = 'ms-consistency-models';
UPDATE interview_questions SET title = 'How do you implement a distributed lock, and why are Redis locks risky without fencing tokens?', spoken_answer = 'The simple version is Redis SET with NX and an expiry. I store a random value, so only the owner can release the lock. To release it, a small Lua script deletes the key only if the value still matches. The danger is that a lock with a timeout is not safe on its own. The holder can pause, for example for a long GC, a container CPU throttle, or a network stall. Then the lease expires and another process takes the lock. Now two processes believe they own it, and both write. The holder cannot detect this reliably, because the pause can happen between checking the lock and doing the write. The fix is fencing tokens. The lock service hands out a number that goes up with every grant. The client sends it with each write. The protected resource rejects any write with a token older than one it has already seen. Redlock improves availability across several Redis nodes. But it still gives no fencing token, and it depends on timing assumptions. So first I decide what the lock is for. If it is for efficiency, to avoid duplicate work, Redis is fine. If it is for correctness, I use etcd or ZooKeeper with fencing. Even better, I avoid the distributed lock completely. I let the database enforce it with a unique constraint, a conditional update, or select for update skip locked.', content = '## TL;DR

A distributed lock is really a **lease**. It means "you own this until time T". You need leases, because a crashed client must not hold the lock forever. But leases create a basic problem. The holder can lose the lease **without knowing it**. So the senior answer has three parts:

1. **Classify the lock.** Is it an efficiency lock (some double work now and then is fine)? Or is it a correctness lock (running twice corrupts data)?
2. **For correctness, add fencing.** The resource itself must reject old holders. It does this with a token that only ever goes up (monotonically increasing).
3. **Prefer not having one.** If you protect a database row, let the database''s own concurrency control do the work.

## The basic Redis lock

```text
SET lock:order:42 <random-uuid> NX PX 30000     # acquire only if absent, 30s TTL
```

Release must be an atomic **compare-and-delete**. If it is not, you may delete someone else''s lock after yours has expired:

```lua
-- KEYS[1] = lock key, ARGV[1] = my token
if redis.call("GET", KEYS[1]) == ARGV[1] then
  return redis.call("DEL", KEYS[1])
else
  return 0
end
```

In Java, you would usually use Redisson. It adds reentrancy and a **watchdog**. The watchdog extends the TTL while the JVM that holds the lock is alive (default lease 30 s, renewed about every 10 s):

```java
RLock lock = redisson.getLock("lock:report:" + tenantId);
// wait up to 2s to acquire; no explicit lease => watchdog keeps extending it
if (lock.tryLock(2, TimeUnit.SECONDS)) {
    try {
        generateReport(tenantId);
    } finally {
        if (lock.isHeldByCurrentThread()) lock.unlock();
    }
}
```

The watchdog lowers the chance that the lock expires during long work. But a stop-the-world pause also stops the watchdog thread. So it does not remove the core problem.

## Why TTL locks break

```mermaid
sequenceDiagram
    participant C1 as Client 1
    participant L as Lock service
    participant C2 as Client 2
    participant DB as Storage
    C1->>L: acquire, gets token 33
    Note over C1: GC pause / CPU throttle 40s
    L-->>L: lease expires after 30s
    C2->>L: acquire, gets token 34
    C2->>DB: write with token 34, accepted
    C1->>DB: write with token 33, rejected (33 < 34)
```

Now remove the token check in the last step. Client 1 wakes up and believes it still holds the lock, because it never saw the expiry. Then it overwrites Client 2''s work. The causes of such pauses are quite ordinary:

- A full GC or a long safepoint (rare on ZGC/Shenandoah, but still possible).
- Kubernetes CPU throttling when a pod hits its CFS quota.
- Page faults on a node that swaps or is short on memory.
- A slow network write that sits in a TCP buffer and then arrives late.
- A VM live migration.

Checking "do I still hold the lock?" right before the write does not help. The pause can happen between the check and the write.

## Fencing tokens

The lock service returns a number that strictly goes up with every grant. The storage layer remembers the highest token it has seen for each resource. It refuses any lower token.

```sql
-- the protected resource enforces the fence
UPDATE invoice_batch
   SET status = ''GENERATED'', fence = :token, payload = :payload
 WHERE id = :id AND fence < :token;     -- 0 rows => stale holder, abort
```

So where do tokens come from?

| Lock service | Natural fencing token |
|---|---|
| ZooKeeper | The `zxid`, or the sequential znode number of the lock node |
| etcd | The key''s `mod_revision` / lease revision (goes up globally) |
| PostgreSQL | A sequence, or the row version you update |
| Redis single node | `INCR` on a counter key when you acquire (works, but is not durable across failover) |
| Redlock | None built in |

Fencing needs the **resource** to cooperate. Say the protected thing is a third-party API that cannot check tokens. Then pass an idempotency key instead, so a duplicate call has no extra effect.

## Redlock, briefly

Redlock takes the same key on N independent Redis masters (usually 5). It treats the lock as held if a majority granted it within a time budget. It survives the loss of a minority of nodes. There are known criticisms (the famous Kleppmann vs antirez debate):

- It still depends on **bounded clock drift and pause times**. It is a timing-based lease, not a consensus protocol.
- It does not produce fencing tokens.
- A Redis master that restarts without fsync can "forget" a lock it granted.

The practical take: Redlock is fine for efficiency locks that need higher availability. For correctness, use a consensus system plus fencing, or use the database.

## Alternatives that avoid a lock service

```java
// 1) Unique constraint as a lock: only one process can create the job run
try {
    jdbc.update("INSERT INTO job_run(job, period) VALUES (?, ?)", "monthly-invoices", "2026-12");
    runJob();
} catch (DuplicateKeyException e) {
    log.info("already running or done for this period");
}
```

```sql
-- 2) Work queue in the DB: many workers, no double processing, no blocking
SELECT id, payload FROM task
 WHERE status = ''READY''
 ORDER BY created_at
 LIMIT 50
 FOR UPDATE SKIP LOCKED;
```

```sql
-- 3) Session-level advisory lock in PostgreSQL (released when the connection dies)
SELECT pg_try_advisory_lock(hashtext(''rebuild-search-index''));
```

Advisory locks belong to the database session. So the way your connection pool behaves matters. With PgBouncer in transaction mode, session locks do not work. Use `pg_try_advisory_xact_lock` inside a transaction instead.

For scheduled jobs across replicas, **ShedLock** is the common Spring solution. It keeps one row per job with `lock_until`, `locked_at`, and `locked_by`. You add `@SchedulerLock(name = "x", lockAtMostFor = "PT10M", lockAtLeastFor = "PT30S")`. It is an efficiency lock, so make the job idempotent.

## Choosing

| Option | Correctness | Availability | Use when |
|---|---|---|---|
| DB unique constraint / conditional `UPDATE` | Strong (the resource enforces it) | Same as the DB | The protected resource is the DB, which is true most of the time |
| `SELECT ... FOR UPDATE SKIP LOCKED` | Strong | Same as the DB | Job and task queues in the DB |
| PostgreSQL advisory lock | Strong while the session lives | Same as the DB | Singleton maintenance tasks |
| Redis `SET NX PX` / Redisson | Weak (lease only) | High | Avoiding duplicate work, protecting against cache stampedes |
| Redlock | Weak, timing-based | Higher | Efficiency locks that need Redis HA |
| ZooKeeper / etcd + fencing | Strong with fencing | Quorum-based | Leader election, coordination across systems |
| Kubernetes Lease object | Lease, leader election | Same as the API server | Controllers, a single active replica |

## Production story

A payout service ran a nightly settlement job on three replicas. A Redis lock with a 60-second TTL guarded it. One night, a noisy node CPU-throttled one replica until it barely moved. Its job ran past the TTL. A second replica took the lock and started the same batch. Both sent payout files to the bank. About 1,800 merchants got double payouts, and it took a week to get the money back. The fix had three parts. First, a `settlement_run(period)` row with a unique constraint became the real guard. Second, a fencing `run_id` was stamped on every payout row (`WHERE run_id IS NULL OR run_id = :mine`). Third, the bank API calls got idempotency keys. The Redis lock stayed, but only to avoid wasted work.

## Common follow-ups

- **"How do you choose the TTL?"** Make it longer than the p99.9 of the critical section, plus a margin. Or make it short and use a renewal watchdog. Either way, the TTL is not a correctness mechanism.
- **"What about leader election?"** It has the same problem. A leader that was replaced may not know it. Use a consensus store, and fence writes with the leader''s term or epoch, like Raft does.
- **"Is `synchronized` enough with one replica?"** Only until you scale to two pods. Or until a rolling deploy runs old and new pods at the same time.
- **"Redis Cluster with replicas?"** Replication is async. A failover can lose a lock that was just acquired, so two clients can hold it.

## Pitfalls

- Releasing with a plain `DEL`. It deletes another client''s lock after your lease has expired.
- Using a lock for correctness without fencing or idempotency.
- Holding a distributed lock while you make slow remote calls with no timeout.
- Locks keyed too broadly (`lock:orders`), which force all traffic to go one at a time.
- Session advisory locks behind a PgBouncer that pools by transaction.
- Forgetting that `lockAtMostFor` in ShedLock must be longer than the job''s real worst-case duration.
' WHERE slug = 'ms-distributed-locks';
UPDATE interview_questions SET title = 'Explain Kafka delivery semantics, consumer groups and how you avoid duplicate processing.', spoken_answer = 'A topic is split into partitions. Ordering is guaranteed only inside one partition. So I choose the key carefully, for example the order id. Then all events for one order land in the same partition, in order. In a consumer group, each partition goes to exactly one consumer. So the partition count caps parallelism, and extra consumers sit idle. Delivery semantics come from when you commit the offset. If I commit before processing and then crash, the message is lost. That is at most once. If I process and then commit, a crash in between means the message comes again. That is at least once, and it is the normal choice. Exactly once exists inside Kafka. It uses the idempotent producer and transactions for consume, transform and produce between topics, and consumers read committed only. But as soon as I write to an external database or call an API, I am back to at least once. So the consumer must be idempotent. For example, I record processed event ids in the same database transaction, or I use natural upserts. On the producer side, I make sure acks is all and idempotence is on. I use replication factor three with min in sync replicas two. And I handle poison messages with limited retries and a dead letter topic, so one bad record does not block the partition.', content = '## TL;DR

Used in a sane way, Kafka gives you **at-least-once** delivery. It gives you **exactly-once** only for Kafka-to-Kafka pipelines that use transactions. And **nothing stops duplicates** at the edge where you write to your database or call downstream APIs. So the real-world contract looks like this: durable producer settings, consumers that process and then commit, **idempotent processing**, keyed partitions for ordering, and a dead-letter plan for poison pills.

## Under the hood

### Partitions and keys

- A topic is a set of append-only logs, called partitions. Each record has an **offset** inside its partition.
- Keyed records go to `murmur2(key) % numPartitions`. Same key means same partition, in order. Records with a null key are spread by the sticky partitioner. It fills a batch for one partition, then moves on.
- **Adding partitions changes the mapping** for existing keys. If you rely on per-key ordering, plan the partition count up front. Over-provision a bit, for example 12 to 48 for a busy topic.

### Replication and durability

- Each partition has a leader and followers. The **ISR** (in-sync replicas) are the followers that caught up within `replica.lag.time.max.ms` (30 s by default).
- With `acks=all`, the leader acknowledges only after all ISR members have the record. Use `min.insync.replicas=2` with `replication.factor=3`. Then a write needs at least two copies, and you can lose one broker without data loss or downtime.
- Since Kafka 3.0, producers default to `acks=all` and `enable.idempotence=true`. Kafka 4.0 runs only in KRaft mode (no ZooKeeper).

### Idempotent producer

The broker gives each producer an id. The producer numbers each batch per partition. Say an ack gets lost and the producer retries. The broker sees a duplicate sequence number and drops it. This removes duplicates **caused by producer retries**. With `max.in.flight.requests.per.connection <= 5`, it also keeps the order. But it does not deduplicate if your application calls `send()` twice.

### Consumer groups and rebalancing

```mermaid
flowchart LR
    subgraph T["Topic orders - 4 partitions"]
      P0[P0]
      P1[P1]
      P2[P2]
      P3[P3]
    end
    P0 --> C1["Consumer 1"]
    P1 --> C1
    P2 --> C2["Consumer 2"]
    P3 --> C3["Consumer 3"]
    C4["Consumer 4 idle"]
```

- The group coordinator gives each partition to exactly one member. If you have more consumers than partitions, some consumers sit idle.
- Rebalances happen when members join, leave, or miss deadlines. A member misses a deadline when it sends no heartbeat within `session.timeout.ms` (45 s default), or calls no `poll()` within `max.poll.interval.ms` (5 min default).
- The cooperative sticky assignor moves only the partitions that need to move. It does not revoke everything. Kafka 4.0 also makes the new consumer rebalance protocol generally available (KIP-848, `group.protocol=consumer`). It moves assignment logic to the broker and makes rebalances incremental by default.

## Delivery semantics

```mermaid
sequenceDiagram
    participant K as Kafka
    participant C as Consumer
    participant DB as Database
    K->>C: poll, records 100..149
    C->>DB: process 100..149
    Note over C: crash here
    Note over K: offset 100 still committed
    K->>C: after rebalance, records 100..149 again
    C->>DB: process again, duplicates unless idempotent
```

| Mode | How | Failure outcome |
|---|---|---|
| At most once | Commit the offset, then process | A crash after the commit loses records |
| **At least once** | Process, then commit | A crash before the commit processes records again |
| Exactly once (Kafka to Kafka) | Idempotent producer + transactions + `isolation.level=read_committed`, with offsets committed inside the transaction | Atomic: output records and consumed offsets commit together |
| "Effectively once" to a DB | At least once + an idempotent consumer | Duplicates arrive, but they have no effect |

### Exactly-once in Kafka Streams or consume-transform-produce

```java
producer.initTransactions();
while (running) {
    var records = consumer.poll(Duration.ofMillis(500));
    producer.beginTransaction();
    for (var r : records) {
        producer.send(new ProducerRecord<>("payments-enriched", r.key(), enrich(r.value())));
    }
    // consumed offsets become part of the same atomic transaction
    producer.sendOffsetsToTransaction(nextOffsets(records), consumer.groupMetadata());
    producer.commitTransaction();     // abortTransaction() on error
}
```

In Kafka Streams, this is just `processing.guarantee=exactly_once_v2`. The guarantee covers only Kafka state. A side effect inside `process()`, like sending an email, can still happen twice.

## Idempotent consumers in practice

Spring Kafka (Boot 3.x) turns off auto-commit by default. It commits after the listener returns (ack mode `BATCH`). Combine that with an inbox table, written in the same database transaction as the side effect:

```java
@KafkaListener(topics = "orders", groupId = "billing")
@Transactional                                      // DB transaction
public void onOrderPlaced(OrderPlaced event, @Header(KafkaHeaders.RECEIVED_KEY) String key) {
    // PRIMARY KEY (consumer, event_id) makes duplicates a no-op
    int inserted = jdbc.update("""
        INSERT INTO processed_event(consumer, event_id) VALUES (''billing'', ?)
        ON CONFLICT DO NOTHING""", event.eventId());
    if (inserted == 0) return;                      // already handled
    invoices.createFor(event);                      // business side effect in the same tx
}
// If the DB tx commits and the app dies before the offset commit,
// the redelivered record hits the inbox row and is skipped.
```

There are other ways too. You can use natural upserts (`INSERT ... ON CONFLICT (order_id) DO UPDATE ... WHERE version < EXCLUDED.version`). Or you can pass the event id as an idempotency key to a downstream API.

## Poison messages and retries

Some records always fail, for example because of a bad schema or a missing reference. With naive retry, such a record blocks its partition forever. Spring Kafka gives you options:

```java
@Bean
DefaultErrorHandler errorHandler(KafkaTemplate<Object, Object> template) {
    var recoverer = new DeadLetterPublishingRecoverer(template);   // publishes to <topic>-dlt
    var backoff = new ExponentialBackOffWithMaxRetries(3);
    backoff.setInitialInterval(500);
    backoff.setMultiplier(2.0);
    var handler = new DefaultErrorHandler(recoverer, backoff);
    handler.addNotRetryableExceptions(DeserializationException.class, ValidationException.class);
    return handler;
}
```

- **Blocking retries** (shown above) keep the order. But they stall the partition during the backoff.
- **Non-blocking retries** (`@RetryableTopic`) move the record to `orders-retry-0`, `-retry-1`, ..., and then `-dlt`. The main partition keeps flowing. You lose strict ordering for that key, so use it only when ordering does not matter for failures.
- Use `ErrorHandlingDeserializer`. Then a corrupt payload goes to the DLT, and the consumer does not crash in a loop.
- Monitor the DLT size, and have a replay tool ready.

## Configuration cheat sheet

| Setting | Recommended | Why |
|---|---|---|
| `acks` | `all` (default since 3.0) | Wait for the ISR |
| `enable.idempotence` | `true` (default since 3.0) | No duplicates from retries |
| `replication.factor` / `min.insync.replicas` | 3 / 2 | Survive the loss of one broker |
| `enable.auto.commit` | `false` (Spring default) | Commit after processing |
| `auto.offset.reset` | `earliest` for new groups that must not miss data | The default is `latest` |
| `max.poll.records` / `max.poll.interval.ms` | Size them so a batch finishes well within the interval | Avoid rebalance loops |
| `isolation.level` | `read_committed` if producers use transactions | Skip aborted records |

## Production story

A billing consumer sometimes took 6 to 8 minutes per batch when a downstream tax API slowed down. That went past `max.poll.interval.ms` (5 minutes). So the group kicked the consumer out and gave its partitions to another instance. That instance processed the same 500 records again, and it also stalled. The result was a rebalance storm, and customers got duplicate invoices. The fixes were `max.poll.records=50`, a 2-second timeout plus a circuit breaker on the tax API, an inbox table for idempotency, and an alert on consumer lag and rebalance rate. Duplicate invoices dropped to zero. In later slowdowns, lag recovered within minutes.

## Common follow-ups

- **"How do you get global ordering?"** Use one partition. That caps throughput at one consumer. Usually you only need per-entity ordering, so key by the entity id.
- **"How do you scale consumers past the partition count?"** Add partitions (this breaks the key mapping). Or process in parallel inside one consumer, keyed by entity (Confluent Parallel Consumer).
- **"What happens if a broker dies with `acks=1`?"** The leader acknowledged before the followers copied the record. If the leader dies, an unclean or even a normal failover can lose the record.
- **"How do you replay?"** Reset the group''s offsets (`kafka-consumer-groups --reset-offsets --to-datetime`). This is safe only because the consumers are idempotent.
- **"Schema evolution?"** Use Schema Registry with backward-compatible Avro or Protobuf. Add optional fields, and never reuse a field for a new meaning.

## Pitfalls

- Assuming exactly-once also covers your database writes.
- Committing offsets asynchronously before processing finishes (a manual `ack` in the wrong place).
- Doing slow I/O per record with no timeouts. This breaks the poll interval and causes rebalance storms.
- Sending keyless events for an entity whose ordering matters.
- Unlimited retries on a poison pill, which block a partition.
- `min.insync.replicas=1` with `acks=all`. It silently drops you to single-copy durability.
' WHERE slug = 'ms-kafka-delivery-semantics';
UPDATE interview_questions SET title = 'How do you make a distributed system observable? Logs, metrics, traces in practice.', spoken_answer = 'For me, observability means I can answer new questions about production without shipping new code. I use the three signals together. Metrics drive alerts and dashboards. Mainly these are the RED metrics per endpoint, so request rate, error rate and latency percentiles. I add saturation signals too, like connection pool usage, thread pools, JVM memory and Kafka consumer lag. In Spring Boot, that is Micrometer exposed to Prometheus. Distributed tracing with OpenTelemetry passes the W3C trace context over HTTP and Kafka headers. So for a slow request, I can see exactly which hop or query took the time. Logs are structured JSON, and they always carry the trace id and span id. So I can jump from a trace straight to the logs of that request. For alerts, I define SLOs on symptoms that users feel. For example, ninety nine point nine percent of checkout requests succeed in under five hundred milliseconds. I page on error budget burn rate, not on CPU, and that keeps alert fatigue down. Every page links to a runbook and a dashboard. I watch two practical things closely. First, metric cardinality, so I never put user ids or raw URLs in labels. Second, context propagation across async boundaries like executors and Kafka. That is where traces usually break.', content = '## TL;DR

**Monitoring** tells you *whether* something is wrong. It answers questions you already know. **Observability** lets you find out *why*. It answers new questions, because you can connect signals together. In practice, for a Java/Spring setup, it looks like this:

- **Metrics** (Micrometer → Prometheus) give you cheap, aggregated numbers you can alert on.
- **Traces** (OpenTelemetry, W3C `traceparent`) show where time and errors go across services.
- **Logs** (structured JSON with `traceId`/`spanId`) give you the detail of one event.
- **Profiles** (JFR, async-profiler, Pyroscope) show CPU and allocation hot spots.
- **SLOs + burn-rate alerts** make sure humans get paged only for pain that users can see.

The glue is **correlation**. The same trace id shows up in spans, log lines, and metric exemplars.

## The signals and what they cost

| Signal | Answers | Cost driver | Retention typical |
|---|---|---|---|
| Metrics | Is it broken? How much? What is the trend? | Number of time series (cardinality) | Months |
| Traces | Where is the latency or the error, across hops? | Span volume, so you sample | Days |
| Logs | What exactly happened in this request? | Bytes ingested | Days to weeks |
| Profiles | Which code burns CPU or allocates memory? | Continuous sampling overhead (low, about 1-2%) | Days |

## Metrics: what to measure

For request-driven services, use **RED**: Rate, Errors, Duration (a histogram, not an average). For resources, use **USE**: Utilization, Saturation, Errors. The golden signals combine both: latency, traffic, errors, saturation.

For a Spring Boot service, these series give you the most value:

- `http_server_requests_seconds` (by `uri` template, `method`, `status`, `outcome`)
- `hikaricp_connections_active`, `hikaricp_connections_pending` (pool saturation shows up here first)
- `jvm_gc_pause_seconds`, `jvm_memory_used_bytes`, `jvm_threads_live`
- `kafka_consumer_fetch_manager_records_lag_max`, or the lag metric from your exporter
- Business metrics: `orders_placed_total`, `payment_failures_total{reason}`

```java
@Component
@RequiredArgsConstructor
class CheckoutMetrics {
    private final MeterRegistry registry;

    void recordPayment(String provider, boolean ok, Duration took) {
        Timer.builder("payment.authorize")
             .tag("provider", provider)            // low cardinality: a handful of values
             .tag("outcome", ok ? "success" : "failure")
             .publishPercentileHistogram()         // server-side percentiles in Prometheus
             .register(registry)
             .record(took);
    }
}
```

**Cardinality** is the classic way the monitoring system itself goes down. The series count is the product of all label values. Put a `userId` label on a timer with 30 histogram buckets and 1 million users, and you get 30 million series. Keep labels bounded (status class, endpoint template, region). If you want to link to one example request, use **exemplars**. They attach a sample trace id to a histogram bucket.

## Traces: how propagation works

```mermaid
sequenceDiagram
    participant GW as API Gateway
    participant O as Order service
    participant K as Kafka
    participant P as Payment service
    GW->>O: HTTP, traceparent 00-abc...-01
    O->>O: span "POST /orders", child spans for JDBC
    O->>K: produce, traceparent copied into record headers
    K->>P: consume, new span linked to same trace abc
    P-->>P: span "authorize", HTTP client span to PSP
```

- The W3C `traceparent` header carries the trace id, the parent span id, and a sampling flag. Every hop creates child spans.
- Spring Boot 3 uses **Micrometer Tracing** with an OpenTelemetry bridge. `RestClient`, `WebClient`, `KafkaTemplate`, and JDBC (through datasource-micrometer or the agent) are instrumented. Another option is the **OpenTelemetry Java agent**. It instruments your app automatically, with no code changes.
- The default sampling in Boot is 10% (`management.tracing.sampling.probability=0.1`). For production, use **tail-based sampling** in the OpenTelemetry Collector. It keeps 100% of errors and slow traces, plus a small percentage of the rest.

```yaml
management:
  tracing:
    sampling:
      probability: 1.0          # head sampling at the app; tail sampling in the collector
  otlp:
    tracing:
      endpoint: http://otel-collector:4318/v1/traces
  observations:
    key-values:
      service.team: checkout
```

```java
@Observed(name = "pricing.quote", contextualName = "quote-price")   // timer + span in one
public Quote quote(Cart cart) { ... }
```

**Where context gets lost:** custom `ExecutorService`s (wrap them with `ContextExecutorService` or use `ContextSnapshot`), `CompletableFuture.supplyAsync` without an executor, reactive chains without context propagation turned on, hand-written Kafka consumers, and batch jobs. Virtual threads carry context fine when the executor is context-aware.

## Logs: structured and correlated

```json
{"@timestamp":"2026-12-13T10:15:02.114Z","level":"ERROR","service":"payment",
 "traceId":"4bf92f3577b34da6a3ce929d0e0e4736","spanId":"00f067aa0ba902b7",
 "message":"PSP authorization failed","orderId":"o-8812","pspCode":"do_not_honor"}
```

- Spring Boot 3.4+ has structured logging built in (`logging.structured.format.console=ecs` or `logstash`). Older versions use the logstash-logback-encoder. Micrometer Tracing puts trace ids in the MDC for you.
- Log events, not chatter. Write one line per meaningful state change or failure, with ids as fields.
- Never log secrets, tokens, full card numbers, or personal data you do not need. Mask them in the encoder.
- Sample or rate-limit noisy debug logs. Logs are usually the biggest part of your observability bill.

## SLOs and alerting

An **SLI** is the ratio of good events to all events. For example: "checkout requests that return non-5xx within 500 ms". An **SLO** sets a target over a window, for example 99.9% over 30 days. The **error budget** is what is left over. 0.1% of 30 days is about 43 minutes of full outage, or the same amount of bad requests.

**Burn rate** is how fast you spend the budget compared to the plan. Here is a common multi-window scheme:

| Severity | Burn rate | Long window | Short window | Budget consumed |
|---|---|---|---|---|
| Page | 14.4x | 1 h | 5 min | ~2% in one hour |
| Page | 6x | 6 h | 30 min | ~5% in six hours |
| Ticket | 1x | 3 days | 6 h | ~10% in three days |

The short window lets the alert reset quickly once the problem is fixed. Alert on symptoms (users failing), not on causes (CPU at 80%). This is the single biggest cure for alert fatigue. Cause-level metrics belong on dashboards that you use during an investigation.

## Putting it together: an investigation

1. A page fires: "checkout SLO burn rate 14x".
2. The dashboard shows p99 of `POST /checkout` went up from 300 ms to 4 s. The errors are timeouts.
3. An exemplar on the slow bucket opens a trace. It shows 3.8 s spent waiting for a `hikaricp` connection in the Inventory service.
4. The Inventory dashboard shows `hikaricp_connections_pending` is high. One query''s span duration jumped after a deploy.
5. Logs filtered by that trace id show a warning about the new query plan. You roll back.

Your mean time to resolution depends on how few clicks steps 2 to 5 take.

## Production story

A team had 400 alerts, mostly on CPU, memory, and single pod restarts. The on-call engineer got paged about 30 times a week. Even so, customers still reported outages first. The team replaced those alerts with eight SLO burn-rate alerts that covered the main user journeys. They moved resource alerts to tickets. They made the trace id required in all logs, and they turned on tail sampling to keep every error trace. Pages dropped to about three a week. The median time to find the failing component went from around 40 minutes to under 10. Why? Every page linked to a dashboard and an example trace.

## Common follow-ups

- **"Averages or percentiles?"** Percentiles from histograms. You cannot average percentiles across pods. Instead, add up the histogram buckets and compute the quantile after that.
- **"Push or pull metrics?"** Prometheus pulls `/actuator/prometheus`. Short-lived jobs push through OTLP or Pushgateway. With OpenTelemetry, pushing OTLP to a collector is more and more common.
- **"How do you trace through Kafka?"** Put `traceparent` into the record headers when you produce, and read it when you consume. Spring Kafka does this when observation is on (`spring.kafka.template.observation-enabled=true`, and the same setting for the listener).
- **"What is the overhead?"** Metrics cost almost nothing. Tracing adds microseconds per span, plus the export cost, and sampling controls that. JFR in continuous mode uses around 1% CPU.
- **"Logs vs events?"** Wide structured events (one rich record per request) can replace many log lines. They support high-cardinality queries in tools that are built for it.

## Pitfalls

- High-cardinality metric labels (user id, a raw path with ids, an exception message).
- Alerting on causes instead of symptoms, and alerts with no runbooks.
- Broken trace propagation across thread pools and message brokers.
- Logs with no correlation ids, or unstructured logs that need regex to query.
- Keeping 100% of traces at scale with no sampling plan, and then turning tracing off because of the cost.
- Health checks that call downstream dependencies. Then one slow dependency restarts every pod.
' WHERE slug = 'ms-observability';
UPDATE interview_questions SET title = 'What problem does the Transactional Outbox pattern solve, and how do you implement it?', spoken_answer = 'It solves the dual write problem. A service needs to update its database and publish an event. If it does those as two separate steps, one can succeed while the other fails. Either the order is saved but the OrderPlaced event is lost, so downstream services never hear about it. Or the event goes out for a transaction that later rolled back. There is no transaction that covers both PostgreSQL and Kafka. So the fix is to stop writing to two systems. In the same local transaction as the business change, I insert a row into an outbox table that describes the event. Either both commit, or neither does. A separate relay then publishes outbox rows to Kafka. It can be a poller that selects unpublished rows with for update skip locked. Or better, it can be change data capture with Debezium reading the write ahead log. That gives low latency and no polling load. Delivery is at least once, because the relay can crash after publishing but before marking the row. So consumers must be idempotent. Usually they keep an inbox table of processed event ids, written in the same transaction as their side effect. I keep events ordered per aggregate by using the aggregate id as the partition key. And I clean up old outbox rows, so the table stays small.', content = '## TL;DR

The outbox turns "write to the DB **and** publish to the broker" into just "write to the DB". That single write is atomic. A relay process then moves committed outbox rows to the broker **at least once**. Consumers remove duplicates. What you get: no lost events, no phantom events for rolled-back transactions, ordering per aggregate, and no distributed transaction.

## The dual-write problem

```java
@Transactional
public void place(Order order) {
    orders.save(order);
    kafka.send("orders", order.id(), new OrderPlaced(order));  // inside the tx, but Kafka is not part of it
}
```

No matter how you order these two operations, something can go wrong:

| Sequence | Failure | Result |
|---|---|---|
| Send inside the tx, then commit | The commit fails (constraint, deadlock, node crash) | An event is published for an order that does not exist |
| Commit, then send | The broker is down, the app crashes, or the send times out | The order exists, but nobody downstream knows |
| `@TransactionalEventListener(AFTER_COMMIT)` then send | The app crashes after the commit | Same as above, the event is lost |

Retrying the send in memory does not help. The JVM can die at any moment. And the fact "this event still needs sending" lived only in memory.

## How the outbox works

```mermaid
flowchart LR
    A["Order service<br/>BEGIN<br/>INSERT orders<br/>INSERT outbox<br/>COMMIT"] --> DB[("PostgreSQL<br/>WAL")]
    DB --> R["Relay<br/>Debezium or poller"]
    R --> K["Kafka topic order.events<br/>key = aggregate_id"]
    K --> C1["Billing<br/>inbox dedupe"]
    K --> C2["Shipping<br/>inbox dedupe"]
```

### Schema

```sql
CREATE TABLE outbox (
  id              UUID PRIMARY KEY,              -- also the event id consumers dedupe on
  aggregate_type  TEXT        NOT NULL,          -- routes to topic, e.g. "Order"
  aggregate_id    TEXT        NOT NULL,          -- Kafka key, preserves per-aggregate order
  type            TEXT        NOT NULL,          -- "OrderPlaced"
  payload         JSONB       NOT NULL,
  headers         JSONB,                         -- traceparent, schema version
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  published_at    TIMESTAMPTZ                    -- only used by the polling relay
);
CREATE INDEX outbox_unpublished ON outbox (created_at) WHERE published_at IS NULL;
```

### Writing (Spring Boot 3)

```java
@Service
@RequiredArgsConstructor
class OrderService {
    private final OrderRepository orders;
    private final OutboxRepository outbox;
    private final ObjectMapper json;

    @Transactional
    public Order place(PlaceOrder cmd) {
        Order order = orders.save(Order.from(cmd));
        var event = new OrderPlaced(order.id(), order.customerId(), order.totalCents(), Instant.now());
        outbox.save(new OutboxEvent(
                UUID.randomUUID(), "Order", order.id().toString(),
                "OrderPlaced", json.valueToTree(event), currentTraceHeaders()));
        return order;                         // both rows commit or neither does
    }
}
```

The event is a **public contract**. It is not your JPA entity turned into JSON. Give it a version, and keep it backward compatible.

## Relay option 1: polling publisher

```java
@Scheduled(fixedDelay = 200)
@Transactional
public void publishBatch() {
    List<OutboxEvent> batch = jdbc.query("""
        SELECT * FROM outbox
         WHERE published_at IS NULL
         ORDER BY created_at
         LIMIT 100
         FOR UPDATE SKIP LOCKED""", mapper);   // several relay instances can run safely
    for (OutboxEvent e : batch) {
        kafka.send(topicFor(e), e.aggregateId(), e.toRecordValue()).get(5, TimeUnit.SECONDS);
        // crash here => row stays unpublished => resent later => duplicate, by design
    }
    jdbc.batchUpdate("UPDATE outbox SET published_at = now() WHERE id = ?", ids(batch));
}
```

Some caveats:

- **Ordering with concurrent writers.** `created_at` order is not commit order. A transaction that started earlier can commit later. With `SKIP LOCKED` and several relays, two events for the same aggregate could go out of order. You can fix this in a few ways. Split relays by `hash(aggregate_id)`. Or run a single active relay (a leader). Or have consumers check aggregate versions.
- **Load.** Polling every 200 ms is fine for hundreds of events per second. Above that, CDC scales better.
- **Cleanup.** Delete published rows, or drop old partitions (for example, daily partitions dropped after 7 days). A bloated outbox full of dead tuples slows down the polling query.

## Relay option 2: CDC with Debezium

Debezium''s PostgreSQL connector reads the **logical replication stream**. It uses a replication slot and the `pgoutput` plugin. It turns each committed `INSERT` into the outbox into a Kafka record. The **Outbox Event Router** SMT routes by `aggregate_type`. It uses `aggregate_id` as the key and `id` as an event id header.

The advantages: events go out in **commit order**, latency is in the tens of milliseconds, and there are no polling queries. The relay can even delete rows right after the insert. Debezium still sees the insert in the WAL, so the table stays empty.

The costs and gotchas:

- You have to run Kafka Connect (or Debezium Server).
- If the connector stalls, the **replication slot** stops moving forward. PostgreSQL then keeps WAL until the disk fills. Alert on slot lag (`pg_replication_slots`), and set `max_slot_wal_keep_size`.
- A failover of the primary needs slot handling. PostgreSQL 17 adds logical slot failover support, but check your managed service.

| | Polling publisher | CDC (Debezium) |
|---|---|---|
| Latency | The poll interval (100 ms to seconds) | Tens of ms |
| Ordering | Needs care with concurrent writers | Commit order |
| DB load | Repeated queries + updates | Reads the WAL, minimal |
| Infra | Nothing extra | Kafka Connect, a replication slot |
| Throughput | Moderate | High |
| Failure mode | A backlog in the table | WAL retention keeps growing |

## Consumer side: idempotency (the inbox)

The relay is at least once by nature. Kafka consumers are at least once too. So you do this:

```java
@KafkaListener(topics = "order.events", groupId = "billing")
@Transactional
public void on(ConsumerRecord<String, String> rec) {
    UUID eventId = UUID.fromString(header(rec, "id"));
    int fresh = jdbc.update(
        "INSERT INTO inbox(consumer, event_id) VALUES (''billing'', ?) ON CONFLICT DO NOTHING", eventId);
    if (fresh == 0) return;            // duplicate
    billing.handle(parse(rec.value()));// side effect in the same DB tx as the inbox insert
}
```

What if the side effect lives in another system, like an email or a payment API? Then pass the event id to that system as the **idempotency key**.

## Production story

On a marketplace, sellers complained that new listings sometimes never showed up in search. The listing service committed to PostgreSQL and then called `kafkaTemplate.send()` without waiting. During broker maintenance and pod evictions, those sends got dropped. About 0.05% of listings were missing, a few hundred a day. The team added an outbox with Debezium and the Outbox Event Router, keyed by listing id. They also added an inbox in the search indexer. Missing listings dropped to zero. A one-time backfill sent events again for all listings changed in the last 30 days. That was safe only because the indexer was idempotent. The first week also taught a lesson. A paused connector grew the WAL by 80 GB over a weekend, so the team added slot lag alerts.

## Common follow-ups

- **"Why not Kafka transactions?"** They are atomic across Kafka partitions. They are not atomic across PostgreSQL and Kafka.
- **"Why not `@TransactionalEventListener`?"** It is fine for side effects inside the same process. But the event lives in memory, and it is lost if the process dies after the commit. Spring Modulith''s event publication registry stores it, which is basically an outbox.
- **"Event sourcing?"** If the event store is the source of truth, publishing from it also removes the dual write. The outbox is the lighter option for services that store state.
- **"What goes in the payload?"** Enough for consumers to act without calling you back (event-carried state transfer). But leave out internal fields you will want to change.
- **"How do you handle schema changes?"** Version the event type, use a schema registry, and keep changes additive.

## Pitfalls

- Serializing JPA entities as events. This leaks internal structure and causes lazy-loading issues.
- Several polling relays without splitting by aggregate, which reorders events.
- Never cleaning the outbox table.
- Forgetting consumer idempotency because "we use an outbox".
- Ignoring replication slot lag with Debezium until the disk fills.
- Publishing to Kafka from inside the transaction "as well, just to be fast". That brings phantom events back.
' WHERE slug = 'ms-outbox-pattern';
UPDATE interview_questions SET title = 'How do you keep a microservice resilient when a downstream dependency is slow or failing?', spoken_answer = 'The first rule is a timeout on every remote call, both connect and read. A slow dependency is worse than a dead one. A dead one fails fast. A slow one holds threads and connections until my own service runs out, and then the failure spreads upstream. I size timeouts from the dependency''s latency percentiles and my own latency budget. Then come retries. I retry only idempotent operations, or calls with an idempotency key. I use exponential backoff and jitter, two or three attempts at most, and only at one layer of the call chain. Otherwise retries multiply and turn a small blip into an outage. A circuit breaker watches the failure rate and the slow call rate. Above a threshold, it opens and fails fast. Then, in the half open state, it lets a few trial calls through to see if the dependency recovered. Bulkheads give each dependency its own semaphore or pool, so one bad dependency cannot eat all my capacity. And I add fallbacks, like cached data, a default, or turning off a feature that is not critical. In Spring, I use Resilience4j for this. I also protect myself with rate limiting and load shedding. I monitor breaker state and latency percentiles. And I verify the whole setup with fault injection in staging, because resilience config that nobody tested is usually wrong.', content = '## TL;DR

Resilience is about **limiting the blast radius** when someone else fails. Here is the toolkit, in order:

1. **Timeouts** everywhere. They limit how long you wait.
2. **Retries** with backoff + jitter, for idempotent calls only, at one layer only. They help you recover from short, transient faults.
3. **Circuit breaker**. It stops you from hammering a sick dependency, so you fail fast.
4. **Bulkhead**. It isolates resources per dependency.
5. **Fallback / graceful degradation**. A partial answer is better than no answer.
6. **Rate limiting and load shedding**. They protect you when you are overloaded.

Then **observe** it, and **test** it with fault injection.

## Why slow is worse than down

Take a Tomcat service with 200 worker threads at 1,000 RPS. A request normally takes 50 ms, so about 50 threads are busy. (Little''s law: concurrency = throughput × latency.) Now a downstream call takes 30 s instead of 20 ms, and there is no timeout. You would need 1,000 × 30 = 30,000 concurrent threads. The pool runs out in a fraction of a second. Every request queues, even ones that never touch that dependency. Health checks fail, Kubernetes restarts pods, and the failure spreads to callers.

```mermaid
flowchart LR
    U[Users] --> A["Service A<br/>threads exhausted"]
    A --> B["Service B<br/>healthy"]
    A --> C["Service C<br/>slow, 30s"]
    G[Gateway] --> A
    style C fill:#f99
    style A fill:#fc9
```

Virtual threads (Java 21) remove the thread limit. But they do not remove the problem. Now you pile up connections, memory, and in-flight work instead. You still must have timeouts.

## Timeouts

- **Connect timeout**: keep it small (around 1 s inside a data center).
- **Read / response timeout**: base it on the dependency''s p99 or p99.9 plus a margin. Your own SLO also limits it. Say your endpoint must answer within 800 ms and calls two services one after the other. Then they cannot each get 1 s.
- **Deadline propagation**: pass the remaining budget downstream. gRPC does this natively. With HTTP, use a header. Then deep services stop working on requests the user has already given up on.
- Do not forget pool acquisition timeouts. HikariCP `connectionTimeout` defaults to 30 s. That is far too long for an online request path.

```java
@Bean
RestClient pricingClient(RestClient.Builder builder) {
    var http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(1)).build();
    var factory = new JdkClientHttpRequestFactory(http);
    factory.setReadTimeout(Duration.ofMillis(400));         // p99 of pricing is ~250 ms
    return builder.baseUrl("http://pricing").requestFactory(factory).build();
}
```

## Retries

- Retry only **transient** errors: connect failures, 503, 429 (respect `Retry-After`), and some timeouts. Never retry 400 or 422.
- Retry only **idempotent** operations, or calls with an idempotency key that the server uses to remove duplicates.
- Use **exponential backoff + jitter** (for example 100 ms, 200 ms, 400 ms, each randomized). This avoids retry waves that all hit at the same moment.
- Watch out for **retry amplification**. If 3 layers each make 3 attempts, one user request can turn into 27 calls against a service that is already failing. Retry at one layer only (usually closest to the failure, or at the edge). Or use a **retry budget**, which limits retries to, say, 10% of requests.

## Circuit breaker

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open: failure or slow-call rate above threshold
    Open --> HalfOpen: wait duration elapsed
    HalfOpen --> Closed: trial calls succeed
    HalfOpen --> Open: trial calls fail
```

Resilience4j looks at a sliding window (count-based or time-based). Its defaults are cautious for many services (a window of 100 calls, a 50% failure threshold, 60 s open). So tune them yourself. **Slow calls count too.** With `slowCallDurationThreshold`, the breaker can open on latency, not just on errors. That is exactly the "slow is worse than down" case.

```yaml
resilience4j:
  circuitbreaker:
    instances:
      pricing:
        sliding-window-type: COUNT_BASED
        sliding-window-size: 50
        minimum-number-of-calls: 20
        failure-rate-threshold: 50
        slow-call-duration-threshold: 300ms
        slow-call-rate-threshold: 60
        wait-duration-in-open-state: 20s
        permitted-number-of-calls-in-half-open-state: 5
        ignore-exceptions: [com.shop.pricing.InvalidSkuException]   # business errors are not failures
  retry:
    instances:
      pricing:
        max-attempts: 3
        wait-duration: 100ms
        enable-exponential-backoff: true
        exponential-backoff-multiplier: 2
        enable-randomized-wait: true
        retry-exceptions: [java.io.IOException, org.springframework.web.client.ResourceAccessException]
  bulkhead:
    instances:
      pricing:
        max-concurrent-calls: 40
        max-wait-duration: 0
```

```java
@Service
class PriceService {
    // Resilience4j aspect order by default: Retry( CircuitBreaker( RateLimiter( TimeLimiter( Bulkhead(call) ))))
    @Retry(name = "pricing")
    @CircuitBreaker(name = "pricing", fallbackMethod = "cachedPrice")
    @Bulkhead(name = "pricing")
    public Price price(String sku) {
        return pricingClient.get().uri("/prices/{sku}", sku).retrieve().body(Price.class);
    }

    // Fallback signature: same params + Throwable. Called on failure or when the breaker is open.
    private Price cachedPrice(String sku, Throwable t) {
        return priceCache.get(sku).map(Price::markStale).orElseThrow(() -> new PriceUnavailable(sku, t));
    }
}
```

Look at the default order. Retry wraps CircuitBreaker. So you should exclude the open breaker''s `CallNotPermittedException` from retries. Otherwise you retry a call that cannot happen.

## Bulkheads, fallbacks, shedding

| Pattern | Mechanism | Example config |
|---|---|---|
| Semaphore bulkhead | Max concurrent calls per dependency | 40 for pricing, 10 for recommendations |
| Thread-pool bulkhead | A dedicated pool + queue | A legacy blocking client you cannot time out well |
| Fallback | Cache, default, or a degraded feature | A stale price with a badge, or hide recommendations |
| Rate limiter | Cap the outbound or inbound rate | 100 req/s to a partner API that has a quota |
| Load shedding | Reject early when saturated | 503 when in-flight > N or queue time > budget |
| Async / queue | Decouple and buffer | Send emails through a queue instead of inline |

Fallbacks must be **cheap and safe**. A fallback that calls another remote service under load just moves the problem. And some operations have no safe fallback, like charging a card. In that case, fail clearly.

## Production story

A product page combined price, stock, reviews, and recommendations. The recommendation service had a GC problem and started answering in 8 to 15 s. The product service used a shared `RestTemplate` with no read timeout, and a shared Tomcat pool of 200 threads. Within two minutes, all threads were waiting on recommendations. The whole product page returned 503, checkout links included. After the incident, the team added a 300 ms read timeout on recommendations, a semaphore bulkhead of 20, a circuit breaker with slow-call detection, and a fallback of "no recommendations section". Then they ran the same fault again as a chaos experiment (Toxiproxy adding 10 s of latency). The product page p99 went up by only 300 ms, and the breaker opened within seconds.

## Common follow-ups

- **"How do you pick the timeout?"** From the dependency''s measured latency distribution and your own latency budget. Revisit it when either one changes. Measure, do not guess.
- **"Circuit breaker per instance or per service?"** The norm is one per dependency, per calling instance. A service mesh (Istio outlier detection) can also remove single bad upstream pods.
- **"Client-side or mesh resilience?"** A mesh gives you the same timeouts and retries everywhere, without code. App-level code gives you fallbacks and decisions that know the business. Do not configure retries in both.
- **"What about the caller''s retries hitting you?"** Return 429 or 503 with `Retry-After`. Shed load early. Keep health checks independent of dependencies.
- **"How do you test it?"** Use Toxiproxy or WireMock fault injection in integration tests, chaos experiments in staging, and game days.

## Pitfalls

- No timeout, or default timeouts (infinite in some clients, 30 s pool waits).
- Retrying non-idempotent POSTs without idempotency keys.
- Retries at every layer, which multiply load during an outage.
- Counting business exceptions (404, validation) as breaker failures.
- Fallbacks that hide data correctness problems, like stale stock shown as available.
- Liveness probes that call dependencies. They turn a downstream outage into a restart storm.
- Configs copied from a blog and never tested with fault injection.
' WHERE slug = 'ms-resilience-patterns';
UPDATE interview_questions SET title = 'Orchestration vs choreography sagas — how do you choose?', spoken_answer = 'A saga is a sequence of local transactions, each one inside one service. Every step that might need undoing has a compensating action. We use it instead of a distributed two phase commit. There are two ways to coordinate it. In choreography, there is no coordinator. Each service listens for events and reacts. So the order service emits OrderCreated, inventory reserves stock and emits StockReserved, payment reacts to that, and so on. It is loosely coupled, and it is great for simple flows with two or three steps. But as the flow grows, the logic spreads across services. Nobody can see the whole process, and you risk cyclic event dependencies. In orchestration, a central orchestrator sends commands to each service and decides the next step. It can be a persisted state machine, or a workflow engine like Temporal or Camunda. It also handles timeouts, retries and compensation. I use orchestration for core multi step flows like checkout or onboarding, where visibility, timeouts and auditing matter. I use choreography for loosely related side effects, like notifications, analytics or search indexing. Either way, the rules are the same. Every step must be idempotent. Commands and events go through an outbox. Compensations are designed up front, and they are semantic, like a refund instead of a delete. And because sagas have no isolation, I use explicit pending states, so other flows do not act on half finished work.', content = '## TL;DR

Both styles build the same idea: **local transactions + compensations + reliable messaging**. The difference is **where the process logic lives**.

- **Choreography**: the logic is spread across event handlers. Low coupling, but low visibility. It is good for short flows and fan-out side effects.
- **Orchestration**: the logic lives in one component with stored state. It is explicit, testable, and easy to observe. It is good for long, branching, business-critical flows.

A practical system uses both. An orchestrated core process publishes domain events, and other services consume them in a choreographed way.

## Saga fundamentals

A saga `T1, T2, ..., Tn` has compensations `C1 ... Cn-1`. Steps come in three kinds:

| Step kind | Meaning | Example |
|---|---|---|
| Compensatable | Can be undone in a business sense | Reserve stock (release it), authorize a card (void it) |
| Pivot | The point of no return. If it succeeds, the saga must complete | Capture the payment, ship the parcel |
| Retriable | Comes after the pivot. It must succeed in the end, so you retry until it does | Send a confirmation, award loyalty points |

Order the steps so that risky, compensatable work happens **before** the pivot.

Sagas have no **isolation**. Other transactions can see the in-between state. Here is how you push back:

- **Semantic lock**: a status like `PENDING_PAYMENT` that other flows respect.
- **Commutative updates**: design operations so the order does not matter (increment/decrement).
- **Re-read value / version check**: check again before you act on data that might have changed.
- **Pessimistic view**: reorder steps to reduce the effect of dirty reads (do the reservation before you show "available").

## Choreography

```mermaid
sequenceDiagram
    participant O as Order
    participant I as Inventory
    participant P as Payment
    participant S as Shipping
    O->>I: event OrderCreated
    I->>P: event StockReserved
    P->>S: event PaymentAuthorized
    S->>O: event ShipmentScheduled
    Note over P: on failure emits PaymentFailed
    P-->>I: event PaymentFailed, release stock
    P-->>O: event PaymentFailed, cancel order
```

The strengths: there is no central component, and each service is autonomous. You can easily add a new listener (for example, analytics) without touching anyone else.

The weaknesses show up at around 4 to 5 steps:

- **No single place describes the process.** To answer "why is order 812 stuck?", you match events across the logs of several services.
- **Hidden coupling.** Payment must know that `StockReserved` means "now charge". If you rename or reorder steps, several teams must change things together.
- **Timeouts are awkward.** Who notices that `PaymentAuthorized` never arrived? Each service needs its own timers.
- **Cyclic dependencies** between the events of different services make changes risky.

## Orchestration

```mermaid
stateDiagram-v2
    [*] --> ReservingStock
    ReservingStock --> AuthorizingPayment: StockReserved
    ReservingStock --> Cancelled: OutOfStock
    AuthorizingPayment --> Confirmed: PaymentAuthorized
    AuthorizingPayment --> ReleasingStock: PaymentFailed or timeout
    ReleasingStock --> Cancelled: StockReleased
    Confirmed --> [*]
    Cancelled --> [*]
```

The orchestrator stores state for each saga instance. It sends commands (through an outbox) and receives replies. It also owns timeouts and compensation. Your options:

| Implementation | Fit |
|---|---|
| A hand-written state machine in a DB table | Few flows, and the team wants no new infra |
| Spring State Machine | State handling inside the process. Persistence is your job |
| Temporal | Durable execution. You write the flow as code. The engine stores every step and replays it after a failure |
| Camunda 8 / Zeebe | BPMN models, processes the business can see, human tasks |
| AWS Step Functions | Serverless, with native AWS integrations |

### Temporal-style orchestration in Java

```java
@WorkflowInterface
public interface CheckoutWorkflow {
    @WorkflowMethod
    OrderResult checkout(CheckoutRequest req);
}

public class CheckoutWorkflowImpl implements CheckoutWorkflow {
    private final InventoryActivities inventory = Workflow.newActivityStub(InventoryActivities.class,
        ActivityOptions.newBuilder()
            .setStartToCloseTimeout(Duration.ofSeconds(10))
            .setRetryOptions(RetryOptions.newBuilder().setMaximumAttempts(5).build())
            .build());
    private final PaymentActivities payment = Workflow.newActivityStub(PaymentActivities.class,
        ActivityOptions.newBuilder().setStartToCloseTimeout(Duration.ofSeconds(30)).build());

    @Override
    public OrderResult checkout(CheckoutRequest req) {
        Saga saga = new Saga(new Saga.Options.Builder().setParallelCompensation(false).build());
        try {
            String reservationId = inventory.reserve(req.orderId(), req.items());
            saga.addCompensation(inventory::release, reservationId);

            String authId = payment.authorize(req.orderId(), req.amount(), req.idempotencyKey());
            saga.addCompensation(payment::voidAuthorization, authId);

            payment.capture(authId);           // pivot: after this we only move forward
            return OrderResult.confirmed(req.orderId());
        } catch (ActivityFailure e) {
            saga.compensate();                 // runs compensations in reverse order
            return OrderResult.cancelled(req.orderId(), e.getMessage());
        }
    }
}
```

The workflow code looks synchronous. But Temporal stores each finished activity in an event history. If the worker crashes, another worker replays the history and continues exactly where it stopped. So workflow code must be **deterministic**. Do not use `Instant.now()`, `Random`, or direct I/O. Use `Workflow.currentTimeMillis()`, `Workflow.sleep()`, and activities instead.

## How to choose

| Criterion | Choreography | Orchestration |
|---|---|---|
| Number of steps | 2 to 4 | 4+ or branching |
| Visibility / audit | Needs tracing and event correlation | State per instance, which you can query |
| Timeouts and deadlines | Each service handles its own | Central and easy |
| Coupling | Services couple to each other''s events | The orchestrator couples to the participants'' APIs |
| Cost of reordering steps | High, many services change | Low, one place changes |
| Risk of a central bottleneck | None | The orchestrator must be HA and scalable |
| Team topology | Independent teams, loose flows | One team owns the business process |
| Typical use | Notifications, search indexing, analytics | Checkout, onboarding, loan approval, provisioning |

A rule of thumb: **if the business can draw the process on a whiteboard and asks "where is my order in it?", orchestrate it.**

## Production story

An insurance onboarding flow started out choreographed. The Application, KYC, Underwriting, Policy, and Billing services reacted to each other''s events. After a year, it had 11 event types, two retry loops, and no owner. A support question like "why has this customer been pending for six days?" cost an engineer an hour of log searching. Usually the answer was an event between KYC and Underwriting that got lost or was never sent. The team moved the core into a Temporal workflow, owned by the Onboarding team. It had explicit timers, like "if KYC has not answered in 48 hours, escalate to manual review". They kept choreography for welcome emails and CRM sync. They also showed the workflow status in the support tool. Stuck applications became visible in a dashboard. The median time to resolve onboarding support tickets dropped from hours to minutes.

## Common follow-ups

- **"Is the orchestrator a single point of failure?"** It has state, but that state is stored. Run several instances. The engine itself (Temporal, Camunda) is also clustered.
- **"Doesn''t orchestration create a god service?"** Only if business logic leaks into it. The orchestrator decides the *sequence*. The participants own the *rules and data*.
- **"How do participants stay idempotent?"** Every command carries a saga or step id. Participants record the ids they handled, so the orchestrator can retry safely.
- **"How do you version long-running sagas?"** Let old instances run on the old definition. Temporal has workflow versioning (`Workflow.getVersion`). BPMN engines version their process definitions.
- **"What if a compensation fails?"** Retry with backoff. If it still cannot succeed, move it to a manual-intervention state and send an alert.

## Pitfalls

- Using choreography for a long, critical flow, and then rebuilding the process from logs during every incident.
- Orchestrators that send commands directly instead of through an outbox. They lose commands when they crash.
- Compensations added as an afterthought, or modeled as deletes.
- Non-deterministic workflow code in Temporal (system time, random UUIDs) that breaks replay.
- No timeouts on steps, so sagas wait forever for a reply that will never come.
- Ignoring the isolation gap and letting other processes act on `PENDING` data.
' WHERE slug = 'ms-saga-pattern';
UPDATE interview_questions SET title = 'How do you scale a microservice system? Discuss the trade-offs.', spoken_answer = 'First, I find the real bottleneck with metrics and a load test. If I scale the wrong tier, the problem just moves somewhere else. For the application tier, I keep services stateless. Sessions and state live in Redis or the database. Then I can scale horizontally behind a load balancer, and autoscale on CPU, request rate or queue depth. The data tier is usually the real limit. So I work through the cheaper levers first. I fix slow queries and indexes. Then I look at connection pooling, caching of hot reads, and read replicas. Only then do I partition or shard, by a key like tenant or customer id. Async processing through Kafka or a queue smooths out spikes, and workers can scale on lag. Every lever has a cost. Caches and replicas bring stale data. Sharding makes cross shard queries, joins and transactions hard, and rebalancing is painful. Async adds eventual consistency and more operations work. And more pods means more database connections. So before I scale out, I multiply replicas by pool size. I also take vertical scaling seriously, because a bigger database instance is often far cheaper than a sharding project. And I always measure before and after, with numbers like requests per second per pod and p99 latency.', content = '## TL;DR

Scaling is **bottleneck management**. You measure, find the constraint, use the cheapest lever that relieves it, and measure again. Stateless compute scales almost for free. **State** (databases, caches, ordering guarantees) is where the hard trade-offs live. A senior answer quotes numbers. It names the downstream cost of each lever (connections, staleness, consistency, ops). And it knows when to stop and just buy a bigger box.

## Step 0: find the bottleneck

Use Little''s law and the USE method:

- **Little''s law**: concurrency = throughput × latency. At 2,000 RPS and 100 ms average latency, about 200 requests are in flight. If each one needs a DB connection for 20 ms, you need about 40 busy connections on average, and more at peaks.
- **USE** per resource: Utilization, Saturation (queueing), Errors. The bottleneck is the saturated resource with a growing queue. Examples: Hikari `pending` connections, Kafka lag, the CPU run queue, a thread pool queue.
- Load-test with realistic data volumes (k6, Gatling). Watch p99, not the average.

```mermaid
flowchart TD
    M["Measure: RED + USE, load test"] --> Q{"Where is the queue?"}
    Q -->|"CPU on app pods"| H["Scale out stateless pods, profile hot code"]
    Q -->|"DB connections / slow queries"| D["Indexes, query fixes, pool sizing"]
    D --> RR{"Read heavy?"}
    RR -->|yes| C["Cache + read replicas"]
    RR -->|no, write heavy| V["Vertical scale, batch writes, async"]
    V --> SH["Partition / shard as last resort"]
    Q -->|"Spiky traffic"| AQ["Queue + workers, autoscale on lag"]
```

## The scale cube

- **X-axis**: clone identical instances behind a load balancer.
- **Y-axis**: split by function (microservices), so each part scales on its own.
- **Z-axis**: split by data (shards, tenants, regions). Each instance handles a subset.

Most systems go X first. They add Y when teams and load profiles drift apart. They use Z only for the hottest data.

## Levers and trade-offs

| Lever | Gain | Trade-off / hidden cost |
|---|---|---|
| Horizontal scale (stateless pods) | Close to linear throughput for CPU-bound work | State must live outside, more DB connections, LB and warm-up |
| Vertical scale | No code change, often 2 to 4x headroom | A ceiling, the cost curve, failover time of a big instance |
| Query and index tuning | Often 10 to 100x on the hot path | Engineering time, needs good observability |
| Connection pooling / PgBouncer | Many app connections over few DB backends | Transaction pooling breaks session features |
| Caching (local, Redis, CDN) | Takes a lot of reads off the DB, lower latency | Staleness, invalidation, stampedes, memory |
| Read replicas | Read scaling | Replication lag, read-your-writes issues |
| Async (Kafka, SQS) | Absorbs spikes, decouples, retries | Eventual consistency, ops, harder debugging |
| CQRS read models | Queries shaped for reads | Duplicate data, projection lag, rebuild tooling |
| Partitioning / sharding | Write scaling, smaller indexes | Cross-shard queries and transactions, rebalancing, hot keys |
| Multi-region | Low latency for global users, DR | Data residency, conflict handling, cost |
| Rate limiting / load shedding | Protects you under overload | Rejected requests, needs priorities |

## The connection math that bites

```text
DB max_connections (PostgreSQL, e.g.)       = 500
Hikari maximumPoolSize per pod              = 20
Pods per service × services sharing the DB  = 12 × 3 = 36
Potential connections                        = 36 × 20 = 720  > 500
```

Say you autoscale from 6 to 12 pods during a spike. That doubles connection demand exactly when the DB is busiest. Your options: use smaller pools (a pool of about 10 is often enough, since more connections than CPU cores mostly adds contention), use PgBouncer in transaction mode, or limit HPA `maxReplicas` to what the DB can serve.

## Stateless services and autoscaling

```java
// Keep pods disposable: no in-memory sessions, no local files as source of truth.
@Configuration
@EnableRedisHttpSession(maxInactiveIntervalInSeconds = 1800)
class SessionConfig {}
```

```yaml
# HPA on a custom metric (requests per pod) rather than CPU alone
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
spec:
  minReplicas: 4
  maxReplicas: 16            # bounded by DB connection budget
  metrics:
    - type: Pods
      pods:
        metric: { name: http_requests_per_second }
        target: { type: AverageValue, averageValue: "150" }
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 300   # avoid flapping
```

For queue workers, scaling with KEDA on Kafka lag is common. Remember that a consumer group gets no benefit from more consumers than partitions.

Some JVM details matter here. JIT warm-up makes new pods slower for the first seconds to minutes. So use readiness probes and shift traffic gradually. Consider CDS / AppCDS or CRaC to cut startup time. Virtual threads (Java 21) help I/O-bound services handle more concurrency per pod. But they push the bottleneck to the DB faster, so pair them with a bounded pool or a semaphore.

## Caching done carefully

- Cache **read-mostly** data with clear TTLs. Never cache decisions that need strong consistency, like balances or stock for checkout.
- Prevent **stampedes**. Use request coalescing (Caffeine `AsyncLoadingCache` or a single-flight lock), early probabilistic refresh, and TTLs with jitter.
- A two-level cache (Caffeine locally + Redis) saves network hops. But it needs invalidation through pub/sub, or short local TTLs.
- Watch for **hot keys** in Redis Cluster. One celebrity key can saturate a single shard.

## Sharding: what it really costs

Pick a shard key that matches your main access pattern and spreads the load. That is `tenant_id` for B2B SaaS, or `customer_id` for retail. Then accept these costs:

- Queries without the shard key turn into scatter-gather.
- Transactions that span shards need sagas.
- Uneven tenants create hot shards. You need a way to move a tenant (directory-based routing beats pure hashing for this).
- Resharding is an operations project. First consider PostgreSQL native partitioning (one database, many partitions). Then consider Citus or a distributed SQL database. Only after that, hand-written application sharding.

## Production story

A B2B SaaS team''s API p99 went from 250 ms to 3 s every Monday morning. The first instinct was to double the pods. But the metrics showed CPU at 35%. What spiked was `hikaricp_connections_pending`. PostgreSQL sat at 95% CPU because one report query did a sequential scan over 400 million rows. Doubling the pods would have doubled the connection pressure. So the team did four things instead. They added a composite index and rewrote the query (the report went from 9 s to 120 ms). They moved report generation to an async worker that read from a replica. They cached the tenant settings endpoint (60% of all reads). And they capped HPA at 14 replicas. Monday p99 settled at 300 ms on the same database instance. The sharding project planned for next quarter was put off with no new date.

## Common follow-ups

- **"How many pods do you need?"** Load-test one pod up to its p99 limit (for example, 180 RPS). Divide peak RPS by that number, add 30 to 50% headroom, and check the DB connection budget.
- **"Scale up or out?"** Out for stateless compute and availability. Up for databases, until the cost curve or the failover time hurts.
- **"How do you handle a flash sale?"** Scale up ahead of time. Use queue-based admission (a waiting room). Cache the catalog aggressively. Protect inventory with conditional updates. Turn off features that are not critical.
- **"How do you scale writes?"** Batch them, use append-only designs, process async, and partition by key. Shard last.
- **"What about cost?"** Right-size requests and limits, scale down at night, and use spot instances for workers. Every lever has a line on the cloud bill.

## Pitfalls

- Scaling app pods when the database is the bottleneck.
- Autoscaling on CPU for I/O-bound services that never get hot on CPU.
- Ignoring the replicas × pool size multiplication.
- Sticky sessions or in-memory state, so scaling in loses user data.
- Caching with no stampede protection or invalidation plan.
- Sharding early, with a key that does not match the access pattern.
- Not measuring again after a change, so you never learn which lever actually helped.
' WHERE slug = 'ms-scaling-tradeoffs';
UPDATE interview_questions SET title = 'How do you decide service boundaries? When is a monolith the better choice?', spoken_answer = 'I draw boundaries around business capabilities and bounded contexts from domain driven design. These are places where the language and rules are consistent, and where one team can own the data and change it on its own. For example, a product in the catalog context is a description with images. In inventory, it is a quantity in a warehouse. That difference in meaning hints at a boundary. Good boundaries show high cohesion inside and few synchronous calls across. Each service owns its own database, and a feature usually changes only one service. Bad splits show up as chatty calls, shared database tables, shared libraries full of business logic, and deployments that must happen in lockstep. That is a distributed monolith, with all the costs and none of the benefits. For a new product or a small team, I start with a modular monolith. It is one deployable with clearly separated modules, enforced with Spring Modulith or ArchUnit. Modules talk through APIs or in process events. That keeps simple transactions and cheap refactoring while we are still learning the domain. I extract a service only for a concrete reason. For example, very different scaling needs, a different release pace, team autonomy, fault isolation, or compliance. And I remind people that microservices trade code complexity for operational complexity. So before splitting, the organization needs the platform, CI and CD, observability and on call maturity.', content = '## TL;DR

A service boundary is a **boundary of data ownership and team ownership**. It is not a way to organize code. Draw it where the domain naturally splits (bounded contexts), where data can have a single writer, and where a team can ship without coordinating with others. Maybe you cannot see those lines clearly yet. Or maybe you have fewer than a few teams. Then a **modular monolith** gives you most of the design benefit at a fraction of the operational cost. And it keeps the door open to extract services later.

## How to find boundaries

### 1. Bounded contexts and ubiquitous language

The strongest signal is the same word meaning different things:

| Term | Catalog context | Inventory context | Billing context |
|---|---|---|---|
| Product | Title, description, images, SEO | SKU, quantity per warehouse, reorder level | Price, tax category |
| Customer | (not relevant) | (not relevant) | Billing address, payment methods, credit terms |
| Order | (not relevant) | Allocation request | Invoice lines |

What if you force one shared `Product` entity across all three? You end up with a 90-column table that every team is afraid to change. Event Storming workshops are a practical way to find these contexts. You put domain events on a timeline, group them, and look for the places where the language shifts.

### 2. Business capabilities

Capabilities are what the business does: pricing, fulfillment, payments, identity. They are more stable than org charts or UI screens. A service that is aligned to a capability changes for one business reason.

### 3. Data ownership

Each piece of data has **one writer**. Others get it in one of two ways:

- Synchronous queries to the owner, when they need fresh data and can live with the dependency.
- Events and a local read model, when they need autonomy and can live with some lag.

Say two candidate services both need to write the same table inside one transaction to keep a rule true. Then they are probably one service.

### 4. Conway''s law and team topology

Systems copy the communication structure of the organizations that build them. Align services with **stream-aligned teams**. A service owned by three teams is owned by none. The "inverse Conway maneuver" means you shape the teams to get the architecture you want.

### 5. Coupling and change patterns

Look at the history. Which modules change together, in the same commits or tickets? If there is high change coupling across a proposed boundary, the boundary is wrong.

```mermaid
flowchart LR
    subgraph Ordering
      O["Order<br/>owns orders"]
    end
    subgraph Inventory
      I["Stock<br/>owns stock levels"]
    end
    subgraph Billing
      B["Invoice<br/>owns invoices"]
    end
    O -- "OrderPlaced event" --> I
    O -- "OrderPlaced event" --> B
    I -- "StockReserved event" --> O
    O -. "sync: check price" .-> P["Pricing<br/>owns prices"]
```

## Signals of a good vs bad boundary

| Good boundary | Distributed monolith smell |
|---|---|
| Most features touch one service | Every feature needs 3 coordinated PRs and a release train |
| Its own database schema, with no outside readers | A shared schema, where other teams query your tables directly |
| Mostly async interaction across contexts | Long synchronous call chains (A → B → C → D) per request |
| A small, stable published contract | A shared "common-domain" jar with entities and business rules |
| Independent deploy, independent rollback | Lockstep deploys, version matrices |
| A failure in one degrades one feature | One service down takes the whole product down |

Here is a quick check with numbers. The availability of a synchronous chain is the product of its parts. Four services at 99.9% each, in a chain, give about 99.6%. That is roughly three hours of extra downtime a month.

## The modular monolith

You have one deployable and one database (each module owns its schema or tables). But you keep **strict module boundaries**:

- Modules expose an API package. Internals are package-private or sit in `internal` subpackages.
- No module touches another module''s tables.
- Modules talk through module APIs or in-process domain events.

Spring Modulith lets you verify this:

```java
// Each top-level package under the application package is a module:
// com.shop.ordering, com.shop.inventory, com.shop.billing
class ModularityTests {
    ApplicationModules modules = ApplicationModules.of(ShopApplication.class);

    @Test
    void verifiesModularStructure() {
        modules.verify();   // fails on cycles and on access to another module''s internal types
    }
}

// Cross-module communication through events, published transactionally
@Service
@RequiredArgsConstructor
class OrderService {
    private final ApplicationEventPublisher events;

    @Transactional
    public void place(Order order) {
        // ... persist order
        events.publishEvent(new OrderPlaced(order.id(), order.lines()));
    }
}

@Component
class InventoryListener {
    @ApplicationModuleListener   // async, transactional, after commit; persisted in the event publication registry
    void on(OrderPlaced event) { /* reserve stock */ }
}
```

For plain Spring projects, ArchUnit is the alternative:

```java
@ArchTest
static final ArchRule billingDoesNotTouchOrderingInternals =
    noClasses().that().resideInAPackage("..billing..")
               .should().dependOnClassesThat().resideInAPackage("..ordering.internal..");
```

Later, a module may need to become a service. Then its events become Kafka messages (Spring Modulith can externalize them). Its API becomes HTTP/gRPC. Its tables move to their own database. That is a much smaller step than untangling a big ball of mud.

## Monolith vs microservices

| | Modular monolith | Microservices |
|---|---|---|
| Deployment | One artifact | Many, independent |
| Transactions | Local ACID across modules | Sagas, outbox, eventual consistency |
| Refactoring boundaries | Cheap, done in the IDE | Expensive, needs API and data migration |
| Scaling | The whole app scales together | Per service |
| Fault isolation | Process level only | Per service (if designed well) |
| Team autonomy | Shared release, needs discipline | High, if the boundaries are right |
| Platform needs | CI, basic monitoring | CI/CD per service, tracing, service discovery, on-call per team |
| Good when | Early product, under about 3 to 4 teams, the domain still moving | Several teams, different scaling or compliance needs, a stable domain |

## Valid reasons to extract a service

- **A different scaling profile**: an image-processing or search-indexing workload that needs 20x the CPU of the rest.
- **A different release pace or risk**: pricing rules that change daily vs a stable ledger.
- **Team autonomy**: a team that is blocked by the shared release train.
- **Fault isolation**: a flaky integration that should not crash checkout.
- **Compliance / security**: card handling in PCI scope, isolated to shrink the audit scope.
- **Technology**: a component that truly needs another runtime.

"It''s cleaner" or "everyone does microservices" are not reasons.

## Migrating: the strangler fig

1. Put a routing layer (an API gateway or proxy) in front of the monolith.
2. Pick one capability with clear data ownership and clear value (often one that is read-heavy or changes fast).
3. Build the new service. While both exist, sync its data from the monolith with CDC.
4. Shift traffic step by step (by endpoint, then by percentage), and compare results.
5. Make the new service the writer, stop syncing, and delete the monolith code.

## Production story

A startup split its monolith into 14 services in its first year, with 9 engineers. The services shared one PostgreSQL database "for now". User registration needed 5 synchronous calls. A release meant deploying 6 services in a fixed order. Lead time grew from days to weeks, and incidents doubled. So they merged back into a modular monolith with 6 Spring Modulith modules. They kept separate services only for PDF rendering (a very different CPU and memory profile) and the payment integration (PCI scope). Deploys went back to several per day. Two years later, with 6 teams, they extracted the search and pricing modules. It was a mostly mechanical change, because the module APIs and events already existed.

## Common follow-ups

- **"How big should a service be?"** Big enough to own a coherent capability and its data. Small enough for one team to understand. Lines of code is the wrong metric.
- **"Can services share a database?"** The same server with separate schemas and credentials, yes. Shared tables, no.
- **"How do you handle data many services need, like the customer name?"** The owner publishes events. Consumers keep the small slice they need in a local read model.
- **"Shared libraries?"** Technical ones (logging, tracing, security filters) are fine. Shared domain models create coupling.
- **"How do you know a split went wrong?"** Change coupling, lockstep deploys, chatty traffic in traces, and teams waiting on each other.

## Pitfalls

- Splitting by technical layer (a "database service", a "validation service") instead of by capability.
- Entity services (`CustomerService`, `OrderService` as CRUD wrappers) with all the logic in an orchestrating layer.
- Database tables shared across services.
- Microservices before CI/CD, observability, and on-call ownership exist.
- A modular monolith with no enforcement. It quietly decays into a big ball of mud.
- Extracting the most tangled module first, instead of one with clear boundaries.
' WHERE slug = 'ms-service-boundaries';
UPDATE interview_questions SET title = 'What is Change Data Capture (CDC)? How does Debezium work and what are its pitfalls?', spoken_answer = 'Change data capture means streaming every committed insert, update and delete out of a database as events. You do it by reading the database''s own transaction log, the Postgres WAL or the MySQL binlog. You do not poll tables with an updated at column. Debezium is the most common tool for this. It runs as Kafka Connect source connectors, or embedded, or as Debezium Server. On first start, it takes a consistent snapshot. Then it follows the log through a replication slot. It publishes change events, with before and after images, to one Kafka topic per table. It stores the log position as its offset, so it resumes exactly where it stopped. Because it reads the log, it sees only committed data and never misses a change. And the source app does not change at all. I use it mainly for the transactional outbox without a poller, and to feed search indexes, caches and the warehouse. I always mention these pitfalls. Raw table events couple consumers to your schema, so I prefer the outbox event router. A Postgres replication slot keeps WAL while the connector is down, and it can fill the disk, so I monitor slot lag. Delivery is at least once, so consumers must be idempotent. And ordering is guaranteed per key, not globally.', content = '## TL;DR

**Change Data Capture (CDC)** turns a database''s transaction log into a stream of events. You do not ask the database "what changed since 10:05?" (that is polling). Instead, you read the log that the database already writes for crash recovery and replication. **Debezium** is an open-source set of CDC connectors for Postgres, MySQL/MariaDB, SQL Server, Oracle, MongoDB, Db2, and others. You usually deploy it on **Kafka Connect**. It turns log entries into structured change events on Kafka topics.

Here is the senior-level point. CDC is excellent plumbing. But **raw table-level events are an integration anti-pattern** when other teams consume them. Use CDC to ship *domain events* from an outbox table. Monitor the replication slot as if it were a production database, because it is one. And design consumers for at-least-once delivery.

## Why log-based CDC beats polling

| Approach | Captures deletes? | Sees every intermediate state? | Load on DB | Latency | Needs app changes? |
|---|---|---|---|---|---|
| Poll `WHERE updated_at > :last` | No (unless you soft delete) | No, only the latest | Repeated index scans | The poll interval | Needs `updated_at` everywhere |
| Database triggers that write to an audit table | Yes | Yes | An extra write per row, inside the tx | Low | Trigger DDL |
| Dual write (save to the DB, then send to Kafka) | Yes | Yes | None | Low | Yes, and it is **not atomic** |
| **Log-based CDC** | Yes | Yes | Reads the log, minimal | Under a second | None |

CDC exists to remove the dual-write trap. Say the DB commit succeeds and the Kafka send fails, or the pod dies between the two. Then the two systems drift apart, and nobody notices.

## How Debezium works under the hood (Postgres)

1. **Logical decoding.** Postgres writes every change to the WAL. With `wal_level = logical`, it can decode the WAL into row-level changes through an output plugin. Debezium uses the built-in `pgoutput` plugin, the same one that native logical replication uses. So you do not need to install anything on the server.
2. **Publication and replication slot.** Debezium creates (or uses) a `PUBLICATION` that lists the tables. It also creates a **logical replication slot**. The slot is a bookmark on the server. Postgres promises to **keep all WAL** from the slot''s `confirmed_flush_lsn` onward, until the consumer acknowledges it.
3. **Snapshot.** On first start (`snapshot.mode=initial`), Debezium opens a repeatable-read transaction and records the LSN. It reads every captured table and emits `op: "r"` (read) events. Then it streams from the recorded LSN, so there is no gap and no overlap. Newer versions support **incremental snapshots**, driven by a signaling table. They read chunks by primary key while streaming continues. So you can re-snapshot a single table without stopping the pipeline.
4. **Streaming.** Changes arrive in commit order. Each one becomes a change event with `before`, `after`, `op` (`c`, `u`, `d`, `r`), `source` metadata (LSN, txId, table, timestamp), and `ts_ms`.
5. **Offsets.** Kafka Connect stores the last processed LSN in its offsets topic. Every so often, Debezium confirms that LSN back to Postgres. Then the slot can move forward, and old WAL can be recycled.
6. **Keys and topics.** By default, there is one topic per table (`server.schema.table`). The Kafka message key is the row''s primary key. So all changes to one row land in the same partition and stay in order.

MySQL works in a similar way, but it reads the **binlog** (`binlog_format=ROW`, `binlog_row_image=FULL`). It tracks its position with GTIDs. It also keeps a **schema history topic**, because the binlog does not carry the full table schema.

```mermaid
flowchart LR
  APP["Order service"] -->|"one tx: orders row + outbox row"| PG[("Postgres")]
  PG -->|"WAL via pgoutput"| SLOT["Replication slot"]
  SLOT --> DBZ["Debezium on Kafka Connect"]
  DBZ -->|"EventRouter SMT"| K[["Kafka topics"]]
  DBZ -.->|"offsets LSN"| OFF[["connect-offsets"]]
  K --> ES["Search indexer"]
  K --> CACHE["Cache invalidator"]
  K --> DWH["Warehouse sink"]
```

## A change event

```json
{
  "before": { "id": 42, "status": "PENDING" },
  "after":  { "id": 42, "status": "PAID" },
  "op": "u",
  "source": { "connector": "postgresql", "table": "orders", "lsn": 2370384, "txId": 9812 },
  "ts_ms": 1765600000000
}
```

A note: in Postgres, the `before` image holds all columns only if the table has `REPLICA IDENTITY FULL`. With the default, it holds just the primary key. This surprises people who expect old values for auditing.

## The outbox pattern with Debezium

Do not expose the `orders` table. Instead, the service writes a business row **and** an outbox row in the same transaction. Debezium captures only the outbox table. The **Outbox Event Router** SMT reshapes each row into a clean event, routed by `aggregate_type`.

```java
// Spring Boot 3 / JPA. Both writes commit or neither does.
@Service
@RequiredArgsConstructor
public class OrderService {
    private final OrderRepository orders;
    private final OutboxRepository outbox;
    private final ObjectMapper json;

    @Transactional
    public Order markPaid(UUID orderId, String paymentRef) {
        Order order = orders.findById(orderId).orElseThrow();
        order.markPaid(paymentRef);                       // domain rule enforced here

        outbox.save(new OutboxEvent(
            UUID.randomUUID(),                            // event id, used for consumer dedup
            "Order",                                      // aggregate_type -> topic routing
            orderId.toString(),                           // aggregate_id   -> Kafka key (ordering)
            "OrderPaid",                                  // type header
            json.valueToTree(new OrderPaid(orderId, paymentRef, Instant.now()))
        ));
        return order;                                     // no Kafka call in the request path
    }
}
```

Here is the connector configuration (shortened):

```json
{
  "connector.class": "io.debezium.connector.postgresql.PostgresConnector",
  "plugin.name": "pgoutput",
  "slot.name": "orders_outbox",
  "publication.name": "orders_outbox_pub",
  "table.include.list": "public.outbox_event",
  "topic.prefix": "orders",
  "heartbeat.interval.ms": "10000",
  "transforms": "outbox",
  "transforms.outbox.type": "io.debezium.transforms.outbox.EventRouter",
  "transforms.outbox.route.by.field": "aggregate_type"
}
```

You can clean the outbox table aggressively. You can even delete rows right after the insert, in the same transaction. Debezium reads the WAL, not the table.

## Consuming idempotently

```java
@KafkaListener(topics = "outbox.event.Order", groupId = "search-indexer")
public void on(ConsumerRecord<String, String> rec) {
    String eventId = new String(rec.headers().lastHeader("id").value(), StandardCharsets.UTF_8);
    // INSERT ... ON CONFLICT DO NOTHING returns 0 rows if we already processed it
    if (processed.markIfNew(eventId)) {
        indexer.apply(rec.value());
    }
}
```

## Production story

A team ran Debezium for an outbox on a mostly quiet Postgres database. Another, busy database on the **same server** produced lots of WAL. The captured tables rarely changed, so Debezium had nothing to confirm. The slot''s `restart_lsn` never moved. WAL piled up to hundreds of gigabytes, until the disk alarm fired. The fix had two parts. First, they turned on `heartbeat.interval.ms` with a `heartbeat.action.query` that writes to a tiny heartbeat table, so the slot moves forward. Second, they added an alert on the retained WAL size from `pg_replication_slots`. On Postgres 13+, they also set `max_slot_wal_keep_size` as a safety valve. They accepted that if this limit is hit, the slot is invalidated and a re-snapshot is needed. That is far better than the primary going down.

```sql
SELECT slot_name, active,
       pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn)) AS retained_wal
FROM pg_replication_slots;
```

## Delivery guarantees

- **At least once** by default. After a crash, Connect restarts from the last committed offset, so a few events go out again. Kafka Connect supports exactly-once for source connectors (KIP-618, Kafka 3.3+), and recent Debezium versions support it for several connectors. But consumers should still be idempotent, because downstream side effects are not covered.
- **Ordering** is per Kafka partition, so per primary key (or per `aggregate_id` with the outbox). There is no global order across tables or keys.
- **Transactions** are not kept as units by default. A multi-row transaction becomes many events. Debezium can emit transaction metadata (BEGIN/END markers with event counts) if a consumer needs to put them back together.

## Common follow-ups

- **Why not just publish to Kafka from the service after the commit?** That is a dual write. A crash between the commit and the send loses the event. Sending before the commit can publish something that later rolls back.
- **What happens on a schema change?** Postgres pgoutput sends relation metadata, so new columns show up in events. Use Avro or Protobuf with a schema registry, and follow compatible evolution (add optional fields, never rename in place). With the outbox, your payload schema is separate from the table anyway.
- **How do you handle deletes for compacted topics?** Debezium emits a delete event and then a **tombstone** (the key with a null value). Then log compaction can drop the key.
- **Failover?** In the past, logical slots were not copied to standbys. So after a primary failover, the slot was gone. Postgres 17 adds failover slots that sync to standbys. On older versions, plan for a re-snapshot, or use your cloud provider''s mechanism.
- **CDC vs Kafka Streams/Flink?** CDC gets data out of the database. Stream processors transform and join it. People often combine them.

## Pitfalls

- Exposing raw table events to other teams. Your column rename becomes their outage. Publish domain events through an outbox.
- Not monitoring replication slots. Retained WAL can fill the primary''s disk. Alert on lag and on `active = false`.
- Forgetting `REPLICA IDENTITY FULL` when you need old values. Or turning it on everywhere and bloating the WAL.
- Large initial snapshots on huge tables without incremental snapshots, which block the pipeline for hours.
- Assuming exactly-once or global ordering downstream.
- Leaving an abandoned slot after you retire a connector. Drop it explicitly with `pg_drop_replication_slot`.
- Running the connector as a superuser. Grant only `REPLICATION` and `SELECT` on the captured tables, and create the publication ahead of time.
' WHERE slug = 'msg-cdc-debezium';
UPDATE interview_questions SET title = 'Event Sourcing and CQRS — what are they, and when are they worth the complexity?', spoken_answer = 'They are two separate ideas that people often use together. CQRS means command query responsibility segregation. It splits the write model, which enforces business rules, from one or more read models that are shaped for queries. A read model can be a denormalized table or a search index, kept up to date from events. Event sourcing is about storage. Instead of saving the current row, I append the facts that happened, like AccountOpened and MoneyDeposited. I rebuild an aggregate by replaying its events, and I add snapshots when streams get long. I handle concurrency with an expected version on append, so two writers cannot both extend the same stream. What I get is a perfect audit trail, time travel queries, and the option to build new read models later by replaying history. What I pay is eventual consistency between writes and reads. Events must stay readable forever, so I need versioning and upcasters. Ad hoc queries get harder, and the team faces a steep learning curve. So I use plain CQRS quite often, for example a reporting view fed by CDC. I keep full event sourcing for domains where the history is the business, like ledgers, payments, bookings or compliance heavy workflows. And I use it only inside that bounded context, not across the whole system.', content = '## TL;DR

- **CQRS** (Command Query Responsibility Segregation) means the model you write through is not the model you read from. Commands go to a write model that guards the business rules (invariants). Queries hit read models built for each screen or API. CQRS does *not* need event sourcing, separate databases, or a message broker.
- **Event Sourcing (ES)** means the source of truth is an append-only log of domain events per aggregate. The current state is a fold (left reduce) over those events.
- The two fit together naturally. An event-sourced write model is terrible at queries like "find all accounts with balance > 1000". So you project events into read models, and that is CQRS.
- It is worth it when **history, auditability, or reasoning about time is a core requirement**. It is not worth it for CRUD.

## How event sourcing works

An aggregate (say `Account`) is stored as a stream called `account-42`:

| version | type | data |
|---|---|---|
| 1 | AccountOpened | owner=alice, currency=EUR |
| 2 | MoneyDeposited | amount=100 |
| 3 | MoneyWithdrawn | amount=30 |

To handle a command:

1. Load the stream and replay the events to rebuild the state (balance = 70, version = 3).
2. Run the decision logic. Is the withdrawal allowed?
3. Produce new events (not new state).
4. Append them with **expected version = 3**. If someone else appended version 4 in the meantime, the store rejects the write (optimistic concurrency). Then the command is retried, or it fails.

```mermaid
sequenceDiagram
    participant C as Client
    participant H as Command handler
    participant S as Event store
    participant P as Projector
    participant R as Read model
    C->>H: Withdraw(acc 42, 30)
    H->>S: read stream account-42
    S-->>H: events v1..v3
    H->>H: replay, check balance, decide
    H->>S: append MoneyWithdrawn expectedVersion=3
    S-->>H: ok v4
    H-->>C: 202 Accepted, version 4
    S-->>P: MoneyWithdrawn v4 (async)
    P->>R: update balance view
```

## A minimal Java 21 implementation

```java
// Events are immutable facts, named in the past tense.
sealed interface AccountEvent permits AccountOpened, MoneyDeposited, MoneyWithdrawn {}
record AccountOpened(String accountId, String owner) implements AccountEvent {}
record MoneyDeposited(String accountId, long cents) implements AccountEvent {}
record MoneyWithdrawn(String accountId, long cents) implements AccountEvent {}

// State is derived; it has no setters, only "apply".
record Account(String id, long balance, long version) {
    static Account empty() { return new Account(null, 0, 0); }

    Account apply(AccountEvent e) {
        return switch (e) {                       // exhaustive thanks to the sealed hierarchy
            case AccountOpened o  -> new Account(o.accountId(), 0, version + 1);
            case MoneyDeposited d -> new Account(id, balance + d.cents(), version + 1);
            case MoneyWithdrawn w -> new Account(id, balance - w.cents(), version + 1);
        };
    }

    // Decision function: command + current state -> new events (or an error)
    List<AccountEvent> withdraw(long cents) {
        if (cents <= 0) throw new IllegalArgumentException("amount must be positive");
        if (balance < cents) throw new InsufficientFunds(id, balance, cents);
        return List.of(new MoneyWithdrawn(id, cents));
    }
}

@Service
class WithdrawHandler {
    private final EventStore store;
    WithdrawHandler(EventStore store) { this.store = store; }

    long handle(String accountId, long cents) {
        List<AccountEvent> history = store.load("account-" + accountId);
        Account acc = Account.empty();
        for (AccountEvent e : history) acc = acc.apply(e);   // left fold over the stream
        List<AccountEvent> newEvents = acc.withdraw(cents);
        // throws ConcurrencyException if the stream moved past acc.version()
        return store.append("account-" + accountId, acc.version(), newEvents);
    }
}
```

A relational event store can be a single table. Its unique constraint gives you optimistic concurrency for free:

```sql
CREATE TABLE events (
  stream_id   text        NOT NULL,
  version     bigint      NOT NULL,
  type        text        NOT NULL,
  payload     jsonb       NOT NULL,
  global_pos  bigserial,               -- for projections that read "everything after X"
  occurred_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (stream_id, version)     -- a second writer at the same version fails
);
```

Dedicated options include EventStoreDB (now Kurrent), Axon Server, or Marten on Postgres. **Kafka is not a good primary event store** for aggregates. You cannot load "all events for aggregate 42" in an efficient way. And there is no optimistic concurrency per key on append. Kafka is great for *distributing* events after you store them.

## Projections and read models

A projector subscribes to the event log and keeps read models up to date. Examples: an `account_balance` table, an Elasticsearch index, a monthly statements table. The key properties:

- **Idempotent and position-tracked.** Store the last processed `global_pos` in the same transaction as the read-model update. Then a restart picks up cleanly.
- **Rebuildable.** Need a new report? Write a new projector and replay from position 0. Found a bug in a projection? Fix it, drop the data, and replay. This is the superpower of ES.
- **Eventually consistent.** The read model lags behind the write by milliseconds to seconds.

### Read-your-own-writes

The common UX complaint goes like this: "I deposited money and the balance didn''t change." Your options:

| Technique | How |
|---|---|
| Return the result from the command | The command handler already knows the new state, so return it |
| Wait for version | The command returns version 4. The query waits (with a timeout) until the projection has processed v4 |
| Optimistic UI | The client updates locally and reconciles later |
| Synchronous projection | Update the critical read model in the same transaction as the append (you give up some decoupling) |

## Snapshots

Replaying 50,000 events per command is slow. So store a snapshot (state + version) every N events. Load the latest snapshot, then replay only the newer events. Snapshots are a cache. You can throw them away and rebuild them, so their schema can change freely. If aggregates need many snapshots, the aggregate boundary is often too big. A common fix is a "closing the books" event that starts a new stream for each period.

## Event versioning

Events are immutable and stored forever. So schema evolution is the long-term cost:

- **Additive changes** with defaults are cheap.
- **Upcasters** turn old event versions into the current shape when you read them (`MoneyDeposited_v1` without a currency becomes v2 with `currency = EUR`).
- **Never edit history.** To correct a mistake, append a compensating event (`DepositCorrected`). For GDPR erasure, use **crypto-shredding**. You encrypt personal data with a key per person, and then you delete the key.
- Keep **domain events** (internal, fine-grained) separate from **integration events** that you publish to other services. Then internal refactoring does not break consumers.

## CQRS only vs CQRS + ES

| | CQRS only | CQRS + Event Sourcing |
|---|---|---|
| Source of truth | current-state tables | the event log |
| Audit/history | extra work (audit tables, CDC) | built in |
| Rebuild read models | from the DB or CDC | replay events |
| Temporal queries ("balance on 1 March") | hard | natural |
| Complexity | moderate | high (versioning, snapshots, upcasters, tooling) |
| Good fit | reporting, cross-service views, read-heavy screens | ledgers, payments, bookings, compliance, collaborative domains |

```mermaid
flowchart LR
  CMD["Command: Withdraw"] --> AGG["Account aggregate"]
  AGG -->|"append"| ES[("Event store")]
  ES -->|"MoneyWithdrawn"| PROJ["Projectors"]
  PROJ --> RM1[("Balance view")]
  PROJ --> RM2[("Statement search index")]
  ES -->|"integration events via outbox"| K[["Kafka"]]
  Q["Queries"] --> RM1
  Q --> RM2
```

## Production story

A payments team built a wallet service with event sourcing. Two benefits paid off fast. First, they could explain a disputed transaction by replaying the exact sequence of events. Second, when finance asked for a new "daily settlement" report, the team wrote one projector and backfilled two years of data in an afternoon. The pain came from two places. At first, they published their internal events straight to Kafka. So a field rename broke three consumer teams, and they added an explicit integration-event contract. Also, one merchant account piled up millions of events. They added snapshots every 500 events and split streams per settlement period.

## Common follow-ups

- **How do you enforce uniqueness across aggregates, like a unique email?** ES does not help here. Use a separate reservation table with a unique constraint, or a dedicated "registry" aggregate. Check it before or inside the command.
- **Is CQRS the same as two databases?** No. Two models can live in the same database. Separate stores are an optimization.
- **How do projections handle out-of-order events?** Inside one stream, the version guarantees order. Across streams, process by global position, or make projections commutative.
- **Can you delete data?** Not by changing it. Use crypto-shredding, or archive the stream with a legal process.
- **How does this relate to sagas?** Sagas react to events and send commands across aggregates. They work with or without ES.

## Pitfalls

- Applying ES to the whole system instead of the one bounded context that needs it.
- Using Kafka as the aggregate event store.
- Events that are really CRUD in disguise (`AccountUpdated` with all fields). They lose the business intent that makes ES valuable.
- Side effects (emails, payments) inside `apply()`. A replay would send them again. Side effects belong in reactors, not in state rebuilding.
- Ignoring read-your-own-writes and confusing users.
- No plan for versioning on day one.
' WHERE slug = 'msg-event-sourcing-cqrs';
UPDATE interview_questions SET title = 'In-memory events (Spring ApplicationEvent) vs a message broker — when is each appropriate?', spoken_answer = 'Spring application events stay inside the process. When I call publish event, the application event multicaster calls the matching listeners in the same JVM. By default, it does this synchronously, on the caller''s thread. So the listeners share the transaction, and an exception in a listener goes back to the publisher. I can make them asynchronous with Async. The most important variant is the transactional event listener with phase after commit. It runs only once the database transaction has really committed. So I never send a welcome email for a user that was rolled back. These events are great for decoupling modules inside one service or a modular monolith. They take microseconds, and they need no infrastructure. The limits are just as clear. Events live only in memory. If the pod crashes after the commit and before the listener finishes, the event is gone. Other services cannot see them, and there is no replay. When I need durability, delivery across services, or replay, I persist the event in the same transaction. I use Spring Modulith''s event publication registry or an outbox table. Then I externalize it to Kafka or RabbitMQ. So my rule is simple. In memory for internal side effects that can safely be retried or lost. A broker plus an outbox for anything another service or the business depends on.', content = '## TL;DR

Spring events are a **method call with an extra layer in between**. Same JVM, same thread (by default), no persistence. A broker gives you **durable messaging between processes**, with its own failure modes and operating cost. They solve different problems. Good designs often use both. In-memory events decouple modules, and a durable outbox carries the events that must leave the process.

| | In-memory (Spring events) | Broker (Kafka / RabbitMQ) |
|---|---|---|
| Scope | the same JVM | across services and languages |
| Durability | lost on a crash | persisted, replicated |
| Latency | microseconds | milliseconds |
| Transaction | can join the caller''s tx | a separate system, needs an outbox for atomicity |
| Back-pressure | none (sync) or the executor queue (async) | consumer lag, prefetch |
| Replay | no | Kafka: yes, by offset |
| Ops cost | none | a cluster to run, monitor, and upgrade |
| Good for | module decoupling, side effects inside a service | integration between services, fan-out to many teams |

## How Spring events work under the hood

1. You call `ApplicationEventPublisher.publishEvent(obj)`. Since Spring 4.2, any object works. It gets wrapped in a `PayloadApplicationEvent`.
2. The `ApplicationEventMulticaster` (by default `SimpleApplicationEventMulticaster`) finds the listeners whose parameter type matches. It caches this lookup per event type.
3. With no executor configured, it calls each listener **synchronously on the publishing thread**, in `@Order` order.

The synchronous default has some consequences:

- The listener runs **inside the caller''s transaction**. Its DB writes commit or roll back together with the caller''s.
- An exception in a listener **goes back to the publisher**. It can roll back the whole business operation.
- A slow listener makes the HTTP request slow.

### The transactional variants

`@TransactionalEventListener` does not run right away. It registers a `TransactionSynchronization` instead. Here are the phases:

| Phase | Runs | Typical use |
|---|---|---|
| `BEFORE_COMMIT` | just before the commit, still inside the tx | last-moment validation, flushing related writes |
| `AFTER_COMMIT` (default) | after a successful commit | emails, cache eviction, notifying others |
| `AFTER_ROLLBACK` | after a rollback | compensation logging |
| `AFTER_COMPLETION` | either way | cleanup |

If no transaction is active, the listener is **skipped without any warning**, unless you set `fallbackExecution = true`. This is a classic cause of "my listener never fires" bugs in tests or in paths without a transaction.

Here is another gotcha. In `AFTER_COMMIT`, the original transaction has committed, but its resources may still be bound to the thread. If the listener writes to the DB, use `@Transactional(propagation = REQUIRES_NEW)` or run it `@Async`. Otherwise, the writes may not be committed.

```mermaid
sequenceDiagram
    participant S as UserService
    participant TX as Transaction
    participant M as Multicaster
    participant L as WelcomeEmail listener
    S->>TX: begin
    S->>S: save user
    S->>M: publishEvent(UserRegistered)
    M-->>TX: register AFTER_COMMIT callback
    S->>TX: commit
    TX-->>M: committed
    M->>L: invoke (async executor)
    Note over L: If the JVM dies here, the event is lost
```

## Code: decoupled modules inside one service

```java
public record UserRegistered(UUID userId, String email) {}

@Service
@RequiredArgsConstructor
class RegistrationService {
    private final UserRepository users;
    private final ApplicationEventPublisher events;

    @Transactional
    public UUID register(SignUp cmd) {
        User user = users.save(User.from(cmd));
        // The user module knows nothing about emails, loyalty points or analytics.
        events.publishEvent(new UserRegistered(user.id(), user.email()));
        return user.id();
    }
}

@Component
class WelcomeEmail {
    private final Mailer mailer;
    WelcomeEmail(Mailer mailer) { this.mailer = mailer; }

    @Async("mailExecutor")                                 // don''t block the request thread
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    void on(UserRegistered e) {
        mailer.sendWelcome(e.email());                     // only runs if the user row is committed
    }
}

@Configuration
@EnableAsync
class AsyncConfig {
    @Bean
    Executor mailExecutor() {
        // Java 21: one virtual thread per task. Bound concurrency elsewhere if the mail API is rate limited.
        return Executors.newVirtualThreadPerTaskExecutor();
    }
}
```

## Making in-process events durable

The gap is the window between the commit and the moment the listener finishes. There are two solid ways to close it.

### 1. Spring Modulith event publication registry

```java
@Component
class LoyaltyPoints {
    @ApplicationModuleListener   // = @Async + @Transactional(REQUIRES_NEW) + @TransactionalEventListener
    void on(UserRegistered e) {
        points.grantWelcomeBonus(e.userId());
    }
}
```

Use `spring-modulith-starter-jpa` (or JDBC/Mongo). Then every publication to a transactional listener is **written to an `event_publication` table, in the same transaction** as the business data. When the listener finishes, the entry is marked complete. On restart, unfinished publications can be sent again (`spring.modulith.events.republish-outstanding-events-on-restart=true`, or in code through `IncompleteEventPublications`). Modulith can also **externalize** events marked with `@Externalized("users.registered")` to Kafka, RabbitMQ, JMS, or SQS. In effect, that is a built-in outbox.

### 2. Hand-rolled outbox

Write an `outbox` row in the same transaction. Then relay it with a poller or with Debezium CDC. It is more work, but you get full control, and it works with any language.

Either way, delivery becomes **at least once**. So listeners must be idempotent.

## Decision guide

```mermaid
flowchart TD
  A["Who needs to react?"] -->|"code in the same deployable"| B{"Is losing it on a crash acceptable?"}
  A -->|"another service or team"| E["Broker + outbox"]
  B -->|"yes, e.g. cache evict, metrics"| C["Plain @EventListener or AFTER_COMMIT"]
  B -->|"no, e.g. grant points, send invoice"| D["Modulith registry or outbox"]
  D -->|"later extracted to a service"| E
```

## Production story

An e-commerce monolith sent order confirmation emails from an `@TransactionalEventListener(AFTER_COMMIT)` with `@Async`. During a Kubernetes node drain, pods were killed with a short grace period. A few hundred customers never got their confirmation. Nobody noticed for days, because there was no record that the event ever existed. The team moved to Spring Modulith''s publication registry. A dashboard of unfinished publications older than five minutes became the alert. And a restart now sends them again. Later, they extracted the notification module into its own service. They just added `@Externalized`, and the same events flowed through Kafka. The publishing code did not change at all.

## Testing event-driven modules

In-process events are easy to test, and people often forget this benefit. With Spring Boot 3.x, you can record published events in a slice test. Spring Modulith adds `Scenario` for checking asynchronous outcomes:

```java
@SpringBootTest
@RecordApplicationEvents
class RegistrationServiceTest {
    @Autowired RegistrationService service;
    @Autowired ApplicationEvents events;

    @Test
    void publishesUserRegistered() {
        UUID id = service.register(new SignUp("ada@example.com", "Ada"));
        assertThat(events.stream(UserRegistered.class))
            .singleElement()
            .extracting(UserRegistered::userId)
            .isEqualTo(id);
    }
}
```

Note that `@TransactionalEventListener` listeners will not fire inside a test that rolls back its transaction. That is the default for `@Transactional` tests. It is another common "it works in prod but not in tests" surprise.

## Common follow-ups

- **Are Spring events ordered?** Synchronous listeners run in `@Order` sequence on one thread. Async listeners have no ordering guarantee.
- **What if a sync listener throws?** The exception goes back to `publishEvent`, and the caller''s transaction rolls back, unless you catch it. With `AFTER_COMMIT`, exceptions are logged, but they cannot roll back a transaction that already committed.
- **Can I use generics?** Yes. `ResolvableTypeProvider` lets listeners match `EntityCreated<Order>` exactly.
- **Why not call the email service directly?** You can. But then registration depends on email, loyalty, analytics, and so on. Events flip the dependency, so the core module stays stable.
- **How does this relate to Guava EventBus or Axon?** It is the same in-process pub/sub idea. Axon adds an event store and distribution.

## Pitfalls

- Making remote calls in a synchronous listener inside the transaction. You hold a DB connection while you wait on HTTP.
- `@TransactionalEventListener` silently not firing because there is no transaction.
- Writing to the DB in an `AFTER_COMMIT` listener without `REQUIRES_NEW`.
- `@Async` on the auto-configured executor without tuning. Spring Boot''s default `ThreadPoolTaskExecutor` has 8 core threads and an unbounded queue. So a burst can pile up work in memory with no limit (set `spring.task.execution.pool.queue-capacity`).
- Treating in-memory events as integration events. Once another service depends on them, you need durability and a versioned contract.
- Mutable event objects shared across async listeners. Use records.
' WHERE slug = 'msg-in-memory-events';
UPDATE interview_questions SET title = 'Explain RabbitMQ exchanges, acknowledgements, prefetch and dead-letter exchanges.', spoken_answer = 'In RabbitMQ, producers never write to a queue directly. They publish to an exchange with a routing key, and bindings decide which queues get a copy. A direct exchange matches the key exactly. A topic exchange matches patterns, like order dot star or order dot hash. Fanout copies to every bound queue. And headers matches on message headers. On the consumer side, I use manual or container managed acknowledgements. The broker marks each delivered message as unacked until I ack it. If my channel or connection dies, the message is requeued and delivered again with the redelivered flag. So processing has to be idempotent. Prefetch, set with basic qos, caps how many unacked messages a consumer can hold. A low value spreads work fairly and protects memory. A higher value gives more throughput. Something like ten to fifty is typical, and one for long, uneven jobs. Some messages go to a dead letter exchange. That happens when they are rejected without requeue, expire through a TTL, go over a queue length limit, or, on quorum queues, go over the delivery limit. I use that for delayed retries and for parking poison messages. For durability end to end, I combine quorum queues, persistent messages, publisher confirms on the producer side, and acks after processing on the consumer side.', content = '## TL;DR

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

Auto-ack mode (`autoAck=true` at the AMQP level) means the broker forgets the message as soon as it writes it to the socket. If the consumer crashes, the message is lost. Note that Spring AMQP''s `AcknowledgeMode.AUTO` is different. There, the *container* acks after your listener returns successfully, and nacks on an exception. That is usually what you want.

## Prefetch (basic.qos)

Prefetch is the maximum number of unacked messages the broker will push to a consumer. (With `global=false`, RabbitMQ applies it per consumer.)

- **Too low (1)**: dispatch is perfectly fair. But each message costs a network round trip before the next one arrives. This is fine for jobs that take seconds.
- **Too high or unlimited**: one consumer that connects fast grabs thousands of messages, and the others sit idle. That consumer''s memory grows. If it crashes, you get a big burst of redeliveries.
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
' WHERE slug = 'msg-rabbitmq-internals';
UPDATE interview_questions SET title = 'RabbitMQ vs Kafka — how do they differ and when would you choose each?', spoken_answer = 'The core difference is the storage model. RabbitMQ is a message broker with smart routing. Producers publish to exchanges, and bindings route copies into queues. The broker pushes messages to consumers and tracks acknowledgements. Once a message is acked, it is gone. That makes it great for work queues, commands, request reply, routing per message, priorities, TTLs and dead lettering. It has low latency at moderate throughput. Kafka is a distributed append only log. Topics are split into partitions. Records are kept for a set time or size, no matter who read them. Consumers pull and track their own offsets. Ordering is guaranteed per partition, so per key. Kafka batches and writes sequentially, so it handles very high throughput. And because data is kept, many independent consumer groups can read the same events and replay history. So I pick RabbitMQ when I need a task queue with flexible routing, retries per message, and a quick setup. I pick Kafka when events are a shared source of truth that several teams consume. Also when I need replay, CDC, or stream processing, or when the volume is high. In both cases, delivery is at least once in practice. So consumers must be idempotent, whichever one I choose.', content = '## TL;DR

- **RabbitMQ: a smart broker with simple consumers.** The broker routes messages. It tracks the state of each message (ready, unacked). It redelivers, dead-letters, and deletes. Think of a *queue of work items*.
- **Kafka: a simple broker with smart consumers.** The broker appends records to partitioned logs and serves byte ranges. Consumers decide where to read from. Think of a *durable stream of facts that you can replay*.
- Choose by **semantics first** (task queue vs event log). Then look at throughput, ecosystem, and your team''s operating skills. Below about 50k msg/s, throughput alone rarely decides it.

## Side-by-side

| | RabbitMQ (4.x) | Kafka (3.x / 4.x) |
|---|---|---|
| Model | exchanges → bindings → queues | topics → partitions (append-only logs) |
| Delivery | pushes to consumers, limited by prefetch | consumers pull batches |
| After consumption | the message is deleted on ack | kept by time/size, or compacted by key |
| Consumer state | the broker tracks acks for each message | the consumer group commits offsets per partition |
| Ordering | FIFO per queue, broken by competing consumers or requeue | per partition, so per key |
| Scaling consumers | add consumers to a queue (competing consumers) | at most one consumer per partition per group |
| Routing | rich: direct, topic, fanout, headers, alternate exchanges | key → partition; consumers filter |
| Per-message features | TTL, priorities, DLX, delayed retries, delivery limits | none per message; retries through retry topics |
| Replay | no for queues; yes with Streams | yes, reset offsets or seek by timestamp |
| Throughput (rough) | tens of thousands msg/s per queue, more with many queues | hundreds of thousands to millions msg/s per cluster |
| Replication | quorum queues (Raft) | partition replicas, ISR, `acks=all` + `min.insync.replicas` |
| Coordination | built-in clustering | KRaft (ZooKeeper removed in Kafka 4.0) |
| Ecosystem | AMQP 0-9-1, AMQP 1.0, MQTT, STOMP | Connect, Streams, Schema Registry, ksqlDB, Debezium |
| Exactly-once | no | transactions for consume-transform-produce inside Kafka |

## Why Kafka is fast and replayable

- **Sequential I/O.** Each partition is a set of segment files. Producers append, and consumers read in sequence. Disks and the OS page cache love that.
- **Batching and compression** on the producer (`linger.ms`, `batch.size`, zstd/lz4) spread network and disk costs over many records.
- **Zero-copy** reads (`sendfile`) move bytes from the page cache straight to the socket for plaintext traffic.
- **No bookkeeping per message.** The broker does not track who read what. A consumer group''s position is just an offset per partition, stored in `__consumer_offsets`.
- **Retention does not depend on consumption.** So a new consumer group (say, a fraud model) can start from the beginning of the topic months later.

The flip side: operations on single messages are awkward. You cannot "delay this one message 30 seconds" or "retry only this record" unless you build retry topics. And a slow record blocks its partition (head-of-line blocking). Kafka 4.0 introduced **share groups** (KIP-932, early access). They give queue-like semantics with acks per record, which narrows the gap. But they are newer and less battle-tested.

## Why RabbitMQ is good at work queues

- The broker **pushes** each message to one of many competing consumers. It balances the load through prefetch.
- Each message is acked, rejected, requeued, or dead-lettered on its own. So one poison message does not block the others.
- Routing is declarative. One publish can land in several queues based on patterns, with no filtering on the consumer side.
- Latency at modest load is very low (under a millisecond to a few ms).

The flip side: long queues are expensive. There is no replay of consumed messages (except with Streams). And fan-out to many consumers means one copy of the queue per consumer.

```mermaid
flowchart TB
  subgraph RabbitMQ
    P1["Producer"] --> EX{{"Exchange"}}
    EX --> QA[("Queue A")]
    EX --> QB[("Queue B")]
    QA --> W1["Worker 1"]
    QA --> W2["Worker 2"]
    QB --> AU["Audit"]
  end
  subgraph Kafka
    P2["Producer"] --> T["Topic orders: P0 P1 P2"]
    T --> G1["Group billing reads offsets"]
    T --> G2["Group search reads offsets"]
    T --> G3["Group analytics replays from 0"]
  end
```

## Code: the same event in both worlds (Spring Boot 3)

```java
// RabbitMQ: route by key; each queue has competing consumers.
@Service
class RabbitPublisher {
    private final RabbitTemplate rabbit;
    RabbitPublisher(RabbitTemplate rabbit) { this.rabbit = rabbit; }

    void orderCreated(OrderCreated e) {
        rabbit.convertAndSend("orders", "order.created." + e.region(), e,
                new CorrelationData(e.id().toString()));   // publisher confirm correlation
    }
}

@RabbitListener(queues = "order-fulfilment", concurrency = "4-16")
void fulfil(OrderCreated e) { fulfilment.start(e); }   // container acks on success

// Kafka: key by orderId so every event of one order stays ordered in one partition.
@Service
class KafkaPublisher {
    private final KafkaTemplate<String, OrderCreated> kafka;
    KafkaPublisher(KafkaTemplate<String, OrderCreated> kafka) { this.kafka = kafka; }

    CompletableFuture<SendResult<String, OrderCreated>> orderCreated(OrderCreated e) {
        return kafka.send("orders", e.id().toString(), e);   // acks=all, idempotence on by default in 3.x clients
    }
}

@KafkaListener(topics = "orders", groupId = "fulfilment", concurrency = "6")  // <= partition count
void fulfil(OrderCreated e) { fulfilment.start(e); }
```

## Decision guide

| Requirement | Lean towards |
|---|---|
| Background jobs, sending email, image processing | RabbitMQ |
| Request/reply, RPC-style commands | RabbitMQ |
| Complex routing by attributes, priorities, TTL per message | RabbitMQ |
| Many independent teams consume the same events | Kafka |
| Replay, backfill, reprocessing after a bug fix | Kafka (or RabbitMQ Streams) |
| CDC with Debezium, data platform integration | Kafka |
| Stream processing, joins, windows | Kafka (Streams, Flink) |
| Strict per-entity ordering at scale | Kafka (partition by key) |
| Small team, low volume, you need it running today | RabbitMQ, or a managed service of either |

```mermaid
flowchart TD
  A["Is the message a command for one worker or a fact for many readers?"] -->|"command, task"| R["RabbitMQ"]
  A -->|"fact, event"| B{"Need replay or many consumer groups?"}
  B -->|"yes"| K["Kafka"]
  B -->|"no"| C{"Volume above tens of thousands per second or CDC?"}
  C -->|"yes"| K
  C -->|"no"| R
```

## Production story

A logistics company started with RabbitMQ for everything. It worked well for job dispatch. But more and more teams wanted shipment events: billing, ETA prediction, customer notifications, the data lake. Each one needed its own queue bound to the exchange. Any team that joined late had no history. Then a bug corrupted ETA predictions, and there was no way to reprocess the last week. So they moved domain events to Kafka. They keyed them by shipment id, kept them for 7 days, and added a compacted "latest state" topic for new consumers. They kept RabbitMQ for dispatching driver tasks. There, retries per message, priorities, and fair dispatch mattered more. Running both is common. It is perfectly reasonable when you use each one for what it is good at.

## Common follow-ups

- **Can Kafka do priorities or delayed messages?** Not natively. You fake it with a separate topic per priority, or with retry topics and back-off (Spring Kafka `@RetryableTopic`).
- **How do you scale Kafka consumers beyond the partition count?** Inside one group, you cannot (until share groups). Plan partitions up front. Or process in parallel inside one consumer while keeping per-key order (for example, Confluent Parallel Consumer).
- **Which one loses fewer messages?** Both are durable when configured right. Kafka needs `acks=all`, `min.insync.replicas=2`, and replication factor 3. RabbitMQ needs quorum queues, persistent messages, and publisher confirms. A bad config loses messages in either one.
- **Exactly-once?** Kafka transactions give exactly-once for Kafka-to-Kafka pipelines. Any side effect outside Kafka still needs idempotency.
- **What about Pulsar, NATS, SQS?** Pulsar mixes both models. SQS/SNS are a managed queue and fan-out. NATS JetStream is lightweight streaming. The same decision axes apply.

## Pitfalls

- Choosing Kafka for a simple job queue, and then building retries, delays, and DLQs by hand.
- Choosing RabbitMQ as an event store, and then finding out there is no replay.
- Too few Kafka partitions, which caps consumer parallelism forever (adding more later changes the key-to-partition mapping).
- Assuming ordering in RabbitMQ with multiple consumers.
- Forgetting idempotency because "the broker guarantees delivery".
- Comparing benchmark numbers without matching durability settings.
' WHERE slug = 'msg-rabbitmq-vs-kafka';
UPDATE interview_questions SET title = 'Distributed cache invalidation: you update the DB and delete the Redis key, yet stale data ends up cached under high concurrency. Why, and how do you prevent it?', spoken_answer = 'This is the classic race in cache-aside. Thread A gets a cache miss and reads the old row from the database. Before A writes that value into Redis, thread B updates the row, commits, and deletes the key. Then A finally runs its SET. So the old value lands in the cache after the delete, and it stays there until the TTL expires. Reading from a replica makes the window much bigger, because of replication lag. A GC pause in A does the same. Updating first and deleting second is the right order. But it only narrows the race. It does not remove it. My defenses go from cheap to strong. First, every key gets a TTL with jitter, so staleness has a limit no matter what. Second, I make the cache write conditional. I can use a version column and a small Lua script that only accepts a newer version. Or I can use a lease token that a delete invalidates. That is the idea Facebook described for memcache. Third, for data that really matters, I drive invalidation from CDC. Debezium reads the WAL, so deletes happen after commit and in commit order. Delayed double delete is a cheap heuristic in between. And for hot keys, I add single-flight loading, so only one thread fills the cache again.', content = '## TL;DR

Cache-aside works like this. On read: miss, load from the DB, then SET. On write: UPDATE the DB, then DEL the key. The problem is that this is **not atomic across two systems**. A slow reader can load an old value *before* a write and store it *after* the write''s delete. The delete has already happened, so nobody removes the stale entry. It lives until the TTL. Ordering alone cannot shrink the window to zero. You have three choices. You can **bound** staleness (TTL). You can **reject** stale writes (versions or leases). Or you can **serialize** invalidation behind the commit log (CDC). A senior answer explains the race precisely. It names the things that make it worse (replicas, GC pauses, slow loaders, hot keys). Then it picks a fix that matches how expensive stale data is for that particular key.

## The race, step by step

```mermaid
sequenceDiagram
  participant A as Thread A (reader)
  participant B as Thread B (writer)
  participant DB as PostgreSQL
  participant R as Redis
  A->>R: GET user:1 (miss)
  A->>DB: SELECT returns v1
  Note over A: GC pause or slow mapping
  B->>DB: UPDATE to v2, COMMIT
  B->>R: DEL user:1
  A->>R: SET user:1 = v1
  Note over R: stale v1 cached until TTL
```

Why this is not just theory:

- **Read replicas.** Say A reads from a replica with 200 ms of lag. Then the "read old value" step can happen well after B committed. The window grows from microseconds to the full replication lag.
- **Stop-the-world pauses.** A young-generation pause of 20 to 50 ms, or a long safepoint, between the SELECT and the SET is enough.
- **Expensive loaders.** Say filling the entry takes three queries plus mapping. Then the window is the full loader time.
- **Hot keys.** With thousands of reads per second on one key, some reader is almost always in the middle of a load when a write happens.

### Why not "delete, then update"?

That order is worse. After B deletes, a reader misses. It reads v1, because B has not committed yet. Then it caches v1 *before* B''s update lands. Now the stale value sits in the cache, and no further delete is coming. "Update the DB, then delete the cache" is the right order. It only fails in the rarer interleaving shown above.

### Why not "update the cache instead of deleting"?

Two writers can run at the same time. They may commit in the order W1, W2 but SET in the order W2, W1. Now W1''s value stays cached forever (well, until the TTL). A delete is idempotent and does not care about order. That is why delete-on-write is the default. Write-through updates are only safe if writes are serialized per key, or if the SET is versioned.

## Mitigations compared

| Technique | How it works | Guarantee | Cost / caveat |
|---|---|---|---|
| TTL with jitter | Every key expires, for example 5 min plus up to 10% random | Staleness has an upper limit | Can still be wrong for up to the TTL |
| Delayed double delete | DEL after commit, then DEL again 0.5 to 1 s later | Probabilistic | The delay is a guess; very slow readers slip through |
| Versioned conditional SET | Store a version; Lua only writes if the new one is higher | Values only move forward, per key | Needs a version column |
| Lease / token (memcache style) | A miss gets a token; DEL invalidates it; SET needs a valid token | Stale SET is rejected | Custom protocol, more round trips |
| CDC invalidation | Debezium reads the WAL, a consumer DELs in commit order | Ordered, after commit | Kafka Connect infra, small lag |
| Read from primary on miss | The loader always reads the primary | Removes the replica-lag version of the race | More load on the primary |
| Single-flight loading | Only one loader per key at a time | Fewer loaders running at once | Does not close the race by itself |

## Versioned writes with Lua (strong and cheap)

Keep a version in the row that only goes up. JPA `@Version` works, or a DB-generated `updated_at`. The cache only accepts a value whose version is higher than the one it already holds. Here is the key part. The **writer also records the new version**, instead of only deleting. So a late reader that carries an older version gets rejected.

```lua
-- KEYS[1] = cache key, ARGV[1] = version, ARGV[2] = payload, ARGV[3] = ttl ms
local cur  = redis.call(''HGET'', KEYS[1], ''v'')
local data = redis.call(''HGET'', KEYS[1], ''data'')
local newer = (not cur) or tonumber(ARGV[1]) > tonumber(cur)
-- a real value with the SAME version may replace a tombstone (empty data)
local fillsTombstone = cur and data == '''' and ARGV[2] ~= '''' and tonumber(ARGV[1]) == tonumber(cur)
if newer or fillsTombstone then
  redis.call(''HSET'', KEYS[1], ''v'', ARGV[1], ''data'', ARGV[2])
  redis.call(''PEXPIRE'', KEYS[1], ARGV[3])
  return 1
end
return 0
```

```java
@Service
@RequiredArgsConstructor
public class UserCache {
    private static final RedisScript<Long> SET_IF_NEWER =
            RedisScript.of(new ClassPathResource("lua/set-if-newer.lua"), Long.class);

    private final StringRedisTemplate redis;
    private final UserRepository repo;       // routed to the PRIMARY datasource
    private final ObjectMapper json;

    public UserView get(long id) {
        String key = "user:" + id;
        Object cached = redis.opsForHash().get(key, "data");
        if (cached != null && !cached.toString().isEmpty()) return read(cached.toString());

        User u = repo.findById(id).orElseThrow();
        UserView view = UserView.from(u);
        putIfNewer(key, u.getVersion(), write(view));
        return view;
    }

    /** Runs after commit, e.g. from @TransactionalEventListener(phase = AFTER_COMMIT). */
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onUserUpdated(UserUpdated evt) {
        // Write a tombstone carrying the NEW version instead of a plain DEL:
        // a late reader with an older version can no longer overwrite it.
        putIfNewer("user:" + evt.id(), evt.version(), "");
    }

    private void putIfNewer(String key, long version, String payload) {
        long ttlMs = Duration.ofMinutes(5).toMillis()
                + ThreadLocalRandom.current().nextLong(30_000);   // jitter avoids mass expiry
        redis.execute(SET_IF_NEWER, List.of(key),
                Long.toString(version), payload, Long.toString(ttlMs));
    }
    // read()/write() wrap the ObjectMapper
}
```

The empty payload is a tombstone. Readers treat it as a miss and reload. A reload with the same version as the tombstone is allowed to fill it (that is the `fillsTombstone` branch). A late reader with an older version is rejected. That single rule is what closes the race. So cover it with a unit test against a real Redis (Testcontainers).

## Leases (the memcache paper idea)

Facebook''s "Scaling Memcache at Facebook" paper gives a **lease token** to a client on a miss. A delete on that key invalidates all open leases. So a SET that carries an old token is rejected. Leases also rate-limit loaders. Other clients that miss during an active lease are told to wait a moment and retry. They don''t all stampede the database. In Redis you can get close with `SET lease:user:1 <uuid> NX PX 3000`. Add a Lua script that checks the token on SET and removes the lease on invalidation.

## CDC-driven invalidation

```mermaid
flowchart LR
  APP["Write service"] -->|"UPDATE + COMMIT"| PG[("PostgreSQL WAL")]
  PG --> DBZ["Debezium connector"]
  DBZ --> K[["Kafka topic users.cdc"]]
  K --> INV["Invalidator consumer"]
  INV -->|"DEL or versioned SET"| R[("Redis")]
```

The application stops deleting keys itself. Debezium reads the write-ahead log through a logical replication slot. So it only sees **committed** changes, and in commit order (per partition, when keyed by primary key). What you gain: a crashed app instance cannot "forget" to invalidate. And every other writer triggers invalidation too: batch jobs, migrations, a DBA''s hotfix SQL, another service. What it costs: you run Kafka Connect, and you must monitor the slot (an abandoned slot keeps WAL around and can fill the disk). You also get invalidation lag of tens to hundreds of milliseconds. CDC alone does not close the slow-reader race. So combine it with versions or a second delayed delete.

## Production story

An e-commerce team cached product prices with a 1-hour TTL. During a flash sale they repriced 2,000 SKUs. Support tickets came in. Customers saw the old price on product pages but the new price at checkout, which read the database. The root cause: the catalog loader read from a replica that lagged 1 to 2 seconds under sale load. And the price keys were so hot that some reader was always mid-load during the update. The fix rolled out in three steps. Loaders for price keys switched to the primary. The TTL dropped to 5 minutes with jitter. And price entries moved to versioned SETs using the row version. The checkout path kept reading the source of truth. That is the real lesson: **never make money decisions from a cache**.

## Choosing per key

| Data | Acceptable staleness | Approach |
|---|---|---|
| Avatar, product description | Minutes | TTL + delete-on-write |
| Price shown on a page | Seconds | Versioned SET + primary reads + CDC |
| Inventory count | Near zero | Don''t cache, or treat the cache only as a hint |
| Permissions / entitlements | Seconds, and it matters for security | Versioned + short TTL + explicit revoke event |

## Common follow-ups

- **"Why not a distributed lock around read-and-set?"** It serializes every miss for that key across the whole fleet. It adds a round trip. And it still fails if the lock lease expires during a GC pause. Versions give you the same safety without blocking.
- **"How long should the double-delete delay be?"** Longer than the p99 loader time plus replica lag. Usually that is 500 ms to a few seconds. It depends on tail latencies, and that is exactly why it is only a heuristic.
- **"Does Redis client-side caching help?"** RESP3 client tracking invalidates in-process near caches when Redis changes. It does not touch the DB-to-Redis race.
- **"Can MULTI/WATCH fix it?"** WATCH detects that the key changed between GET and SET inside Redis. So it helps if writers write tombstones. But the DB read still happens outside Redis.
- **"How would you detect stale entries?"** Sample keys on a schedule and compare them with the DB. Emit a mismatch metric. Also count the version rejections from the Lua script.

## Pitfalls

- Caching without any TTL "because we invalidate on write". One missed invalidation then lasts forever.
- Deleting the key inside the DB transaction, before commit. A reader reloads the old value before the commit is visible.
- Using the app''s wall-clock time as the version. Clocks drift between nodes. Use a DB-generated version.
- Giving many keys the same TTL. They expire together and cause a stampede.
- Caching "not found" without a short TTL. Newly created entities then stay invisible.
- Forgetting writers that bypass the app (migrations, admin SQL). CDC would have caught them.
' WHERE slug = 'scn-cache-invalidation-race';
UPDATE interview_questions SET title = 'Circuit Breaker Half-Open Trap: the breaker goes HALF-OPEN and 100 concurrent threads hit it in the same millisecond. What happens?', spoken_answer = 'It depends on one thing. Is half-open a real gate, or just a flag? In a naive version, all hundred threads see the state flip and send their requests at once. The downstream has just restarted. Its caches are cold, its connection pools are empty, and its JIT has not warmed up. So it gets a burst it can''t handle. Those calls fail or time out. The breaker trips back to open, waits, and the same thing happens again. It flaps forever, and the service never gets a chance to recover. A correct half-open state hands out a small, fixed number of permits with an atomic counter. In Resilience4j that setting is permitted number of calls in half open state. With a value of three, three threads win the compare and set. The other ninety-seven get a call not permitted exception right away and go to a fallback. The breaker closes only when the trial calls meet the threshold. I would also do three more things. First, put a timeout on the probes, because a probe that hangs can leave the breaker stuck in half-open. Second, ramp traffic up slowly after closing, for example with a rate limiter or the load balancer''s slow start. Third, randomize the open wait across instances. With fifty pods, each with its own breaker, the whole fleet would otherwise probe in sync.', content = '## TL;DR

The half-open state exists to answer one question cheaply: *has the dependency recovered?* If it lets everybody through, it is no longer a probe. It becomes a **thundering herd**, aimed at the most fragile moment in the downstream''s life: right after a restart or failover. The result is **flapping**. You go OPEN, HALF_OPEN, burst, failures, and OPEN again. The fix has five parts. Put a hard, atomic limit on trial calls. Reject everyone else right away (with a fallback). Add timeouts to the probes. Ramp up slowly after closing. And make sure the fleet does not probe in sync.

## The state machine

```mermaid
stateDiagram-v2
  [*] --> CLOSED
  CLOSED --> OPEN: failure or slow-call rate over threshold
  OPEN --> HALF_OPEN: wait duration elapsed
  HALF_OPEN --> CLOSED: trial calls meet success threshold
  HALF_OPEN --> OPEN: trial calls fail
  note right of HALF_OPEN
    only N permits, others rejected
  end note
```

- **CLOSED**: calls go through. The results are recorded in a sliding window (count-based or time-based).
- **OPEN**: calls are rejected without touching the network. This is the "fail fast" mode. It protects both the caller''s threads and the struggling dependency.
- **HALF_OPEN**: a fixed budget of trial calls is allowed. Their failure rate decides the next state.

## What actually happens with 100 threads

### Naive breaker

```java
// BROKEN: a "half-open" that is only a state flag
if (state == HALF_OPEN || state == CLOSED) {
    return callDownstream();          // all 100 threads pass this check together
}
```

All 100 threads read `HALF_OPEN` in the same millisecond, and all of them call. Say the downstream is a payment provider adapter that just came back. It gets 100 requests while its own database connection pool is still empty and its JIT is cold. Latency spikes. Several calls time out. The failure rate of the trial goes over 50%, and the breaker opens again. After the wait, it all repeats. On dashboards it looks like the downstream "never recovers". In fact, the callers are knocking it over each time.

### Resilience4j

Resilience4j''s `HalfOpenState` holds an `AtomicInteger` of remaining permits. `tryAcquirePermission()` decrements it with a CAS loop. It fails when the count would go below zero. With `permittedNumberOfCallsInHalfOpenState: 3`, you get this:

| Threads | Outcome |
|---|---|
| 3 winners | They make a real call to the downstream; the result is recorded |
| 97 losers | `CallNotPermittedException` right away, no network I/O; the fallback runs |
| After 3 complete | The failure rate is computed over those 3; the breaker moves to CLOSED or OPEN |

The default for that setting is 10. That is often too many for a fragile dependency called from 50 pods (it means 500 probes). Values of 1 to 5 are typical.

```mermaid
sequenceDiagram
  participant T as 100 caller threads
  participant CB as Breaker (HALF_OPEN, 3 permits)
  participant D as Downstream
  T->>CB: tryAcquirePermission x100
  CB-->>T: 3 granted, 97 CallNotPermitted
  CB->>D: 3 trial calls
  D-->>CB: 3 successes
  CB->>CB: transition to CLOSED
```

## Configuration that avoids the trap

```yaml
resilience4j:
  circuitbreaker:
    instances:
      payment:
        slidingWindowType: COUNT_BASED
        slidingWindowSize: 50
        minimumNumberOfCalls: 20            # don''t open on 2 failures out of 3
        failureRateThreshold: 50
        slowCallDurationThreshold: 2s
        slowCallRateThreshold: 60           # hanging is worse than erroring
        waitDurationInOpenState: 20s
        permittedNumberOfCallsInHalfOpenState: 3     # the key setting
        maxWaitDurationInHalfOpenState: 10s          # escape if probes never finish
        automaticTransitionFromOpenToHalfOpenEnabled: false
        recordExceptions:
          - java.io.IOException
          - java.util.concurrent.TimeoutException
        ignoreExceptions:
          - com.acme.payment.InvalidCardException    # business errors aren''t outages
  timelimiter:
    instances:
      payment:
        timeoutDuration: 2500ms
```

Notes on the settings that are not obvious:

- `maxWaitDurationInHalfOpenState` defaults to 0. That means "wait until all permitted calls complete". If a trial call hangs and has no timeout, the breaker stays half-open and rejects everyone with no end. Always pair the breaker with a `TimeLimiter` or with client-level timeouts.
- `automaticTransitionFromOpenToHalfOpenEnabled: false` means the transition happens lazily, on the next call after the wait. With `true`, a scheduler thread does it. This is mostly useful so dashboards show the right state.
- `ignoreExceptions` keeps 4xx-like business errors out of the failure rate. A declined card does not prove that the provider is down.

## Desynchronizing the fleet

Each pod has its own breaker. Say the downstream fails at 12:00:00, and all 50 pods open within the same second with `waitDurationInOpenState: 20s`. Then they all go half-open at about 12:00:20. Even with 3 permits each, that is a synchronized probe of 150 calls. Resilience4j lets you replace the fixed wait with an interval function:

```java
CircuitBreakerConfig config = CircuitBreakerConfig.custom()
    .failureRateThreshold(50)
    .permittedNumberOfCallsInHalfOpenState(3)
    // randomized, growing wait between consecutive OPEN periods
    .waitIntervalFunctionInOpenState(
        IntervalFunction.ofExponentialRandomBackoff(Duration.ofSeconds(10), 1.5, 0.5))
    .build();
```

The randomness spreads the probes out. The exponential part stops you from hammering a downstream that is down for a long time (for example, during a planned maintenance window).

## Ramping up after CLOSED

Say you close the breaker after 3 good probes and then send full traffic at once. That is the second half of the same trap. Your options:

| Technique | Where | Effect |
|---|---|---|
| Rate limiter after the breaker | Caller (Resilience4j `RateLimiter`, raise `limitForPeriod` over time) | The caller controls the ramp |
| Load balancer slow start | Envoy `slow_start_config`, AWS ALB slow start | New or recovered hosts get a growing share |
| Adaptive concurrency limits | Netflix concurrency-limits, Envoy adaptive concurrency | The limit follows observed latency |
| Warm-up in the downstream | Readiness probe passes only after cache, pool, and JIT warm-up | The downstream is ready before anyone probes it |

## Spring Boot usage with a fallback

```java
@Service
public class PaymentClient {
    private final RestClient rest;
    private final PendingChargeOutbox outbox;

    public PaymentClient(RestClient.Builder builder, PendingChargeOutbox outbox) {
        this.rest = builder.baseUrl("https://psp.internal").build();
        this.outbox = outbox;
    }

    @CircuitBreaker(name = "payment", fallbackMethod = "queueForLater")
    @TimeLimiter(name = "payment")
    public CompletableFuture<PaymentResult> charge(ChargeRequest req) {
        return CompletableFuture.supplyAsync(() ->
            rest.post().uri("/charges").body(req).retrieve().body(PaymentResult.class));
    }

    // Called for CallNotPermittedException (OPEN or HALF_OPEN with no permit) and failures
    private CompletableFuture<PaymentResult> queueForLater(ChargeRequest req, Throwable t) {
        outbox.enqueue(req);                           // process when the PSP is back
        return CompletableFuture.completedFuture(PaymentResult.pending(req.id()));
    }
}
```

The fallback must be cheap. It must not call the same dependency. For payments, a common business-level fallback is "Pending, we''ll confirm by email".

## Production story

A team had 40 checkout pods calling a fraud-scoring service. The fraud service ran on 4 pods. After a restart it needed about 60 seconds to become fast (model loading plus cache warm-up). But its readiness probe passed after 10 seconds. After a deploy, all 40 breakers opened. They went half-open 30 seconds later, almost in lockstep, with the default 10 permits. That sent 400 requests to 4 cold pods. The breakers tripped again, and this went on for about 15 minutes. The fixes: permits cut to 2, a randomized exponential open wait, the readiness probe moved behind the warm-up, Envoy slow start turned on for the fraud service cluster, and a fallback that approved low-value orders with a deferred fraud check.

## Common follow-ups

- **"Should breakers be per instance or shared across the fleet?"** Usually per instance. There is no coordination, no single point of failure, and each pod sees its own network path. Shared state (Redis) adds latency and a new dependency. Desynchronize per-instance breakers instead.
- **"Breaker vs retry: in which order?"** Retry inside and breaker outside is common in Resilience4j''s default aspect order (Retry wraps CircuitBreaker by default; check `resilience4j.retry.retryAspectOrder`). Make sure `CallNotPermittedException` is never retried.
- **"Count-based or time-based window?"** Count-based for steady traffic. Time-based for spiky or low traffic, so that old results expire.
- **"What about the service mesh?"** Envoy''s outlier detection ejects bad hosts (a per-host breaker). Its `circuit_breakers` are really concurrency limits. They add to an application breaker with business fallbacks. They do not replace it.

## Pitfalls

- No timeout on trial calls. A hanging probe then pins the breaker in half-open.
- Counting business errors (validation, 404) as failures. The breaker then opens on healthy dependencies.
- Setting `minimumNumberOfCalls` too low. The breaker then opens on a handful of requests at night.
- One breaker for a whole host, when different endpoints have very different health.
- Fallbacks that call the same failing dependency, or that are slow themselves.
- No metrics or alerts on state changes. Flapping stays invisible until users complain.
' WHERE slug = 'scn-circuit-breaker-half-open';
UPDATE interview_questions SET title = 'The Distributed Monolith: 40 microservices with separate repos and pipelines, yet 12 must deploy together for every feature. What went wrong and how do you untangle it?', spoken_answer = 'Separate repos and pipelines are just packaging. Independence comes from boundaries, and here the boundaries are wrong. Most likely the services were cut by technical layer or by table. Think of a customer service, an address service, and a validation service. They should have been cut by business capability. So now every feature cuts across many of them. This usually comes with long synchronous call chains. It comes with a shared library that carries domain models, breaking API changes without versioning, and sometimes a shared database. You pay all the costs of distribution: network latency, partial failure, and harder debugging. And you get none of the independent deploys. To untangle it, I start with data, not opinions. I mine Git and the release history for services that always change together. I pull the call graph and fan-out from distributed tracing. Then I run event storming with the domain experts to find the real bounded contexts. I merge nano-services that always move together. Where services stay separate, I replace runtime lookups with domain events and local read models. I make contracts backward compatible, with consumer-driven contract tests like Pact in CI. And I take business logic out of shared libraries. Finally, team ownership follows the capability. Sometimes the honest outcome is fewer services, or a modular monolith for part of the system.', content = '## TL;DR

A distributed monolith is a system that is **deployed** as many services but **changes** as one. The clearest sign is exactly this scenario: a dozen services that must release in lock-step. The root causes are almost always about coupling, not tooling. Boundaries are drawn around data or layers instead of capabilities. You see synchronous chains, shared domain libraries, shared schemas, and contracts without versions. The cure has a few steps. Measure the coupling. Redraw boundaries around bounded contexts (often by merging services). Switch to async integration where data can be eventually consistent. Enforce backward compatibility with contract tests. And align team ownership with the new boundaries. Microservices are a tool for scaling an organization. If they don''t let teams ship on their own, they are only overhead.

## Symptoms and root causes

| Symptom | Likely root cause | How to confirm |
|---|---|---|
| Lock-step deployments | Breaking API changes, a shared DTO library, no versioning | The release calendar; PRs that touch N repos under the same ticket |
| Long sync chains (A to B to C to D) | Entity/CRUD services instead of capabilities | Trace depth and fan-out per request |
| One feature needs 6 teams | Boundaries by layer or by table | Mapping tickets to repos |
| Shared database | Coupling through the schema | Grep connection strings and DB users across services |
| Cascading outages | Synchronous coupling, no bulkheads | Incident timelines |
| "Common" library bumped every week | Domain logic in shared code | The dependency graph and how often the library changes |
| End-to-end test env always broken | Services can''t be tested alone | CI flakiness, fights over staging |

## How it typically happens

```mermaid
flowchart LR
  UI["Checkout UI"] --> OS["order-service"]
  OS --> CS["customer-service"]
  CS --> AS["address-service"]
  OS --> PS["pricing-service"]
  PS --> DS["discount-service"]
  PS --> TS["tax-service"]
  TS --> AS
  OS --> VS["validation-service"]
  VS --> CS
  OS --> IS["inventory-service"]
  LIB[["shared-domain.jar"]] -.-> OS
  LIB -.-> CS
  LIB -.-> PS
  LIB -.-> VS
```

Say you want to add "gift addresses". You change `Address` in `shared-domain.jar`. Then you change the address, customer, tax, validation, and order services. All of them must agree on the new shape at the same time. That''s one feature, six deploys, and one release train.

The usual origins:

1. **Splitting by noun.** Each table (customer, address, product) became a service. But business behaviors ("place order", "price a basket") span many nouns.
2. **Splitting too early.** Nobody understood the domain yet, so the boundaries froze early guesses.
3. **Reuse over autonomy.** A shared library for the domain model "to avoid duplication" turns every model change into an upgrade for the whole fleet.
4. **Synchronous everything.** REST calls for data that could have been copied over with events.
5. **Conway''s law in reverse.** Teams organized by layer (frontend, backend, DB) build services shaped like layers.

## Step 1: measure coupling

Opinions about boundaries are cheap. Data settles arguments.

- **Change coupling from Git.** For each pair of services, how often do they change in the same week, or under the same ticket key? Tools like `code-maat`, or a simple script over `git log --name-only` across repos, give you a co-change matrix.
- **Runtime coupling from tracing.** OpenTelemetry traces give you the call graph, the call depth, the fan-out per endpoint, and which calls sit on the critical path.
- **Data coupling.** Which services read which tables? Which DTOs show up in which APIs?
- **Deployment coupling.** Check the release notes. Which services always ship together?

A rule of thumb falls out of this: **any pair that changes together more than, say, 60% of the time is a candidate to merge or to re-cut.**

## Step 2: redraw boundaries

Run event storming with domain experts. Lay out domain events ("OrderPlaced", "PaymentCaptured", "ParcelShipped") on a timeline. Then look for the places where the language and the ownership change. Those seams are your bounded contexts. A typical outcome:

| Before (12 services) | After (4 contexts) |
|---|---|
| order, validation, cart | **Ordering** |
| pricing, discount, tax | **Pricing** |
| customer, address, preferences | **Customer** |
| inventory, reservation, warehouse-sync | **Fulfillment** |

Merging is not failure. Give each context one well-structured service, with packages enforced by ArchUnit or Spring Modulith. You keep the internal structure, and you remove network hops and lock-step deploys.

```java
// Spring Modulith: verify module boundaries inside a merged service
@Test
void verifiesModularStructure() {
    ApplicationModules.of(OrderingApplication.class).verify(); // fails on illegal cross-module access
}
```

## Step 3: replace runtime lookups with events

Ordering doesn''t need to call Customer on every request to get a shipping address. Instead, it subscribes to `CustomerAddressChanged` and keeps a local projection of what it needs.

```java
@Component
@RequiredArgsConstructor
class CustomerProjection {
    private final ShippingAddressRepository addresses;   // Ordering''s own table

    @KafkaListener(topics = "customer.events", groupId = "ordering")
    void on(CustomerAddressChanged e) {
        // idempotent upsert keyed by customerId, guarded by event version
        addresses.upsertIfNewer(e.customerId(), e.version(), e.toShippingAddress());
    }
}
```

Now Customer can be down or redeployed, and checkout keeps working. The cost is eventual consistency. That is fine for addresses. It is wrong for something like available credit.

## Step 4: make deployments independent

- **Only backward-compatible changes.** Add fields. Never rename or remove in place (expand and contract).
- **Consumer-driven contract tests** (Pact or Spring Cloud Contract). Consumers publish what they expect. The provider''s CI checks those expectations before merge. `can-i-deploy` checks gate releases.
- **Tolerant readers.** Ignore unknown JSON fields (`FAIL_ON_UNKNOWN_PROPERTIES` turned off, which is Spring Boot''s default).
- **Versioned events**, with a schema registry in `BACKWARD` or `FULL` compatibility mode.
- **Shared libraries only for technical concerns** (logging, tracing, security filters). Version them, and never force everyone to upgrade at the same time.

## Step 5: align teams

Each team owns one context end to end: code, data, on-call, and roadmap. In Team Topologies terms, that is a "stream-aligned" team. If two teams must coordinate for most features, then either the boundary or the team split is wrong.

## Production story

A logistics company had 38 services and a release train every two weeks. The reason: 11 of the services shared a `logistics-model` library. Co-change analysis showed that the shipment, parcel, label, and tracking-number services changed together in 80% of weeks. They were merged into one "Shipping" service with internal modules. The pricing chain (rate-service calling zone-service calling surcharge-service) was folded into a single Pricing context. The other integrations moved to Kafka events with Avro schemas. After two quarters they had 24 services. Each one could deploy on its own, several times a day. Checkout p99 latency dropped by about a third, thanks to fewer hops. And the release train was gone.

## Distributed monolith vs modular monolith vs microservices

| Aspect | Distributed monolith | Modular monolith | Microservices done well |
|---|---|---|---|
| Deploy unit | Many, but coupled | One | Many, independent |
| Network calls | Many, synchronous | In-process | Fewer, often async |
| Failure isolation | Poor (failures cascade) | At the process level | Good, with bulkheads |
| Team autonomy | Low | Medium (shared release) | High |
| Operational cost | High | Low | High |

## Common follow-ups

- **"How do you merge services without a big bang?"** First move the code behind the existing API (one service proxies to the other). Then switch the callers. Then retire the old deployment. Data moves last, often through CDC.
- **"What size should a service be?"** Size it by a bounded context and by one team''s cognitive load. Not by lines of code.
- **"Isn''t duplicating data bad?"** Duplicated projections with a clear owner are fine. The source of truth stays single. Duplicated *logic* in shared libraries is the real problem.
- **"How do you stop it happening again?"** Write architecture decision records for new services. Hold a light review that asks "which team owns it, and what does it do on its own?". And make contract tests a CI gate.

## Pitfalls

- Treating "more services" as progress. Count independent deploys, not repos.
- Splitting the code but keeping one shared schema.
- Replacing synchronous calls with synchronous calls over a message broker (request/reply everywhere).
- A "platform-commons" jar full of domain entities that everyone must upgrade.
- Redrawing boundaries in a workshop without looking at change data and runtime data.
- Forgetting the organization. Boundaries that don''t match team ownership drift back.
' WHERE slug = 'scn-distributed-monolith';
UPDATE interview_questions SET title = 'Debugging Phantom Latency: tracing shows A''s call to B took 500 ms, but B''s own span is only 15 ms. Where did 485 ms go?', spoken_answer = 'The gap is everything between the moment A''s client span starts and the moment B''s server span starts. Plus the same on the way back. So I treat it as a pipeline and check each stage. On A''s side, the most common cause is waiting for a free connection in the HTTP client pool. The client span usually starts before the pool acquire. Next is connection setup when keep-alive isn''t working: DNS, TCP, and a TLS handshake. And there can be hidden retries inside the client library. In the middle there''s the load balancer, an Envoy sidecar on both ends, and maybe a cross-zone hop. On B''s side, before its span begins, the request can sit in the accept backlog. Or it can wait in Tomcat''s queue for a worker thread. And on either JVM, a stop-the-world GC pause freezes everything, including the timers. So does CPU throttling from a Kubernetes CPU limit. To find it, I don''t guess. I check the shape first. Is it every call, only some pods, or only the first call after idle? Then I line up the data at that exact timestamp: pool acquire metrics, Envoy access logs with upstream service time, GC logs, Tomcat thread metrics, and the container''s throttled seconds. Then I instrument the gap for good, for example with a span for connection acquire. So next time, the trace explains itself.', content = '## TL;DR

A client span measures **from the caller''s point of view**. It covers everything from "I decided to call B" to "I have the parsed response". The server span measures **only B''s instrumented handler**. The 485 ms lives in the layers between them. That means client-side queueing and connection setup, the network and proxies, server-side queueing before the handler, and process-wide pauses (GC, CPU throttling) on either side. To diagnose it, line up timestamps across layers. Look at the *shape* of the problem: always, sometimes, after idle, or only on certain pods. To fix it, remove the cause, and add spans for the stages you couldn''t see.

## Anatomy of a client span

```mermaid
sequenceDiagram
  participant A as Service A (client span)
  participant P as A pool / DNS / TLS
  participant E1 as A sidecar
  participant LB as Network / LB
  participant E2 as B sidecar
  participant Q as B accept + Tomcat queue
  participant H as B handler (server span 15 ms)
  A->>P: acquire connection (wait?)
  P->>E1: DNS, TCP, TLS (if new)
  E1->>LB: mTLS, routing
  LB->>E2: cross-AZ hop?
  E2->>Q: wait for worker thread?
  Q->>H: handler starts
  H-->>A: response travels back the same path
```

Any arrow here can hide hundreds of milliseconds.

## Where the time hides

| Location | Cause | Typical size | How to confirm |
|---|---|---|---|
| A: HTTP client pool | All connections are busy; the request waits to lease one | 0 to seconds | Pool pending/acquire metrics (Apache HttpClient 5 `PoolStats`, Reactor Netty `pending.connections`) |
| A: connection setup | DNS, TCP handshake, TLS handshake when keep-alive is broken | 1 to 3 RTTs, plus DNS timeouts of 5 s | Client debug timing, `ssl handshake` events |
| A: hidden retries | The library retries on connect timeout or 503 | Multiples of the timeout | Client logs, retry counters, several server spans per client span |
| A: serialization | Large payload, slow Jackson mapping | ms to tens of ms | Profiler (async-profiler, JFR) |
| Mesh / LB | Envoy queueing, circuit breaker pending, cross-AZ hop | About 1 ms per hop, much more under load | Envoy access logs: `%DURATION%` vs `%RESP(X-ENVOY-UPSTREAM-SERVICE-TIME)%` |
| B: before span | Accept backlog, Tomcat queue, thread starvation | 0 to seconds | `tomcat.threads.busy` vs `max`, `executor.queued` |
| Either JVM | Stop-the-world GC, long safepoint | ms to seconds | GC log (`-Xlog:gc*,safepoint`) |
| Either container | CFS throttling from a CPU limit | Up to about 100 ms per period | `container_cpu_cfs_throttled_seconds_total` |
| Clocks | Skew between hosts | Distorts timestamps | Compare durations, not absolute times |

### Connection pool wait (the usual suspect)

With OpenTelemetry''s HTTP client instrumentation, the client span usually starts when the request runs. The pool lease happens inside that span. Now say A''s pool allows only a few connections per route. Apache HttpClient 5''s `PoolingHttpClientConnectionManager` defaults to 5 per route and 25 in total, which surprises many people. If 200 requests want B at the same time, most of them wait. B sees a healthy 15 ms per request, because it only ever handles five at a time.

```java
@Bean
RestClient bClient(RestClient.Builder builder) {
    var cm = PoolingHttpClientConnectionManagerBuilder.create()
            .setMaxConnTotal(200)
            .setMaxConnPerRoute(100)                       // default per route is tiny
            .setDefaultConnectionConfig(ConnectionConfig.custom()
                    .setConnectTimeout(Timeout.ofMilliseconds(300))
                    .setTimeToLive(TimeValue.ofMinutes(5)) // recycle, but keep-alive
                    .build())
            .build();
    var http = HttpClients.custom()
            .setConnectionManager(cm)
            .setDefaultRequestConfig(RequestConfig.custom()
                    .setConnectionRequestTimeout(Timeout.ofMilliseconds(100)) // fail fast on pool wait
                    .setResponseTimeout(Timeout.ofSeconds(2))
                    .build())
            .build();
    return builder.baseUrl("http://service-b")
            .requestFactory(new HttpComponentsClientHttpRequestFactory(http))
            .build();
}
```

A `connectionRequestTimeout` turns hidden queueing into an error you can see and count. Micrometer can also bind the pool''s gauges.

### TLS and keep-alive

A full TLS 1.3 handshake costs one extra round trip. TLS 1.2 costs two, plus CPU for certificate checks. Inside one AZ that is only a millisecond or two. Across regions, or with a cold JVM (crypto code not yet JIT-compiled), it is much more. Now say keep-alive is broken. Maybe the server sends `Connection: close`. Maybe the server''s idle timeout is shorter than the client''s. Or maybe a proxy closes idle connections at 60 s. Then every call pays the handshake. A telling shape is "the first request after idle is slow".

### GC and CPU throttling

A stop-the-world pause on A, between sending and receiving, inflates A''s client span. A pause on B before the handler starts inflates the gap, while B''s span looks normal. With a Kubernetes CPU limit, the kernel''s CFS quota (default period 100 ms) can stop all of a container''s threads for the rest of the period once the quota is used up. Take a JVM with 20 busy threads and a 2-CPU limit. It uses up its quota in 10 ms and then waits up to 90 ms. This gives latency spikes in round multiples of about 100 ms. It looks exactly like phantom latency.

```text
# GC and safepoint logging (JDK 17/21)
-Xlog:gc*,safepoint:file=/var/log/app/gc.log:time,uptime,level,tags:filecount=5,filesize=20m
```

## A methodical investigation

```mermaid
flowchart TD
  S["Gap between client and server span"] --> Q1{"Every call or some calls?"}
  Q1 -->|"every call"| C1["Check pool size, DNS, TLS per call, sidecar config"]
  Q1 -->|"some calls"| Q2{"Pattern?"}
  Q2 -->|"after idle"| C2["Keep-alive / idle timeout mismatch, cold TLS"]
  Q2 -->|"specific pods"| C3["Noisy neighbour, CPU throttling, bad node, cross-AZ"]
  Q2 -->|"under load"| C4["Pool wait, Tomcat queue, GC pauses"]
  Q2 -->|"periodic spikes"| C5["GC, cron jobs, DNS TTL expiry"]
```

1. **Describe the shape.** Use a percentile heatmap, a per-pod breakdown, and a correlation with traffic.
2. **Pick one slow trace.** Collect every layer''s view of that request by trace id: A''s logs, Envoy access logs on both sides, B''s access log (Tomcat''s `%D` with `server.tomcat.accesslog`), and GC logs.
3. **Subtract.** Does Envoy on B show the request arrived at T+480 ms? Then the time is on A or in the network. Does Envoy say upstream time was 470 ms while B''s span says 15? Then B queued it before the handler.
4. **Confirm with metrics** at that timestamp: pool pending, `tomcat.threads.busy`, `jvm.gc.pause`, throttled seconds.
5. **Instrument the gap**, so it is never invisible again.

## Production story

After a move to Kubernetes, a team saw p99 for an internal call jump from 40 ms to over 400 ms. Meanwhile, the callee''s server spans stayed under 20 ms. Heatmaps showed bands at about 100 ms, 200 ms, and 300 ms. That is the signature of CFS throttling. The caller had a 1-CPU limit and a 200-thread Tomcat pool. On top of that, its GC and ForkJoin threads were sized for 16 CPUs, because someone had set `-XX:ActiveProcessorCount=16` in a shared base image. They removed the CPU limit (and kept a request). They right-sized the GC threads. And they raised the HTTP pool''s per-route maximum. p99 went back to 45 ms.

## Common follow-ups

- **"How do you make the trace show it?"** Add spans or span events for pool acquire, DNS, and TLS (Reactor Netty and OkHttp expose event listeners). Record Tomcat queue time with a filter. It compares the request start to a front-proxy timestamp header such as `X-Request-Start`.
- **"Could clock skew explain it?"** Skew distorts start timestamps. It does not change a duration measured on a single host. A 500 ms client duration is real time on A.
- **"Would virtual threads help?"** They remove Tomcat thread starvation on B. They don''t help with connection pool limits, TLS, GC, or throttling.
- **"Why not just raise timeouts?"** That hides the queueing and uses more resources. Find the queue.

## Pitfalls

- Assuming the callee is fine because its span is fast. Or blaming the network without evidence.
- No timeout on pool acquisition. Queueing then shows up as mystery latency instead of errors.
- Retries set both in the client library and in the mesh. They multiply attempts where you can''t see them.
- CPU limits set far below the JVM''s concurrency, which causes throttling.
- A server idle timeout shorter than the client''s. This causes frequent reconnects and some resets.
- Looking only at averages. Phantom latency is usually a tail problem.
' WHERE slug = 'scn-phantom-latency';
UPDATE interview_questions SET title = 'The Retry Storm: A retries B 3×, B retries C 3×, and B is CPU-exhausted. Why can this take down the whole cluster, and how do you stop it?', spoken_answer = 'Retries multiply across layers. If A tries B three times and B tries C three times, one user request can become nine calls to C. With four layers, it''s eighty-one. Worse, retries fire exactly when the system is weakest. B is out of CPU, so it''s slow. So A''s calls time out, and A retries. That adds more work to B, which makes it even slower. Meanwhile, B keeps working on requests that A already gave up on. Its CPU goes to answers nobody reads. This feedback loop can keep the system down even after the original trigger is gone. That is called a metastable failure. And it spreads to anything that shares B''s nodes, connection pools, or database. To stop it, I retry at one layer only, usually the one closest to the user. Inner services fail fast. I use exponential backoff with full jitter, so retries don''t line up. I cap retries with a budget. For example, retries may be at most ten or twenty percent of normal traffic, like Envoy''s retry budget or gRPC retry throttling. I only retry idempotent, transient failures. I respect 429, 503, and Retry After. I pass deadlines along, so B drops work the caller has abandoned. And on B itself, I add load shedding, plus a circuit breaker on the callers. That way overload gives fast rejections instead of slow timeouts.', content = '## TL;DR

A retry is extra load. You add it to a system that has just told you it''s struggling. Locally it looks harmless ("just three attempts"). But retries at several layers **multiply**. Timeouts turn slowness into more requests. And servers keep computing answers for callers who have already left. The result is a positive feedback loop that can outlast its trigger. The defense is a set of rules that you apply everywhere. Retry at one layer. Back off with jitter. Cap retries with a budget. Retry only what is safe. Respect back-pressure signals. Pass deadlines along. And shed load early on the overloaded service.

## The amplification

```text
1 user request
  A: up to 3 attempts to B
     B: each attempt up to 3 attempts to C
calls reaching C = 3 x 3 = 9
with 4 layers of 3 attempts: 3^4 = 81 calls at the bottom
```

```mermaid
flowchart LR
  U["1 user request"] --> A["A: 3 attempts"]
  A --> B1["B attempt 1"]
  A --> B2["B attempt 2"]
  A --> B3["B attempt 3"]
  B1 --> C1["C x3"]
  B2 --> C2["C x3"]
  B3 --> C3["C x3"]
```

The amplification is worst at the deepest layer. That is often a shared database or a single critical service.

## Why it takes the cluster down

1. **B saturates.** CPU is at 100%. The run queue grows. Every request slows from 50 ms to 2 s.
2. **Callers time out.** A''s timeout is 1 s, so every call now fails and gets retried. The load offered to B roughly triples.
3. **Wasted work.** B keeps processing the timed-out requests. The client is gone, but the CPU is still spent. Useful throughput ("goodput") collapses, even though B is busy.
4. **Synchronized retries.** Fixed delays line up retries from thousands of clients into waves.
5. **Spread.** B''s slowness holds A''s threads and connections, so A''s other endpoints starve (see bulkheads). B''s retries to C push C over the edge. Shared infrastructure (DB, nodes, service mesh) gets worse for unrelated services too.
6. **Metastability.** The trigger goes away (a deploy, a traffic spike, a GC storm). But the retry load alone keeps B above capacity. The system stays down until someone cuts load by hand.

```mermaid
flowchart LR
  S["B slow"] --> T["Callers time out"]
  T --> R["Callers retry"]
  R --> L["More load on B"]
  L --> S
```

## Countermeasures

| Measure | What it fixes | Notes |
|---|---|---|
| Retry at **one** layer | Multiplication | Usually the edge, or the caller nearest the user; inner layers fail fast |
| Exponential backoff + **full jitter** | Synchronized waves | `sleep = random(0, min(cap, base * 2^attempt))` |
| **Retry budget** | Extra load with no limit | Retries are at most 10 to 20% of requests; Envoy `retry_budget`, gRPC `retryThrottling`, Finagle budgets |
| Retry only idempotent, transient errors | Duplicate side effects, pointless retries | Connect failures, 503, 429 with care; never 400/422 |
| Respect `429`/`503` and `Retry-After` | Cooperative back-pressure | The server tells clients when to come back |
| **Deadline propagation** | Wasted work | gRPC deadlines, or a header like `X-Request-Deadline`; B checks it before doing work |
| Circuit breaker on callers | Calls to a clearly failing dependency | Fail fast, use a fallback |
| **Load shedding** on B | Overload that turns into slowness | Reject early with 503 when the queue or concurrency is high |
| Adaptive concurrency limits | Unknown capacity | The limit comes from latency (Netflix concurrency-limits, Envoy adaptive concurrency) |

### Backoff with jitter in Resilience4j

```java
RetryConfig cfg = RetryConfig.custom()
    .maxAttempts(3)                         // 1 call + 2 retries
    .intervalFunction(IntervalFunction.ofExponentialRandomBackoff(
            Duration.ofMillis(100), 2.0, 0.5))  // 100 ms, 200 ms, ... each +/- 50%
    .retryOnException(e -> e instanceof ConnectException
                        || e instanceof HttpServerErrorException.ServiceUnavailable)
    .ignoreExceptions(HttpClientErrorException.class)   // 4xx: our fault, don''t retry
    .failAfterMaxAttempts(true)
    .build();
```

### A simple client-side retry budget

Resilience4j has no built-in budget. So teams either rely on the mesh or write a small token bucket:

```java
/** Allows retries only while retries stay under `ratio` of first attempts. */
public final class RetryBudget {
    private final double ratio;          // e.g. 0.1 = 10 %
    private final int minPerSecond;      // allow a trickle at low traffic
    private final LongAdder requests = new LongAdder();
    private final LongAdder retries = new LongAdder();

    public RetryBudget(double ratio, int minPerSecond) {
        this.ratio = ratio;
        this.minPerSecond = minPerSecond;
        Executors.newSingleThreadScheduledExecutor(Thread.ofVirtual().factory())
                 .scheduleAtFixedRate(this::reset, 1, 1, TimeUnit.SECONDS);
    }

    public void onRequest() { requests.increment(); }

    public boolean tryRetry() {
        long allowed = Math.max(minPerSecond, (long) (requests.sum() * ratio));
        if (retries.sum() >= allowed) return false;   // budget exhausted: fail fast
        retries.increment();
        return true;
    }

    private void reset() { requests.reset(); retries.reset(); }
}
```

In a mesh, Envoy gives you this as config:

```yaml
retry_policy:
  retry_on: "connect-failure,refused-stream,unavailable"
  num_retries: 2
  retry_back_off: { base_interval: 0.05s, max_interval: 1s }
  # cluster-level circuit_breakers.thresholds.retry_budget:
  #   budget_percent: { value: 20.0 }, min_retry_concurrency: 3
```

### Deadline propagation and shedding on B

```java
@Component
public class DeadlineFilter extends OncePerRequestFilter {
    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, FilterChain chain)
            throws ServletException, IOException {
        String header = req.getHeader("X-Request-Deadline");     // epoch millis set by caller
        if (header != null && System.currentTimeMillis() > Long.parseLong(header)) {
            res.sendError(504, "deadline exceeded before processing");  // don''t waste CPU
            return;
        }
        chain.doFilter(req, res);
    }
}
```

Combine this with a concurrency limit. Use a Resilience4j `Bulkhead` with `maxWaitDuration: 0`, or keep Tomcat''s `server.tomcat.accept-count` small. Then extra requests are rejected in microseconds instead of waiting in a queue for seconds.

## Production story

Picture a ride-hailing style system. The mobile app retried 3 times. The API gateway retried 2 times. The trip service retried 3 times to a pricing service. And the JDBC driver retried on connection failure. A pricing deploy had a slow cache warm-up, so pricing took 3 s for a minute. Total amplification at pricing was up to 18 calls per user action. Pricing''s CPU stayed pinned long after the warm-up finished. The team had to scale pricing to 4x. They also turned off the mobile app''s retries for a while with a feature flag. Postmortem actions: retries removed from the gateway and the trip service, the client SDK switched to full-jitter backoff with a budget, pricing added deadline checks and load shedding, and dashboards got a "retry ratio" panel per service.

## Common follow-ups

- **"Which layer should retry?"** The one with the most context. Usually that is the edge (it knows the user is still waiting) or the direct caller of a flaky dependency. But not both.
- **"Are retries ever good?"** Yes, for truly transient blips (a pod restart, a dropped connection). Budgets keep them cheap in the good case and harmless in the bad case.
- **"Full jitter vs equal jitter?"** Full jitter spreads load best. Equal jitter guarantees a minimum wait. Both beat fixed delays.
- **"What about non-idempotent calls?"** Use idempotency keys so retries are safe. Or don''t retry.
- **"How do you detect a retry storm?"** Watch the ratio of attempts to unique requests per edge. It rises while the success rate falls. Also, the request rate to the deepest service is far above user traffic.

## Pitfalls

- Retries set at the HTTP client, the framework, the mesh, and the SDK, all at once.
- Inner layers with longer timeouts than outer ones. Inner work then goes on after the outer caller gave up.
- Retrying on every exception, including validation errors and `CallNotPermittedException`.
- Fixed retry delays with no jitter.
- Autoscaling as the only defense. New pods take minutes, while the storm takes seconds.
- No metric for retry counts, so you can''t see the amplification.
' WHERE slug = 'scn-retry-storm';
UPDATE interview_questions SET title = 'Saga Rollback Failures: what happens if a compensating transaction itself fails or times out?', spoken_answer = 'You can''t roll back a compensation. So compensations must be designed to succeed in the end. First, they are idempotent. A refund sent twice with the same idempotency key gives one refund, so a retry is always safe. Second, they are retried with exponential backoff and jitter, because most failures are short lived: a timeout, a deploy, a rate limit. Third, the orchestrator saves the saga state. If the orchestrator crashes, it picks up where it stopped. That is exactly what a workflow engine like Temporal, or a state table, gives me. Timeouts need special care. A call that timed out may have actually worked. So before I retry, I check the real status using the idempotency key. If the retries run out, the saga moves to a compensation failed state. The message goes to a dead letter queue. An alert pages someone, with a runbook and an ops tool to fix it by hand. Just as important is needing fewer compensations. I order the steps around a pivot transaction. Risky steps that can fail come first. After the pivot, there are only steps that are retried until they succeed. That is called forward recovery. And I use semantic locks, like a pending status, so nobody acts on half-finished state while the saga runs.', content = '## TL;DR

A saga replaces one distributed ACID transaction with a series of local transactions. Each one has a **compensating action** that undoes it in business terms. Compensations are business operations (refund, release, cancel), not database rollbacks. They can fail for the same reasons as any remote call. There is no "undo the undo". So the design goal is that **compensations succeed in the end**. They are idempotent, retried with backoff, driven by durable state, and they check the real status after a timeout instead of repeating blindly. When automation runs out, the saga must stop in a clear, visible state that humans can resolve. The best sagas are also *structured* so that late steps never need compensation.

## Anatomy of an order saga

| Step | Service | Action | Compensation | Type |
|---|---|---|---|---|
| 1 | Order | Create order `PENDING` | Mark `CANCELLED` | Compensatable |
| 2 | Inventory | Reserve items | Release the reservation | Compensatable |
| 3 | Payment | Authorize the card | Void the authorization | Compensatable |
| 4 | Payment | **Capture** | (refund, which is costly) | **Pivot** |
| 5 | Shipping | Create shipment | None; retry until it succeeds | Retriable |
| 6 | Order | Mark `CONFIRMED` | None; retry until it succeeds | Retriable |

The **pivot** is the point of no return. Steps before it can be compensated. Steps after it must be retriable, because the business has committed. Put the steps most likely to fail (stock checks, fraud checks, credit limits) *before* the pivot.

```mermaid
stateDiagram-v2
  [*] --> Running
  Running --> Completed: all steps done
  Running --> Compensating: step before pivot failed
  Compensating --> Compensating: retry with backoff
  Compensating --> Cancelled: all compensations done
  Compensating --> CompensationFailed: retries exhausted
  CompensationFailed --> ManualReview: DLQ and alert
  ManualReview --> Cancelled: operator resolves
  Running --> ForwardRecovery: step after pivot failed
  ForwardRecovery --> Completed: retried until success
```

## Why compensations fail

| Failure | Example | Right response |
|---|---|---|
| Transient | The PSP returns 503, a network timeout, a pod restart | Retry with backoff and jitter |
| Ambiguous timeout | Void request sent, no response came back | Check status by idempotency key before retrying |
| Business rejection | Refund refused because the authorization already expired | Often success in disguise; treat it as done |
| Semantic conflict | A later step already used the reservation | Needs a different compensation, or a human |
| Permanent bug | The compensation code throws an NPE | Stop, alert, fix, then resume |
| Orchestrator crash | The process dies in the middle of compensating | Resume from the saved state |

## Principles in practice

### 1. Idempotent compensations

```java
@Service
@RequiredArgsConstructor
class PaymentCompensations {
    private final PspClient psp;

    /** Safe to call any number of times for the same saga. */
    public VoidResult voidAuthorization(UUID sagaId, String authId) {
        String key = "void-" + sagaId;                 // stable idempotency key per saga+step
        return switch (psp.getAuthorizationStatus(authId)) {
            case VOIDED, EXPIRED -> VoidResult.ALREADY_DONE;   // goal state reached
            case CAPTURED -> VoidResult.NEEDS_REFUND;          // wrong compensation, escalate
            case AUTHORIZED -> psp.voidAuthorization(authId, key);
        };
    }
}
```

The status check makes the operation **convergent**. It moves toward a goal state instead of sending commands blindly.

### 2. Durable orchestration with retries

A workflow engine saves every step. So retries survive restarts, and the code reads top to bottom. Here is an example with Temporal''s Java SDK:

```java
public class OrderSagaImpl implements OrderSaga {
    private final PaymentActivities payment = Workflow.newActivityStub(PaymentActivities.class,
        ActivityOptions.newBuilder()
            .setStartToCloseTimeout(Duration.ofSeconds(10))
            .setRetryOptions(RetryOptions.newBuilder()
                .setInitialInterval(Duration.ofSeconds(1))
                .setBackoffCoefficient(2.0)
                .setMaximumInterval(Duration.ofMinutes(5))
                .setMaximumAttempts(20)                  // then fail into manual review
                .setDoNotRetry(InvalidOrderException.class.getName())
                .build())
            .build());
    // inventory, shipping stubs omitted

    @Override
    public void placeOrder(Order order) {
        Saga saga = new Saga(new Saga.Options.Builder().setParallelCompensation(false).build());
        try {
            String resId = inventory.reserve(order);
            saga.addCompensation(inventory::release, resId);

            String authId = payment.authorize(order);
            saga.addCompensation(payment::voidAuthorization, order.sagaId(), authId);

            payment.capture(authId);          // pivot: after this, only forward recovery
            shipping.createShipment(order);   // retried until success
        } catch (ActivityFailure e) {
            try {
                saga.compensate();            // runs registered compensations in reverse
            } catch (Exception compensationError) {
                markCompensationFailed(order, compensationError);   // explicit state + alert
                throw compensationError;
            }
            throw e;
        }
    }
}
```

Without Temporal, you build the same idea yourself. You need a `saga_instance` table (`saga_id`, `state`, `current_step`, `attempts`, `next_attempt_at`, `last_error`). You need a scheduler that picks due rows with `FOR UPDATE SKIP LOCKED`. And you need the outbox pattern for the commands it sends.

### 3. Timeouts are not failures

If a void times out, the PSP may have voided it anyway. Retrying with the **same idempotency key** is safe if the provider supports keys. If not, check the status first. Never make a new key for each attempt. That turns a retry into a second operation.

### 4. When retries run out

- Save `COMPENSATION_FAILED` with the error and with the steps that did and did not finish.
- Publish to a DLQ topic, or to a "stuck sagas" table that an ops UI reads.
- Alert with a link to the runbook. Typical operator actions: retry now, mark the step as done (after checking by hand), or apply another compensation (refund instead of void).
- Report on the age and count of stuck sagas. A growing number is an incident.

### 5. Semantic locks and countermeasures

While a saga runs, records are `PENDING` or `RESERVED`. Other flows treat them that way: a pending order can''t be shipped, and reserved stock isn''t sold twice. This is how sagas stand in for isolation. Without it, other transactions read in-between state (the "dirty read" problem of sagas).

### 6. Natural safety nets

Many real-world compensations have a built-in expiry. Card authorizations lapse after some days. Inventory reservations can carry a TTL. Hotel holds expire. Design reservations with TTLs. Then a failed compensation turns into a delayed one.

## Orchestration vs choreography for compensation

| Aspect | Orchestration | Choreography |
|---|---|---|
| Who triggers compensation | The orchestrator, explicitly | Services react to failure events |
| Visibility of state | One place | Spread across services |
| Handling compensation failure | Central retries and DLQ | Each service retries; "stuck" sagas are harder to see |
| Coupling | The orchestrator knows all steps | Services know events |
| Good for | Long business flows with many steps | Short flows with few participants |

## Production story

A travel booking platform reserved a flight, a hotel, and a car, and then charged the customer. When the car provider rejected the booking, compensations cancelled the hotel and the flight. But the hotel provider was having an outage, and its cancel API timed out. The original code treated the timeout as success and marked the saga cancelled. Later, customers were billed no-show fees. The fix had three parts. Cancellation became an idempotent operation that checks status first. The saga waited in `COMPENSATING`, with retries, for up to 24 hours. Anything still not cancelled went to an ops queue with the provider''s reference. They also reordered the saga, so the car (the provider most likely to fail) was booked first.

## Common follow-ups

- **"Can compensations run in parallel?"** Yes, if they are independent. It makes recovery shorter. Run them in reverse order when later steps depend on earlier ones.
- **"What if a compensation would itself need compensating?"** That''s a design smell. Keep compensations simple, idempotent, and based on a goal state.
- **"How do you test this?"** Inject faults into each step and each compensation (timeouts, 500s, duplicates). Also run replay tests in the workflow engine.
- **"What do you tell the customer?"** Model it in the domain. "Order cancelled, refund in progress" is a real, valid state.

## Pitfalls

- Treating a timeout as success or as failure without checking.
- A new idempotency key for each retry.
- Saga state kept in memory, which disappears on restart.
- Putting the riskiest step after the pivot.
- Endless retries with no alert. Stuck sagas pile up quietly.
- No semantic locks, so other flows act on half-done sagas.
' WHERE slug = 'scn-saga-compensation-failure';
UPDATE interview_questions SET title = 'Shared Database vs Joins: after splitting the monolith, developers can''t JOIN across domains for reports and complex API responses. How do you aggregate cross-service data?', spoken_answer = 'The tempting answer is to let services read each other''s tables again. But that brings back the coupling we split the monolith to escape. Every schema change could break another team. So I pick a pattern for each use case. For detail views that need a few records, like an order page with the customer name and payment status, I use API composition. A BFF or an aggregator calls the owning services in parallel and joins the data in memory. It''s simple and always fresh. But latency is set by the slowest call. So I need timeouts and a plan for partial failure, for example showing the order without the payment badge. Now take anything that filters, sorts, or pages across domains, like searching orders by customer region and payment status. Composition breaks down there. So I build a CQRS read model. Each service publishes domain events, or I capture changes with CDC. A query service projects them into a denormalized table, or an Elasticsearch index, designed for exactly those queries. It''s eventually consistent. So I agree on the acceptable lag with the business, and I expose it as a metric. For analytics and reporting, the cleanest option is CDC into a warehouse like BigQuery, Snowflake, or ClickHouse. That way heavy queries never touch the operational databases.', content = '## TL;DR

Losing `JOIN` is the price of database-per-service. You pay it on purpose. In return, each service can change its schema, scale its store, and deploy alone. So how do you answer cross-domain reads? You move **data** to where the query runs. You don''t move **queries** into other teams'' databases. Use **API composition** for small, fresh lookups by key. Use **CQRS read models** (fed by events or CDC) for cross-domain queries that filter, sort, and page. Use **local projections** when one service keeps needing a slice of another''s data. And use a **data warehouse** for reporting. Each one trades freshness, complexity, and cost in a different way. A mature system uses all of them.

## Why not just share the database?

| Problem | Effect |
|---|---|
| Schema coupling | Renaming a column in Customer breaks Order''s queries; deploys must be coordinated |
| Hidden contracts | Nobody knows who reads which table; changes become risky |
| Performance coupling | A reporting query on Order''s tables slows down checkout |
| Ownership confusion | Two services writing the same table create conflicting rules |
| Scaling limits | You can''t move Customer to a different engine or shard it on its own |

A softer compromise is a read-only replica, or a set of published **views** owned by the providing team (the view is the contract). But it still couples deployments and engines. Treat it as a step on the way, not the end state.

## Option 1: API composition

```mermaid
sequenceDiagram
  participant UI as Web UI
  participant BFF as Order BFF
  participant O as Order svc
  participant C as Customer svc
  participant P as Payment svc
  UI->>BFF: GET /orders/42/details
  BFF->>O: GET /orders/42
  O-->>BFF: order (customerId, paymentId)
  par in parallel
    BFF->>C: GET /customers/7
    BFF->>P: GET /payments/91
  end
  C-->>BFF: customer
  P-->>BFF: timeout
  BFF-->>UI: order + customer, payment "unavailable"
```

```java
@Service
@RequiredArgsConstructor
public class OrderDetailsComposer {
    private final OrderClient orders;
    private final CustomerClient customers;
    private final PaymentClient payments;

    public OrderDetails get(long orderId) throws InterruptedException {
        Order order = orders.get(orderId);
        // Java 21 structured concurrency (preview in 21; API shape changed in later releases)
        try (var scope = new StructuredTaskScope<Object>()) {
            var customer = scope.fork(() -> customers.get(order.customerId()));
            var payment  = scope.fork(() -> payments.get(order.paymentId()));
            scope.joinUntil(Instant.now().plusMillis(300));          // overall budget
            return new OrderDetails(order,
                    resultOrNull(customer),                           // partial results allowed
                    resultOrNull(payment));
        } catch (TimeoutException e) {
            return new OrderDetails(order, null, null);
        }
    }

    private static <T> T resultOrNull(StructuredTaskScope.Subtask<T> t) {
        return t.state() == StructuredTaskScope.Subtask.State.SUCCESS ? t.get() : null;
    }
}
```

If structured concurrency isn''t available, use `CompletableFuture.allOf` on a virtual-thread executor with `orTimeout`. It does the same job.

**Good for:** detail pages, small result sets, and data that must be current.
**Breaks down when:** the query filters on another service''s data, like "orders where customer tier is GOLD". You''d have to fetch everything and filter in memory. It also breaks when lists cause N+1 calls. Batch endpoints (`GET /customers?ids=1,2,3`) help with lists, but not with filters.

## Option 2: CQRS read model

```mermaid
flowchart LR
  O["Order svc"] -->|"OrderPlaced"| K[["Kafka"]]
  C["Customer svc"] -->|"CustomerUpdated"| K
  P["Payment svc"] -->|"PaymentCaptured"| K
  K --> Q["order-view projector"]
  Q --> V[("order_view, denormalised")]
  Q --> ES[("Elasticsearch index")]
  API["Search / reporting API"] --> V
  API --> ES
```

The projector owns a table shaped for the queries:

```sql
CREATE TABLE order_view (
    order_id        BIGINT PRIMARY KEY,
    placed_at       TIMESTAMPTZ NOT NULL,
    status          TEXT NOT NULL,
    total_cents     BIGINT NOT NULL,
    customer_id     BIGINT NOT NULL,
    customer_name   TEXT,
    customer_region TEXT,
    payment_status  TEXT,
    order_version   BIGINT NOT NULL DEFAULT 0,
    customer_version BIGINT NOT NULL DEFAULT 0
);
CREATE INDEX ON order_view (customer_region, payment_status, placed_at DESC);
```

```java
@Component
@RequiredArgsConstructor
class OrderViewProjector {
    private final JdbcClient jdbc;

    @KafkaListener(topics = "customer.events", groupId = "order-view")
    void on(CustomerUpdated e) {
        // fan-out update: one customer change touches all their orders, ignore stale versions
        jdbc.sql("""
                UPDATE order_view
                   SET customer_name = :name, customer_region = :region, customer_version = :v
                 WHERE customer_id = :id AND customer_version < :v
                """)
            .param("name", e.name()).param("region", e.region())
            .param("v", e.version()).param("id", e.customerId())
            .update();
    }
    // OrderPlaced -> INSERT ... ON CONFLICT (order_id) DO UPDATE ... WHERE order_version < :v
}
```

Design points:

- **Idempotent upserts with a version guard.** Events arrive at least once, and maybe out of order across topics.
- **Rebuildable.** Keep enough event history (compacted topics, or a replay from the source with a CDC snapshot) to rebuild the view from scratch when its shape changes.
- **Lag as a metric.** Track consumer lag and "now minus last event time" for each source. Where it matters, show "updated a few seconds ago" in the UI.
- **Read-your-writes.** After a user action, the UI can read the command side for that one record. Or it can wait until the projection reaches a given version.

## Option 3: local projections

Say Order needs the customer''s shipping address on every order. Then it keeps its own small copy, updated from `CustomerAddressChanged` events. This is the same pattern as a read model. But it lives inside the consuming service and holds only the fields it needs.

## Option 4: warehouse for reporting

CDC (Debezium) or event streams land in BigQuery, Snowflake, ClickHouse, or a lakehouse. dbt models build the cross-domain joins. Latency of minutes to hours is fine for BI. And heavy queries never touch the OLTP systems. Data contracts (schemas and ownership for the published tables) stop the warehouse from turning into a new shared-database coupling.

## Choosing

| Need | Freshness | Pattern |
|---|---|---|
| Detail page, a few entities | Real time | API composition |
| List with cross-domain filters, sorting, paging | Seconds are OK | CQRS read model |
| Full-text search across domains | Seconds are OK | Read model in Elasticsearch/OpenSearch |
| A service needs another domain''s data all the time | Seconds are OK | Local projection |
| Monthly revenue by region and channel | Minutes to hours | Warehouse |
| Strong consistency across domains | Immediate | Rethink the boundaries; maybe it belongs in the same service |

## Production story

A marketplace split its monolith. Its back-office "orders" screen lets staff filter by seller country, payment status, and date, and sort by amount. The team rebuilt it with API composition. It fetched 500 orders, then called the seller and payment services for each page. It took 6 to 9 seconds. And it timed out every time the payment service deployed. So the team built an `order_view` in Postgres, fed by Kafka events from three services, with a composite index that matched the main filters. The screen dropped to about 100 ms. Payment deploys no longer affected it. Projection lag (p99 under 2 seconds) was shown in the UI header. Finance reports moved to the warehouse, so the read model stayed small.

## Common follow-ups

- **"How do you handle the first load of a read model?"** Take a snapshot with CDC (Debezium initial snapshot) or a backfill endpoint. Then switch to streaming from the snapshot''s offset.
- **"What if events arrive out of order?"** Keep a version per aggregate and ignore older versions. Key Kafka messages by aggregate id, so order holds per entity.
- **"Who owns the read model?"** The team that owns the use case (often the BFF or a query service). Not the source services.
- **"Isn''t GraphQL federation the answer?"** Federation is API composition with nicer tooling. It has the same limits on cross-domain filtering.

## Pitfalls

- Bringing back a shared database "just for reports", and then slowly letting writes in too.
- Composition without timeouts or partial-result handling. One service goes down and the page breaks.
- N+1 calls when composing lists.
- Projections without idempotency or versioning. They drift quietly.
- No way to rebuild a read model after a bug.
- Hiding eventual consistency from the business instead of agreeing on it together.
' WHERE slug = 'scn-shared-database-joins';
UPDATE interview_questions SET title = 'Cascading latency: Service A calls B (healthy) and C (hanging). Endpoints that only use B start timing out. Why?', spoken_answer = 'Because the endpoints share resources, even though they call different dependencies. A has one pool of request threads. In Tomcat that is two hundred by default. And maybe it has one HTTP client connection pool. Calls to C hang. Each one holds a request thread until a long timeout, or forever if nobody set one. Little''s law makes it clear. Concurrency equals arrival rate times time in the system. If C calls normally take fifty milliseconds and now take thirty seconds, the threads needed for that traffic go up six hundred times. Within seconds, all two hundred threads are parked, waiting on C. Requests that only need B can''t even get a thread. So they queue and time out too. One bad dependency has taken down unrelated endpoints. The fix is the bulkhead pattern. I isolate resources per dependency: a semaphore or a small thread pool for C, and a separate connection pool. Then C can only use up its own compartment, and extra calls are rejected right away. Next, I set strict timeouts on every client: connect, pool acquire, and read. I size them from C''s real latency. A circuit breaker that counts slow calls makes calls to C fail fast once it''s clearly broken. And load shedding at the edge protects the rest. Virtual threads make threads cheap. But connections and downstream capacity still need bulkheads.', content = '## TL;DR

Failures spread through **shared, limited resources**: request threads, HTTP connection pools, database connections, CPU, and memory. A hanging dependency doesn''t fail. It *holds* resources. Little''s law says that holding time multiplied by arrival rate gives the number of resources tied up. So a dependency that goes from 50 ms to 30 s ties up 600 times as many threads. Once the shared pool is full, every endpoint suffers. Here are the four tools. **Bulkheads** split resources, so one dependency can only sink its own compartment. **Timeouts** cap the holding time. **Circuit breakers** stop calling a dependency that is clearly broken. And **load shedding** rejects early instead of queueing.

## How the cascade unfolds

```mermaid
flowchart LR
  subgraph A["Service A: Tomcat pool, 200 threads"]
    E1["/orders (uses B)"]
    E2["/reports (uses C)"]
  end
  E1 --> P(("shared pool"))
  E2 --> P
  P --> B["B: healthy, 20 ms"]
  P --> C["C: hanging"]
```

Here is a timeline with 100 req/s to `/reports` and 400 req/s to `/orders`:

| Time | Event |
|---|---|
| t0 | C starts hanging (a DB lock, a GC death spiral, a network blackhole) |
| t0 + 2 s | 200 `/reports` requests are in flight, all parked in socket reads to C |
| t0 + 2 s | The Tomcat pool is full; new connections wait in the accept queue (`accept-count`, default 100) |
| t0 + 3 s | The accept queue is full; `/orders` requests time out at the load balancer, even though B is fine |
| t0 + 30 s | The first C calls hit a 30 s read timeout; threads are freed and new `/reports` calls take them at once |

Little''s law: in-flight = rate x latency. For `/reports`: 100 req/s x 30 s = 3,000 requests at the same time, against 200 threads. No pool size fixes that. Only limits on concurrency and latency do.

## Where the shared resources are

| Resource | Default (Spring Boot 3 / common libs) | How C uses it up |
|---|---|---|
| Tomcat worker threads | `server.tomcat.threads.max=200` | Requests parked on C |
| Tomcat accept queue | `server.tomcat.accept-count=100` | Fills up once the threads are gone |
| HTTP client connections | Apache HttpClient 5: 5 per route, 25 total | One pool shared across hosts, if the total is the limit |
| `@Async` / `CompletableFuture` default executor | The shared common pool | Blocking calls to C starve everyone |
| JDBC pool (HikariCP) | `maximumPoolSize=10` | Holding a DB connection while calling C |
| Memory | Heap | Queued requests and buffered responses |

That last JDBC row is a classic. A `@Transactional` method that calls C over HTTP holds a database connection for the whole hang. So the DB pool dies too, and with it every endpoint that uses the DB.

## Fix: compartments

```mermaid
flowchart LR
  subgraph A2["Service A with bulkheads"]
    E3["/orders"] --> BB["B compartment: 100 permits, own conn pool"]
    E4["/reports"] --> CB["C compartment: 20 permits, fail fast"]
  end
  BB --> B2["B"]
  CB --> C2["C (hanging)"]
```

| Resource | Bulkhead technique |
|---|---|
| Threads / concurrency | A Resilience4j `Bulkhead` (semaphore) or `ThreadPoolBulkhead` per dependency |
| HTTP connections | A separate `HttpClient`/connection manager per downstream, with its own limits |
| Database | Separate Hikari pools for OLTP and reporting; never hold a connection across remote calls |
| Deployment | Separate deployments or node pools for critical and batch traffic |
| Tenants | Concurrency limits per tenant, so one tenant can''t starve the others |

### Resilience4j configuration

```yaml
resilience4j:
  bulkhead:
    instances:
      serviceC:
        maxConcurrentCalls: 20      # C can never hold more than 20 request threads
        maxWaitDuration: 0          # reject immediately when full (no hidden queue)
  timelimiter:
    instances:
      serviceC:
        timeoutDuration: 800ms      # about p99 of C x 1.5
  circuitbreaker:
    instances:
      serviceC:
        slowCallDurationThreshold: 500ms
        slowCallRateThreshold: 50   # hanging counts as failure
        failureRateThreshold: 50
        waitDurationInOpenState: 15s
        permittedNumberOfCallsInHalfOpenState: 3
```

```java
@Service
@RequiredArgsConstructor
public class ReportService {
    private final RestClient cClient;   // dedicated client and pool for C

    @Bulkhead(name = "serviceC", fallbackMethod = "reportUnavailable")
    @CircuitBreaker(name = "serviceC", fallbackMethod = "reportUnavailable")
    public Report fetch(long id) {
        return cClient.get().uri("/reports/{id}", id).retrieve().body(Report.class);
    }

    private Report reportUnavailable(long id, Throwable t) {
        // BulkheadFullException, CallNotPermittedException, timeouts all land here
        return Report.unavailable(id);
    }
}
```

### Dedicated client with hard timeouts

```java
@Bean
RestClient cClient(RestClient.Builder builder) {
    var cm = PoolingHttpClientConnectionManagerBuilder.create()
            .setMaxConnTotal(20).setMaxConnPerRoute(20)          // matches the bulkhead
            .setDefaultConnectionConfig(ConnectionConfig.custom()
                    .setConnectTimeout(Timeout.ofMilliseconds(200))
                    .setSocketTimeout(Timeout.ofMilliseconds(800))
                    .build())
            .build();
    var http = HttpClients.custom().setConnectionManager(cm)
            .setDefaultRequestConfig(RequestConfig.custom()
                    .setConnectionRequestTimeout(Timeout.ofMilliseconds(50))   // pool acquire
                    .setResponseTimeout(Timeout.ofMilliseconds(800))
                    .build())
            .build();
    return builder.baseUrl("http://service-c")
            .requestFactory(new HttpComponentsClientHttpRequestFactory(http))
            .build();
}
```

Three timeouts matter. **Connect** covers the case where C''s host is unreachable. **Pool acquire** covers the case where our own compartment is full. **Read/response** covers the case where C accepted the call but hangs. A missing read timeout is the most common cause of this incident. Many clients default to infinite.

## Semaphore vs thread-pool bulkhead

| Aspect | Semaphore `Bulkhead` | `ThreadPoolBulkhead` |
|---|---|---|
| Runs on | The caller''s thread | A separate executor |
| Overhead | Very low | Thread hand-off, context propagation |
| Timeout of a blocking call | Needs client timeouts | The caller can stop waiting via `TimeLimiter`; the worker may keep running |
| With virtual threads | A natural fit | Mostly not needed |
| Use when | It''s the default choice | You need async isolation from the caller''s thread |

## What changes with virtual threads?

Turn on `spring.threads.virtual.enabled=true` (Spring Boot 3.2+ on Java 21). Now Tomcat runs each request on a virtual thread. So "all 200 threads are blocked" mostly goes away, because thousands of parked virtual threads are cheap. But the cascade just moves somewhere else:

- Unlimited concurrency to C now means thousands of open connections, or a used-up connection pool. Plus memory for every request in flight.
- C gets hit harder, which delays its recovery.
- Shared pools (JDBC, HTTP) are still limited. A virtual thread that holds a Hikari connection while it waits on C still starves the DB pool.
- On JDK 21 to 23, blocking inside `synchronized` can pin the carrier thread. JDK 24 (JEP 491) removed most of that pinning.

So the bulkhead becomes a **semaphore on concurrency** instead of a thread pool. But you still need it.

## Production story

An insurance quote API called a pricing engine and a legacy document service that made PDFs. The document service''s database ran a long vacuum, and calls started to hang. The RestTemplate had no read timeout. Within 40 seconds, all Tomcat threads were stuck in socket reads. The quote endpoint never called the document service. Yet it returned 504s from the load balancer for 25 minutes, until the pods were restarted. Thread dumps (`jcmd <pid> Thread.print`) showed 200 threads in `SocketInputStream.socketRead0` under the document client. The fixes: timeouts on every client, a 15-permit bulkhead and a dedicated pool for documents, PDF generation made async (respond with a link, generate later), and a dashboard of in-flight calls per dependency.

## Common follow-ups

- **"How do you size a bulkhead?"** Use Little''s law with C''s healthy p99 and the expected peak rate, plus some headroom. For example, 50 req/s x 0.2 s = 10 at once, so 15 to 20 permits.
- **"Bulkhead vs rate limiter?"** A bulkhead limits concurrency (calls in flight). A rate limiter limits rate (calls per second). Hangs are a concurrency problem.
- **"How do you spot this in production?"** Thread dumps grouped by stack, Tomcat busy-thread gauges, and in-flight metrics per dependency (Resilience4j exports `available_concurrent_calls`).
- **"Where else do bulkheads apply?"** Kafka consumers (separate consumer groups for slow handlers), schedulers, and pools per tenant.

## Pitfalls

- Clients with no read timeout (still common with hand-built HTTP clients).
- One shared HTTP client for every downstream, with a global connection limit.
- Calling remote services inside `@Transactional`, which holds a DB connection.
- Bulkheads with a long `maxWaitDuration`. That just brings queueing back.
- Timeouts longer than the caller''s own timeout. Work then goes on after nobody is waiting.
- Assuming virtual threads removed the need for isolation.
' WHERE slug = 'scn-thread-pool-exhaustion-bulkhead';
UPDATE interview_questions SET title = 'Zero-Downtime Schema & API Evolution: rename a required field in an event/REST payload used by 15 downstream services you don''t control.', spoken_answer = 'I never rename in place. A rename is a remove plus an add, and the remove breaks every consumer at once. I use expand and contract. In the expand phase, I add the new field and keep filling the old one with the same value. So every existing consumer keeps working, and new code can switch over. That change is backward compatible. I prove it in CI, with the schema registry''s compatibility check for Avro or Protobuf events, and an OpenAPI diff for REST. Then comes the migrate phase. I mark the old field as deprecated in the schema. I announce a timeline. I send Deprecation and Sunset headers on REST. Most important, I find out who still reads it. For REST, I can log which clients still request it or depend on it. For events, I can''t see reads. So I rely on consumer-driven contracts, a consumer registry, or asking each team to confirm. Only when usage is zero do I contract. I stop writing the old field and remove it from the schema. Events have a twist. Old messages in the topic still contain the old field, and consumers may replay them. So readers must handle both for the retention period. Or I publish a v2 topic next to v1. If I can''t find the consumers at all, I keep both fields much longer, or run a v2 API in parallel.', content = '## TL;DR

Fifteen consumers you don''t control means you can''t coordinate a deploy. So every change must be **backward compatible at every moment**. A rename is not backward compatible, so you break it into steps. **Expand**: add the new field and write both. **Migrate**: consumers move at their own pace while you measure usage. **Contract**: remove the old field once nobody depends on it. Tooling enforces compatibility (schema registry, OpenAPI diff, contract tests). Communication and telemetry tell you when it''s safe to contract. Events need extra care, because the log keeps old messages.

## Why a rename is a breaking change

| Consumer behavior | What happens after a hard rename from `customerId` to `buyerId` |
|---|---|
| Strict deserializer (unknown field fails) | Fails on `buyerId` |
| Required field validation | Fails: `customerId` is missing |
| Tolerant reader | Reads `null` for `customerId`; the business logic is quietly wrong |
| Avro consumer with an old reader schema | Resolution fails if `customerId` has no default |
| Protobuf consumer | The new field number is unknown and the old field is missing, so it gets the empty default value |

The tolerant reader row is the scariest one. There is no error, just wrong data.

## Expand, migrate, contract

```mermaid
flowchart LR
  E["Expand: write both fields"] --> M["Migrate: consumers switch, track usage"]
  M --> V{"Old field still read?"}
  V -->|"yes"| M
  V -->|"no, after deadline"| C["Contract: stop writing, remove from schema"]
```

| Phase | Producer | Consumers | Gate to next phase |
|---|---|---|---|
| 1. Expand | Writes `customerId` **and** `buyerId` (same value) | Unchanged | Compatibility checks are green |
| 2. Migrate | Writes both; `customerId` is marked deprecated | Switch to `buyerId` | Usage of the old field is zero |
| 3. Contract | Stops writing `customerId` | All on `buyerId` | Retention of old events has passed (for topics) |
| 4. Clean up | Removes the field from the schema; keeps the name reserved | — | — |

### REST: expand

```java
public record OrderResponse(
        String orderId,
        String buyerId,
        @Deprecated(forRemoval = true, since = "2026-12")
        @Schema(deprecated = true, description = "Use buyerId. Removal after 2027-06-30.")
        String customerId) {

    public static OrderResponse of(Order o) {
        return new OrderResponse(o.id(), o.buyerId(), o.buyerId());   // same value in both
    }
}
```

If the field is also in **requests**, accept both and normalize them. Prefer the new one:

```java
public record CreateOrderRequest(String buyerId, @Deprecated String customerId) {
    public String effectiveBuyerId() {
        if (buyerId != null) return buyerId;
        if (customerId != null) return customerId;
        throw new IllegalArgumentException("buyerId is required");
    }
}
```

Signal the deprecation on the wire. Use the `Deprecation` header (RFC 9745), the `Sunset` header (RFC 8594), and a `Link` to the migration guide:

```java
@GetMapping("/orders/{id}")
ResponseEntity<OrderResponse> get(@PathVariable String id, @RequestHeader HttpHeaders h) {
    usage.recordDeprecatedFieldServed("customerId", clientId(h));   // who still gets it
    return ResponseEntity.ok()
            .header("Deprecation", "@1765584000")                   // structured date
            .header("Sunset", "Wed, 30 Jun 2027 23:59:59 GMT")
            .header("Link", "<https://dev.example.com/migrations/buyer-id>; rel=\"deprecation\"")
            .body(OrderResponse.of(orders.get(id)));
}
```

### Events: expand with Avro

```json
{
  "type": "record", "name": "OrderPlaced", "namespace": "com.acme.orders",
  "fields": [
    { "name": "orderId",    "type": "string" },
    { "name": "customerId", "type": ["null", "string"], "default": null,
      "doc": "DEPRECATED: use buyerId. Removed after 2027-06-30." },
    { "name": "buyerId",    "type": ["null", "string"], "default": null }
  ]
}
```

Rules worth knowing:

- In the registry, `BACKWARD` compatibility (the Confluent default) means new readers can read old data. `FORWARD` means old readers can read new data. `FULL` means both. With consumers you don''t control, **`FULL` (or `FULL_TRANSITIVE`)** is the safe setting. Their old reader schemas must be able to read your new messages.
- In Avro, adding a field with a default is fully compatible. So is removing a field that has a default. That is why you make `customerId` optional with a default *first*. It makes the later removal safe.
- **Protobuf**: never rename by changing the field number. Add `buyer_id = 7`. Keep `customer_id = 3` marked `[deprecated = true]`. After removal, declare `reserved 3; reserved "customer_id";` so nobody reuses it.
- **Aliases** (Avro `aliases`) let a reader map an old name to a new one during schema resolution. That helps consumers, but only if they upgrade their reader schema.

### Events: the retention problem

Say a topic keeps 7 days of data. Or it is a compacted topic, which keeps the latest record per key forever. After you contract, it still holds messages that only have `customerId`. A consumer that resets its offsets, or a new consumer reading from the start, will see them. You have two choices. Keep readers tolerant of both fields for the retention period. Or create `orders.v2` with the new shape, publish to both during the migration window, and then retire `orders.v1`.

## Finding consumers you don''t control

| Technique | REST | Events |
|---|---|---|
| Access logs / API gateway analytics by client id | Yes | — |
| Consumer-driven contracts (the Pact broker shows who depends on which field) | Yes | Yes (message pacts) |
| Listing consumer groups on the topic | — | Shows who reads, but not which fields |
| A registry of consumers, with owners and contacts | Yes | Yes |
| Field-level telemetry in a shared client SDK | Yes | Yes |
| Brownouts: briefly leave out the field in a test environment, or for a few minutes | Yes | Rarely |

Pact is especially useful here. The provider''s CI knows exactly which consumer tests read `customerId`. And `can-i-deploy` blocks the removal until those pacts stop referencing it.

## CI guardrails

```yaml
# Example pipeline steps (conceptual)
- name: OpenAPI breaking-change check
  run: oasdiff breaking api/openapi-main.yaml api/openapi.yaml --fail-on ERR
- name: Avro compatibility
  run: mvn io.confluent:kafka-schema-registry-maven-plugin:test-compatibility
- name: Provider contract verification
  run: ./gradlew pactVerify
```

## Production story

A logistics platform renamed `warehouseCode` to `siteCode` in its `ShipmentCreated` event. The team assumed all consumers used the shared SDK, which was updated in the same release. But two partner integrations used their own deserializers, with `FAIL_ON_UNKNOWN_PROPERTIES=true` and a required `warehouseCode`. Their consumers crashed. After hitting the redelivery limits, they parked thousands of messages in DLQs over a weekend. The rollback brought the old field back. Then the team did it again with expand and contract. They kept both fields for six months. They set registry compatibility to `FULL_TRANSITIVE`. They built a consumer registry with owners. And they added an automatic weekly report of consumers still on old SDK versions. The final removal shipped with a new topic version.

## Versioning strategies compared

| Strategy | Pros | Cons |
|---|---|---|
| Expand/contract in place | No duplicate endpoints or topics | Needs discipline and usage tracking |
| URI or header versioning (`/v2/orders`) | Clear for external clients | Two implementations to maintain |
| New topic version | Clean schema, no retention problem | Publishing to both, plus consumer migration |
| GraphQL field deprecation | `@deprecated` plus built-in field usage analytics | Only for GraphQL APIs |

## Common follow-ups

- **"What if the two fields get different values?"** They must not. Derive both from one source in the producer, and test it. Consumers that read both should prefer the new one.
- **"How long is the deprecation window?"** For internal teams, weeks to a quarter. For external partners, six to twelve months, often written into the contract.
- **"Can a field ever be made required later?"** Only for new data, and only if all readers can handle it being absent in old data. Usually you keep it optional in the schema and validate it in code.
- **"Do you need expand/contract for DB columns too?"** Yes, it''s the same pattern. Add the column, dual write, backfill, switch reads, stop writing, drop. Each step is its own deploy.

## Pitfalls

- Renaming in place because "it''s just a name".
- Removing the old field as soon as your own consumers move, and forgetting the external ones.
- Reusing a Protobuf field number or an Avro field name with a different meaning.
- Leaving the schema registry on `BACKWARD` when what you need is protection for old readers.
- Forgetting that topics keep old messages after the contract phase.
- Announcing the deprecation only in a changelog nobody reads, with no telemetry to prove the migration.
' WHERE slug = 'scn-zero-downtime-api-evolution';
UPDATE interview_questions SET title = 'Zero-Trust East-West Traffic: an attacker compromises a low-privilege service inside Kubernetes. How do you stop it calling admin endpoints on the Payment Service?', spoken_answer = 'Perimeter security assumes everything inside the cluster can be trusted. That assumption is exactly what the attacker uses here. So I make every call prove where it comes from, and I check it against an explicit allow list, in layers. First, workload identity. Every pod gets a cryptographic identity through mutual TLS. Usually that comes from a service mesh like Istio or Linkerd. It issues short-lived SPIFFE certificates tied to the Kubernetes service account. I enforce strict mTLS, so plaintext calls are refused. Second, service-level authorization at the payment service. I deny by default. Then I allow checkout to call POST on payments, and only the back-office admin service to reach the admin paths. The compromised recommendation service has no rule, so it gets a 403. Third, a Kubernetes NetworkPolicy as an independent layer at L3 and L4. Even if someone got around the mesh, packets from that namespace never reach the payment pods. Fourth, the end user''s identity travels with the request as a signed token. So the payment service checks both which service is calling and on whose behalf, with Spring Security or OPA. Finally, I shrink the target. Admin endpoints live on a separate port, or in a separate deployment that app namespaces can''t route to. I remove automounted service account tokens. I use least-privilege RBAC and short-lived secrets. And I alert on any new caller to callee edge.', content = '## TL;DR

Zero trust for east-west traffic means **no request is trusted because of where it comes from**. Each call must meet four rules. It carries a **workload identity** you can verify (mTLS with SPIFFE IDs). It is checked against **deny-by-default authorization** at the destination, per caller, path, and method. It is **constrained again, on its own, at the network layer** (NetworkPolicy). And for actions a user started, it carries the **end user''s identity**, so the service can authorize the action itself. Admin surfaces should be isolated, so ordinary workloads can''t reach them at all. Detection (audit logs, alerts on unexpected edges) assumes that one layer will fail sooner or later.

## The attack

```mermaid
flowchart LR
  ATT["Attacker"] -->|"RCE via vulnerable library"| REC["recommendation pod"]
  REC -->|"curl payment:8080/admin/refunds"| PAY["payment service"]
  REC -->|"read SA token, call kube API"| K8S["Kubernetes API"]
  REC -->|"scan cluster IPs"| DB[("payments DB")]
```

In a flat cluster, any pod can reach any Service''s ClusterIP on any port. DNS tells the attacker every service name. And the automounted service account token may grant API access. If the payment service trusts "internal" traffic, the admin endpoint is one `curl` away.

## Defense in depth

| Layer | Control | Stops |
|---|---|---|
| Identity | Strict mTLS, SPIFFE IDs bound to service accounts | Spoofing, plaintext sniffing, calls from pods outside the mesh |
| L7 service authz | Mesh `AuthorizationPolicy`, deny by default | Recommendation calling `/admin/*` |
| L3/L4 network | `NetworkPolicy` with default deny; allow only known namespaces and ports | Direct pod IP access, port scans, going around the mesh |
| User authz | Propagated JWT, scopes, ownership checks in code | A valid service acting for the wrong user |
| Surface reduction | Admin API on a separate port, deployment, or namespace | Any exposure of admin functions |
| Credentials | No automounted SA tokens, least-privilege RBAC, Vault/workload identity | Lateral movement through secrets |
| Detection | Mesh telemetry, audit logs, alerts on unexpected edges | Silent abuse |

## 1. Workload identity with mTLS

Istio''s control plane (istiod) acts as a CA. It gives each sidecar (or the ztunnel in ambient mode) an X.509 certificate. The certificate''s SAN is a SPIFFE ID: `spiffe://cluster.local/ns/shop/sa/checkout`. Certificates are short-lived (24 hours by default) and rotate automatically. Enforce mTLS across the whole mesh:

```yaml
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: { name: default, namespace: istio-system }
spec:
  mtls: { mode: STRICT }     # plaintext connections are rejected
```

Identity is only as good as your service-account hygiene. Use one service account per workload. Never let everything share `default`.

## 2. Deny-by-default authorization at the payment service

```yaml
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: { name: deny-all, namespace: payments }
spec: {}                      # empty spec = deny everything in the namespace
---
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: { name: payment-allow, namespace: payments }
spec:
  selector: { matchLabels: { app: payment } }
  action: ALLOW
  rules:
    - from: [{ source: { principals: ["cluster.local/ns/shop/sa/checkout"] } }]
      to:   [{ operation: { methods: ["POST"], paths: ["/payments"] } }]
    - from: [{ source: { principals: ["cluster.local/ns/shop/sa/refunds"] } }]
      to:   [{ operation: { methods: ["POST"], paths: ["/payments/*/refunds"] } }]
    - from: [{ source: { principals: ["cluster.local/ns/backoffice/sa/admin-api"] } }]
      to:   [{ operation: { paths: ["/admin/*"] } }]
      when: [{ key: request.auth.claims[roles], values: ["payments-admin"] }]
```

The last rule needs two things: the admin service''s identity, and an end-user JWT with the right role (checked by a `RequestAuthentication` resource). The compromised recommendation service matches no rule. It gets a 403 from the sidecar before the request ever reaches the JVM.

```mermaid
sequenceDiagram
  participant R as recommendation (compromised)
  participant E as payment sidecar (Envoy)
  participant P as payment app
  R->>E: mTLS, SPIFFE ns/shop/sa/recommendation, GET /admin/refunds
  E->>E: AuthorizationPolicy: no ALLOW rule matches
  E-->>R: 403 RBAC access denied
  Note over P: request never reaches the application
```

## 3. Network policy as an independent layer

Mesh policies only work if traffic goes through the mesh. Say an attacker reaches a pod IP on a port that is excluded from interception. Or the sidecar is misconfigured. A NetworkPolicy enforced by the CNI still blocks the traffic.

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: payment-ingress, namespace: payments }
spec:
  podSelector: { matchLabels: { app: payment } }
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector: { matchLabels: { kubernetes.io/metadata.name: shop } }
          podSelector: { matchExpressions: [{ key: app, operator: In, values: [checkout, refunds] }] }
        - namespaceSelector: { matchLabels: { kubernetes.io/metadata.name: backoffice } }
      ports: [{ port: 8080, protocol: TCP }]
```

Add a default-deny policy for each namespace. Add an egress policy for sensitive namespaces too. NetworkPolicy needs a CNI that enforces it (Calico, Cilium, and so on).

## 4. End-user identity in the service

Service identity answers "which workload is calling?". The payment service must also answer "is this user allowed to do this to this resource?". So pass the user''s token along. Ideally, exchange it for a short-lived token limited to one audience (OAuth 2.0 Token Exchange, RFC 8693). Don''t forward the edge token everywhere.

```java
@Configuration
@EnableMethodSecurity
class SecurityConfig {
    @Bean
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http
            .authorizeHttpRequests(a -> a
                .requestMatchers("/admin/**").hasAuthority("SCOPE_payments.admin")
                .requestMatchers(HttpMethod.POST, "/payments").hasAuthority("SCOPE_payments.write")
                .anyRequest().denyAll())
            .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))   // validates issuer, audience, signature
            .build();
    }
}

@Service
class RefundService {
    @PreAuthorize("hasAuthority(''SCOPE_payments.admin'') and @audit.reasonProvided(#cmd)")
    public Refund issue(RefundCommand cmd) { /* ... */ return null; }
}
```

Set `spring.security.oauth2.resourceserver.jwt.audiences`, so a token made for another service is rejected. For complex rules (tenant, amount limits, time of day), move the logic out to OPA or another policy engine.

## 5. Shrink and isolate the admin surface

- Serve admin endpoints on a **separate port** that the Kubernetes Service used by apps doesn''t expose. Even better, put them in a **separate deployment** (`payment-admin`) in its own namespace.
- Actuator: put `management.server.port` on a different port. Expose only `health` widely. Never expose `heapdump` or `env` without auth.
- Require human login (SSO plus MFA) and a reason field for admin actions. Log them in a way that can''t be changed.

## 6. Credentials and the Kubernetes API

```yaml
spec:
  serviceAccountName: recommendation
  automountServiceAccountToken: false     # most apps never call the kube API
```

Use least-privilege RBAC. App service accounts get no `secrets` read. Get database credentials from Vault dynamic secrets, or from cloud workload identity with short TTLs. And apply Pod Security Standards (`restricted`) to stop privilege escalation on the node.

## Production story

During a penetration test, a team made a discovery. A log-shipping sidecar in a low-value namespace could reach the payment service''s Actuator on port 8081. That exposed `env`, with masked values. But it also exposed a `loggers` endpoint that let anyone raise log levels to DEBUG, which leaked request bodies. Nothing needed credentials, because "it''s internal". The fix: STRICT mTLS, deny-all AuthorizationPolicies per namespace, and NetworkPolicies generated from observed traffic (Cilium Hubble flow logs helped build the allow list). Actuator moved to a management port that only the monitoring namespace could reach. And they added an alert on any new source-destination pair in the mesh telemetry.

## Common follow-ups

- **"Isn''t mTLS enough?"** mTLS proves identity and encrypts traffic. But without authorization policies, every identity is still allowed everywhere.
- **"Mesh vs application-level checks?"** Both. The mesh gives you the same service-to-service rules everywhere, outside the code. The application enforces user-level and resource-level rules that only it understands.
- **"What about ambient mode?"** Istio ambient uses a ztunnel on each node for L4 mTLS and identity. Optional waypoint proxies handle L7 policies, such as path-based rules. Path rules need a waypoint.
- **"How do you roll this out without outages?"** Start with PERMISSIVE mTLS. Then add audit-only policies (`action: AUDIT` or dry-run annotations). Study the logged denials. Then enforce, one namespace at a time.

## Pitfalls

- A shared `default` service account, which makes identities meaningless.
- ALLOW policies with no baseline deny, or policies that match on headers an attacker controls.
- Forwarding the same broad user token to every service, instead of tokens scoped to one audience.
- Admin endpoints on the same port and Service as public APIs.
- Forgetting egress: a compromised pod can send data out to the internet.
- No alerts on denied requests. A spike of 403s from one workload is a sign of an incident.
' WHERE slug = 'scn-zero-trust-east-west';
UPDATE interview_questions SET title = 'How do you design a caching layer? Discuss strategies, invalidation and failure modes.', spoken_answer = 'I start from the data, not the tool. How hot is it? How often does it change? And how stale is it allowed to be? A product description can be minutes stale. A stock level, only seconds. An account balance, not at all. My default pattern is cache-aside with Redis. I read the cache. On a miss, I load from the database and fill the cache with a TTL. On writes, I update the database first and then delete the key. I don''t write the new value into the cache, because concurrent updates could leave an old value behind. For anything strict, I add CDC-based invalidation with Debezium. Then every committed change evicts the key, even if the app crashed in the middle of a write. Then I design for failure modes. Stampede is when a hot key expires and thousands of requests hit the database together. I solve it with single-flight loading per key and early refresh. Penetration is lookups for keys that don''t exist. I handle it with short negative caching or a bloom filter. Avalanche is many keys expiring at once, or Redis dying. I handle it with TTL jitter, a small Caffeine L1 cache, and a circuit breaker, so the database doesn''t get flattened. And I watch hit ratio, latency, and evictions. A cache that hits forty percent of the time is mostly cost.', content = '## TL;DR

A cache trades **consistency for lower latency and less load**. A good design says, for each data type, **how stale it may be**. It picks a **population pattern** (usually cache-aside). It picks an **invalidation mechanism** (TTL + delete-on-write, and maybe CDC). And it handles the three classic failure modes on purpose: **stampede, penetration, avalanche**. Hot keys and the "Redis is down" case are where senior answers stand out from junior ones.

## 1. Requirements to clarify

- Read/write ratio and QPS. Caching a write-heavy table rarely pays off.
- Staleness budget per entity. Catalog: minutes. Prices: seconds. Balances: zero (don''t cache, or cache with versioning).
- Working set size. Does it fit in RAM? With Zipf-like access, 10-20% of keys often serve most reads.
- Consistency needs. Should the user who just edited something read their own write?
- Failure tolerance. Can the database survive a cold cache?

Here is an example. Product data gets 50k reads/s and 500 writes/s. There are 5M products × 2 KB = 10 GB. A target hit rate of 95% leaves 2.5k reads/s for the database. A Postgres primary plus replicas handles that easily. Without the cache, 50k/s would need serious read scaling.

## 2. Caching layers

```mermaid
flowchart LR
  U[Client] --> B["Browser cache (Cache-Control, ETag)"]
  B --> CDN["CDN edge"]
  CDN --> APP[Service instance]
  APP --> L1["L1 in-process (Caffeine)"]
  L1 --> L2[(L2 Redis cluster)]
  L2 --> DB[(Database)]
  DB -. CDC events .-> INV[Invalidator]
  INV -. delete keys .-> L2
  INV -. pub/sub evict .-> L1
```

| Layer | Latency | Scope | How hard to invalidate |
|---|---|---|---|
| HTTP / CDN | 0-30 ms near the user | Global | Purge APIs, short TTL, versioned URLs |
| L1 in-process | ~100 ns | One JVM | Hard to coordinate across N pods; keep the TTL short |
| L2 Redis | ~0.5-1 ms | Shared | Delete on write |
| DB buffer pool | Automatic | DB | Nothing needed |

## 3. Population and write patterns

| Pattern | Read path | Write path | Consistency | Risk |
|---|---|---|---|---|
| **Cache-aside** | The app reads the cache; on a miss it reads the DB and sets the key | Write the DB, then **delete** the key | Eventual, with a small window | A race when a miss and a write happen at the same time |
| Read-through | The cache library loads on a miss | Same as cache-aside | Same | Lock-in to the library |
| Write-through | The cache serves | Write the cache and the DB synchronously | Close to strong | Slower writes; caches cold data |
| Write-behind | The cache serves | Write the cache, flush to the DB async | Weak | **Data loss** if a cache node dies |
| Refresh-ahead | A background refresh runs before expiry | n/a | Staleness has a limit | Wasted work on cold keys |

### Why delete, not update, on write

Take two writers at the same time. A writes DB=1. B writes DB=2. B sets cache=2. Then A sets cache=1. Now the cache says 1 forever (until the TTL). Deleting avoids ordering problems on the write side. A smaller race is still there, though. A reader misses and reads the old value 1. A writer updates the DB to 2 and deletes the key. Then the reader puts 1 into the cache. Ways to handle it: a short TTL as a safety net. Or a **delayed double delete** (delete again about 500 ms later). Or **versioned values** (store the row version and only `SET` if it is newer, using Lua). Or CDC-driven invalidation.

## 4. Java implementation

```java
@Service
public class ProductCache {
    private final StringRedisTemplate redis;
    private final ProductRepository repo;
    private final ObjectMapper json;
    // L1: small, short TTL, protects Redis from hot keys
    private final Cache<Long, Optional<ProductView>> l1 = Caffeine.newBuilder()
            .maximumSize(50_000)
            .expireAfterWrite(Duration.ofSeconds(10))
            .recordStats()
            .build();
    public Optional<ProductView> get(long id) {
        // Caffeine''s get(key, loader) is atomic per key: concurrent callers for the same id
        // wait for one load instead of all hitting Redis/DB (single-flight within this JVM)
        return l1.get(id, this::loadFromL2OrDb);
    }

    private Optional<ProductView> loadFromL2OrDb(long id) {
        String key = "product:v3:" + id;                       // versioned prefix: bump on schema change
        try {
            String cached = redis.opsForValue().get(key);
            if (cached != null) return cached.equals("NULL") ? Optional.empty() : Optional.of(read(cached));
        } catch (RedisConnectionFailureException e) {
            // Redis down: fall through to DB; a circuit breaker should cap DB load
        }
        Optional<ProductView> v = repo.findView(id);           // ideally behind a circuit breaker / bulkhead
        Duration ttl = Duration.ofMinutes(10).plusSeconds(ThreadLocalRandom.current().nextInt(0, 120)); // jitter
        redis.opsForValue().set(key, v.map(this::write).orElse("NULL"),
                                v.isPresent() ? ttl : Duration.ofSeconds(30));              // negative caching
        return v;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onProductChanged(ProductChanged evt) {
        redis.delete("product:v3:" + evt.id());                // delete after commit, never before
        l1.invalidate(evt.id());                               // other pods: Redis pub/sub or short L1 TTL
    }
    // read/write helpers omitted
}
```

Spring''s `@Cacheable(sync = true)` gives you per-key single-flight inside one JVM, for providers that support it. That covers most simple cases. Across many pods, you still get one load per pod. For very hot keys, add a distributed lock (`SET lock:key NX PX 3000`). Or serve stale data while one pod refreshes.

## 5. Failure modes deep dive

| Problem | What happens | Mitigation |
|---|---|---|
| **Stampede** (thundering herd) | A hot key expires and 10k misses hit the DB at once | Single-flight per key, stale-while-revalidate, probabilistic early expiration (XFetch), or never expire hot keys and refresh them in the background |
| **Penetration** | Requests for IDs that don''t exist skip the cache every time | Cache negative results with a short TTL, a bloom filter of valid IDs, input validation |
| **Avalanche** | Many keys share a TTL and expire together, or Redis restarts empty | TTL jitter, a warm-up job, an L1 cache, a DB-side bulkhead / circuit breaker |
| **Hot key** | One key gets 100k/s and saturates one Redis shard | L1 local cache, copy the key as `key#0..N`, read from replicas |
| **Big key** | A 5 MB value blocks Redis''s single thread and the network | Split it, compress it, or store it in object storage |
| **Inconsistency** | Stale reads after writes | Delete after commit, CDC invalidation, versioned writes, short TTLs |

**Probabilistic early expiration**: each reader may recompute early. The chance goes up as expiry gets closer. Refresh if `now − delta × beta × ln(random()) >= expiry`, where delta is the cost of recomputing. One lucky request refreshes the value before the herd arrives.

## 6. CDC-driven invalidation

Deletes done by the application can get lost. That happens when the process crashes between commit and delete. It also happens when someone updates the database directly (migrations, admin scripts). Debezium reads the Postgres WAL or the MySQL binlog. It emits a change event for every committed row. An invalidator consumes the event and deletes the key. This gives you a guarantee: "every committed change evicts the key, sooner or later". The cost is extra infrastructure and a lag, usually tens to hundreds of milliseconds.

```mermaid
sequenceDiagram
  participant App
  participant DB as Postgres
  participant Dbz as Debezium
  participant K as Kafka
  participant Inv as Invalidator
  participant R as Redis
  App->>DB: UPDATE product SET price=...
  DB-->>App: commit ok
  DB->>Dbz: WAL record
  Dbz->>K: product change event
  K->>Inv: consume
  Inv->>R: DEL product:v3:42
```

## 7. Redis specifics worth knowing

- Eviction policy: use `allkeys-lru` or `allkeys-lfu` for pure caches. Use `volatile-*` if you mix cache keys with persistent data (better: don''t mix them).
- Redis runs commands on one main thread. Avoid `KEYS *`, big `HGETALL`, and unbounded `SMEMBERS`. Use `SCAN`, and use `UNLINK` for large deletes.
- Use Redis Cluster for sharding. Hash tags like `{user:42}` keep related keys on the same shard.
- Connection client: Lettuce (the Spring default) multiplexes. For caches, set command timeouts in the low milliseconds.

## 8. Production story

A pricing service cached prices with a fixed 1-hour TTL. A warm-up job loaded all of them at 09:00. So every day at 10:00, the whole key set expired within seconds. Postgres CPU hit 100%, and checkout timed out. The team added TTL jitter (±10 minutes), which spread the misses out. Single-flight loading cut duplicate queries per pod. And a switch to CDC invalidation allowed TTLs of 6 hours with correct freshness. The hit rate rose from 92% to 99.3%. Database load dropped by about 8x.

## Common follow-ups

- **"How do you get read-your-own-writes?"** Delete the key synchronously, in the same request, after commit. Or skip the cache for the writing user for a few seconds (a session flag). Or put the version in the response and reject older cached versions.
- **"Should you cache in the service or at the gateway?"** Use HTTP caching (ETag, Cache-Control) for public responses that are the same for every user. Use application caching for composed or per-user data.
- **"What do you measure?"** Hit ratio per cache, p99 latency, evictions, memory, key count, and DB QPS when the cache is cold. Caffeine `recordStats()` and Micrometer expose these.
- **"When would you not cache?"** For very volatile data that must be strongly consistent (balances, inventory decrements). For low-QPS data. Or when the DB is already fast enough. A cache adds a consistency problem.

## Pitfalls

- Updating the cache on write instead of deleting the key.
- Deleting the key before the transaction commits. A concurrent reader then caches the old value again.
- The same TTL for everything, which makes keys expire together.
- No timeout on Redis calls. A cache outage then becomes a full outage.
- Caching per-user data in a shared CDN, or under keys that leave out the tenant ID.
- Forgetting key versioning, and then deploying a new DTO shape that can''t deserialize old values.
' WHERE slug = 'sd-caching-strategy';
UPDATE interview_questions SET title = 'Design the checkout flow of an e-commerce platform (order, payment, inventory).', spoken_answer = 'Checkout touches order, inventory and payment. These live in different services, and one of them is an external payment provider. So a single ACID transaction is not possible. I model it as an orchestrated saga with an explicit order state machine. The client posts checkout with an idempotency key. The order service creates the order as pending. In the same local transaction, it writes an outbox row. Then inventory reserves stock with a conditional update and a fifteen minute expiry, so we never oversell. Payment authorizes the card with the provider and passes our own idempotency key. If both succeed, the order becomes confirmed, and we capture the payment later at shipment. If a step fails, compensations run in reverse. We void the authorization, release the reservation, and cancel the order. The tricky case is a timeout from the provider. We don''t know if the card was charged. So we never retry blindly. We query the provider by our key and wait for the webhook. Everything is at least once, so every consumer is idempotent. For a flash sale, I would keep hot stock counters in Redis in front of the database. And a daily reconciliation job compares our ledger with the provider''s settlement report, because in payments something always drifts.', content = '## TL;DR

Checkout is a **distributed transaction across services you don''t fully control** (the payment provider). Here is the plan. Use an **orchestrated saga** driven by an **order state machine**. Make every step **idempotent**. Publish state changes through a **transactional outbox**. **Reserve inventory with expiry** using conditional updates. Keep **authorize separate from capture**. Treat payment timeouts as **"unknown", never as "failed"**. And **reconcile** against provider reports every day.

## 1. Requirements

**Functional**
- Turn a cart into an order: price check, tax, shipping, and promotions.
- Reserve inventory, take payment (cards, wallets), and confirm the order.
- Show the result to the user. Send the confirmation asynchronously.
- Handle cancellations and refunds.

**Non-functional**
- **Never charge twice, never oversell** (or oversell only within an explicit, tiny tolerance).
- Checkout p99 < 2 s. The payment provider takes most of this time (often 300 ms to 1.5 s).
- 99.95% availability, with graceful degradation. For example, accept the order and charge later for trusted customers.
- Peak load: flash sales bring 10-50x normal traffic.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Orders/day | 2M (≈ 23/s avg) |
| Peak (sale) | 50x → ~1,200 orders/s |
| Inventory reservations | ~3 line items per order → 3,600 conditional updates/s at peak, focused on a few hot SKUs |
| Payment calls | 1 auth + 1 capture per order; provider rate limits apply |
| Order storage | 2M × ~5 KB × 365 ≈ 3.6 TB/year, including lines and history |

The hard part is not general throughput. It is **contention on a few popular SKUs** and the **latency of the external provider**.

## 3. API

```http
POST /v1/checkouts
Idempotency-Key: 7b0f9c1e-...
{ "cartId": "c_123", "paymentMethodId": "pm_abc", "shippingAddressId": "a_9", "expectedTotal": "129.90 EUR" }

→ 202 Accepted   { "orderId": "o_981", "status": "PENDING", "statusUrl": "/v1/orders/o_981" }
→ 201 Created    { "orderId": "o_981", "status": "CONFIRMED" }        (fast path)
→ 409 Conflict   { "type": "price-changed", "newTotal": "134.90 EUR" }
→ 402 / 422      payment declined / validation problem (RFC 9457 problem details)
```

`expectedTotal` protects the user from a price change between page load and click. A 3-D Secure challenge returns a `requires_action` status with a redirect URL. The saga then waits for the provider''s callback.

## 4. Data model (order service)

```sql
CREATE TABLE orders (
  id               UUID PRIMARY KEY,
  customer_id      UUID NOT NULL,
  status           TEXT NOT NULL,          -- PENDING, RESERVED, AUTHORIZED, CONFIRMED, CANCELLED, ...
  total_minor      BIGINT NOT NULL,        -- money as minor units, never double
  currency         CHAR(3) NOT NULL,
  idempotency_key  TEXT NOT NULL,
  version          INT NOT NULL,           -- optimistic locking for state transitions
  created_at       TIMESTAMPTZ NOT NULL,
  UNIQUE (customer_id, idempotency_key)
);
CREATE TABLE outbox (
  id UUID PRIMARY KEY, aggregate_id UUID, type TEXT, payload JSONB, created_at TIMESTAMPTZ
);
-- inventory service
CREATE TABLE stock (sku TEXT PRIMARY KEY, on_hand INT NOT NULL, reserved INT NOT NULL,
                    CHECK (reserved >= 0 AND reserved <= on_hand));
CREATE TABLE reservation (id UUID PRIMARY KEY, order_id UUID, sku TEXT, qty INT,
                          status TEXT, expires_at TIMESTAMPTZ, UNIQUE (order_id, sku));
```

## 5. Architecture and saga

```mermaid
sequenceDiagram
  participant C as Client
  participant O as Order service (orchestrator)
  participant I as Inventory
  participant P as Payment service
  participant PSP as Payment provider
  C->>O: POST /checkouts (Idempotency-Key)
  O->>O: order PENDING + outbox (one local tx)
  O->>I: reserve(orderId, lines, ttl 15m)
  I-->>O: RESERVED
  O->>P: authorize(orderId, amount)
  P->>PSP: create auth (idempotency key = orderId)
  alt authorized
    PSP-->>P: approved
    P-->>O: AUTHORIZED
    O->>I: commit reservation
    O->>O: CONFIRMED + outbox OrderConfirmed
  else declined
    PSP-->>P: declined
    P-->>O: DECLINED
    O->>I: release reservation (compensate)
    O->>O: CANCELLED
  else timeout / unknown
    P->>PSP: query status by key (retry with backoff)
    Note over O,P: order stays PAYMENT_PENDING until resolved or webhook arrives
  end
```

### The order state machine

```mermaid
stateDiagram-v2
  [*] --> PENDING
  PENDING --> RESERVED: stock reserved
  PENDING --> CANCELLED: out of stock
  RESERVED --> PAYMENT_PENDING: auth requested
  PAYMENT_PENDING --> AUTHORIZED: approved
  PAYMENT_PENDING --> CANCELLED: declined, release stock
  AUTHORIZED --> CONFIRMED: reservation committed
  CONFIRMED --> SHIPPED: captured at shipment
  CONFIRMED --> CANCELLED: user cancels, void auth
  SHIPPED --> REFUNDED: refund
```

We store the state explicitly, so the saga can resume after a crash. A recovery job scans for orders stuck in non-terminal states past a deadline. It then drives them forward or runs the compensations.

## 6. Deep dives

### Inventory without overselling

Use a **single conditional update**, not read-then-write:

```java
@Transactional
public ReservationResult reserve(UUID orderId, List<Line> lines) {
    // Sort SKUs so concurrent multi-line reservations lock rows in the same order (no deadlocks)
    for (Line l : lines.stream().sorted(Comparator.comparing(Line::sku)).toList()) {
        // 1. Record the reservation first: the unique (order_id, sku) makes a retried call a no-op
        int inserted = jdbc.sql("""
                INSERT INTO reservation (id, order_id, sku, qty, status, expires_at)
                VALUES (gen_random_uuid(), :o, :sku, :qty, ''HELD'', now() + interval ''15 minutes'')
                ON CONFLICT (order_id, sku) DO NOTHING""")
            .param("o", orderId).param("sku", l.sku()).param("qty", l.qty()).update();
        if (inserted == 0) continue;                                    // already reserved by an earlier attempt

        // 2. Atomic conditional decrement: no read-then-write race, no oversell
        int updated = jdbc.sql("""
                UPDATE stock SET reserved = reserved + :qty
                WHERE sku = :sku AND on_hand - reserved >= :qty""")
            .param("qty", l.qty()).param("sku", l.sku()).update();
        if (updated == 0) throw new OutOfStockException(l.sku());   // rolls back the whole transaction
    }
    return ReservationResult.reserved(orderId);
}
```

A sweeper releases `HELD` reservations that are past `expires_at`.

**Flash sale**: say one SKU gets 5k reservations/s. That means 5k updates on one row, and its row lock runs them one at a time. You have a few options. You can pre-load the count into Redis and decrement it atomically (`DECRBY` guarded by a Lua check), then persist asynchronously. You can split the stock into N buckets (`sku#0..N-1`). Or you can put buyers in a virtual queue. With Redis, Redis becomes the gatekeeper and the database stays the source of truth. You reconcile the two afterwards.

### Payment: authorize, capture, and the unknown outcome

- **Authorize** at checkout (this reserves the funds). **Capture** at shipment. Authorizations expire (often after about 7 days for cards), so very late shipments need a new authorization.
- Send **our own idempotency key** (for example, `orderId + attempt`) to the provider. Then a retried request can''t create a second charge.
- **A timeout is not a failure.** The provider may have approved the payment. Mark the order `PAYMENT_PENDING` and query the provider''s status by key. The signed webhook has the final word. Only compensate when the provider says the attempt definitely failed.
- Webhooks are at-least-once, and they may arrive out of order. Dedupe them by event id, and only move the state machine forward.

### Transactional outbox

You write the order row and the "event to publish" in **one local transaction**. A relay then publishes the event to Kafka. The relay can be Debezium CDC on the outbox table, or a poller that uses `SELECT ... FOR UPDATE SKIP LOCKED`. This removes the dual-write problem, where the DB commit succeeds but the Kafka send fails (or the other way around). Consumers dedupe by event id. So you get an effectively-once result on top of at-least-once delivery.

### Orchestration vs choreography

| | Orchestration | Choreography |
|---|---|---|
| Control | a central orchestrator owns the flow | services react to each other''s events |
| Visibility | one place to see state and timeouts | the flow is spread across services |
| Coupling | the orchestrator knows all participants | looser |
| Fit | **core checkout** (money, SLAs) | side effects: email, loyalty points, analytics |

Tools: a hand-written state machine in the order service is fine. Temporal or AWS Step Functions give you durable timers and retries out of the box.

## 7. Production story

During a Black Friday sale, the provider''s p99 latency jumped to 25 s. Our HTTP client timeout was 10 s. The old code treated a timeout as a decline. It released the stock and showed "payment failed". Users tried again, and some were charged twice: once for the order we had cancelled. Here is what we fixed. A timeout now moves the order to `PAYMENT_PENDING` and shows a "we are confirming your payment" page. A resolver polls the provider by idempotency key. The webhook handler became the authority. And any authorization we find for a cancelled order is voided automatically. Finally, a daily reconciliation job compares our ledger to the provider''s settlement file. It found the last 0.01% of mismatches.

## 8. Trade-offs

| Decision | Choice | Cost |
|---|---|---|
| Consistency | saga, eventual | users can see temporary states |
| Reservation timing | reserve before payment | abandoned checkouts hold stock (the TTL limits this) |
| Capture timing | capture at shipment | re-auth for late shipments, extra provider calls |
| Sync vs async response | sync fast path + async fallback | the client must handle 202 + polling |

## Common follow-ups

- **"Why not 2PC/XA?"** The provider doesn''t take part in it. It blocks when something fails. And it ties the availability of all services together.
- **"How do you keep prices consistent?"** Copy prices, discounts and tax into the order when you create it. Never read the catalog again later.
- **"What if the orchestrator crashes in the middle of a saga?"** State is saved after each step. On restart, a recovery job resumes the non-terminal orders. Each step is idempotent, so running it again is safe.
- **"What about fraud checks?"** Add a risk-scoring step before authorization. Manual review becomes one of the states.

## Pitfalls

- Treating a payment timeout as a decline.
- Reading the stock, checking it in Java, then writing (lost updates and overselling).
- Publishing events outside the DB transaction (dual writes).
- Storing money as `double`. Use minor units, or `BigDecimal` with a currency.
- Having no reconciliation job. Your records and the provider''s will always drift apart.
- Compensations that are not idempotent. Then a retried "release" frees the stock twice.
' WHERE slug = 'sd-design-ecommerce-checkout';
UPDATE interview_questions SET title = 'Design a notification system (email, SMS, push) that sends millions of messages per day.', spoken_answer = 'I would treat it as a pipeline with clear stages. Producers, like the order or auth service, either call a notification API or publish a domain event. The notification service validates the request. It looks up the user''s preferences, opt outs and quiet hours, and picks the channels. It renders the template in the user''s language. Then it writes one message per channel to Kafka. I split topics by channel and by priority. That way, a password reset code never waits behind a ten million user marketing campaign. Channel workers consume the messages, call providers like SES, Twilio, FCM or APNs, and record the status. Delivery is at least once. So every message carries a notification ID, and workers check a dedupe store before they send. This keeps retries from sending duplicates. Transient errors get exponential backoff with jitter through retry topics. Permanent errors go to a dead letter topic, with tools to replay them. Each provider has a circuit breaker, its own rate limit, and a fallback provider for critical traffic. Users get per user frequency caps. And we process provider callbacks for bounces, invalid tokens and unsubscribes. The average is a few hundred messages per second, with big campaign spikes. The system scales by adding partitions and stateless workers.', content = '## TL;DR

A notification system is a **multi-stage, asynchronous pipeline**. It goes like this: accept, then enrich (preferences, templates), then **queue per channel and priority**, then **channel workers**, then external providers, then **delivery tracking**. The interesting problems are these. **Isolation**: OTPs must not wait behind campaigns. **At-least-once without duplicates**: you need idempotency. **Provider failures and rate limits**: you need backoff, circuit breakers and failover. And **respecting the user**: preferences, quiet hours, frequency caps, and legal unsubscribe.

## 1. Requirements

**Functional**
- Channels: email, SMS, mobile push, and an in-app inbox (optionally webhooks and chat apps).
- Transactional messages (OTP, receipt, shipping update) and bulk or marketing messages (campaigns to segments).
- Templates with localization and personalization.
- User preferences per category and channel, quiet hours, and unsubscribe.
- Status tracking: queued, sent, delivered, bounced, opened.
- Scheduling ("send at 9am in the user''s timezone").

**Non-functional**
- 50M notifications/day. Campaigns burst to 10M within an hour.
- OTP end-to-end latency p99 < 5 s, even during campaigns.
- No lost transactional messages. Duplicates must be rare.
- Provider-agnostic. The system must survive provider outages.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Average rate | 50M / 86,400 ≈ **580/s** |
| Campaign burst | 10M/h ≈ **2,800/s** sustained, more if provider limits allow |
| Message record | ~1 KB (metadata + a reference to the rendered payload) |
| Status storage | 50M × 1 KB ≈ 50 GB/day; keep 30-90 days hot, archive to S3 |
| Device tokens | 100M users × ~1.5 devices |

Provider limits are often the real ceiling. SES accounts have per-second send quotas. SMS throughput is limited per sender number or short code. And push services throttle senders that push too hard.

## 3. API

```http
POST /v1/notifications
Idempotency-Key: order-981-shipped
{
  "userId": "u_42",
  "category": "ORDER_UPDATES",          // maps to preference settings
  "template": "order_shipped",
  "data": { "orderId": "o_981", "carrier": "DHL", "eta": "2026-12-15" },
  "priority": "HIGH",                    // HIGH = transactional, LOW = marketing
  "channels": ["PUSH", "EMAIL"]          // optional override; default from preferences
}
→ 202 Accepted { "notificationId": "n_7f3..." }

POST /v1/campaigns      { "segmentId": "...", "template": "...", "sendAt": "...", "localTime": true }
GET  /v1/notifications/{id}   → per-channel status
```

## 4. Data model

```sql
CREATE TABLE notification (
  id               UUID PRIMARY KEY,
  idempotency_key  TEXT UNIQUE,
  user_id          UUID NOT NULL,
  category         TEXT NOT NULL,
  template         TEXT NOT NULL,
  priority         TEXT NOT NULL,
  created_at       TIMESTAMPTZ NOT NULL
);
CREATE TABLE delivery (                -- one row per channel attempt
  notification_id  UUID,
  channel          TEXT,
  status           TEXT,               -- QUEUED, SENT, DELIVERED, FAILED, SUPPRESSED
  provider         TEXT,
  provider_msg_id  TEXT,
  attempts         INT,
  updated_at       TIMESTAMPTZ,
  PRIMARY KEY (notification_id, channel)
);
-- preferences: user_id, category, channel, enabled, quiet_hours, timezone, locale
-- devices: user_id, platform, push_token, last_seen
```

At this write rate, delivery status fits well in Cassandra/DynamoDB (partitioned by notification or by user). A partitioned Postgres table also works. Use time-based partitions and drop old partitions for retention.

## 5. Architecture

```mermaid
flowchart LR
  P[Producer services] -->|API or domain event| N[Notification service]
  N --> PREF[(Preferences, devices)]
  N --> TPL[(Templates)]
  N --> H1[["email.high / email.low"]]
  N --> H2[["sms.high / sms.low"]]
  N --> H3[["push.high / push.low"]]
  CAMP[Campaign scheduler] --> N
  H1 --> WE[Email workers] --> SES[SES / backup ESP]
  H2 --> WS[SMS workers] --> TW[Twilio / backup]
  H3 --> WP[Push workers] --> FCM[FCM / APNs]
  WE --> RT[["retry topics 1m, 10m, 1h"]]
  RT --> WE
  WE -. permanent failure .-> DLQ[[DLQ]]
  WE --> ST[(Delivery status)]
  CB[Provider callbacks / webhooks] --> ST
```

The key split: **high-priority and low-priority topics, each with its own consumer group and worker pool**. Kafka has no native message priority, so separate topics give you the isolation. RabbitMQ does have priority queues. Still, separate queues are easier to reason about.

## 6. Deep dives

### Idempotency and duplicate suppression

Delivery is at-least-once. A worker may send a message, then crash before it commits its offset. The message then gets delivered again. So we use two layers:

1. **API level**: `Idempotency-Key` is unique in `notification`. A producer retry doesn''t create a second notification.
2. **Send level**: before you call a provider, claim `(notificationId, channel)` in a dedupe store.

```java
@KafkaListener(topics = "email.high", groupId = "email-workers-high", concurrency = "12")
public void onEmail(EmailMessage msg, Acknowledgment ack) {
    String dedupeKey = "sent:" + msg.notificationId() + ":EMAIL";
    // SET NX with TTL: only the first attempt proceeds; 7 days covers any realistic redelivery
    Boolean first = redis.opsForValue().setIfAbsent(dedupeKey, "1", Duration.ofDays(7));
    if (Boolean.FALSE.equals(first)) { ack.acknowledge(); return; }

    try {
        SendResult r = emailProvider.send(msg);            // circuit breaker + timeout inside
        deliveries.markSent(msg.notificationId(), "EMAIL", r.providerMessageId());
        ack.acknowledge();
    } catch (TransientProviderException e) {
        redis.delete(dedupeKey);                           // allow the retry to send
        retryPublisher.scheduleRetry(msg, e);              // to email.retry.1m / 10m / 1h
        ack.acknowledge();
    } catch (PermanentProviderException e) {                // invalid address, hard bounce
        deliveries.markFailed(msg.notificationId(), "EMAIL", e.getMessage());
        suppressionList.add(msg.recipient());              // never send to it again
        ack.acknowledge();
    }
}
```

A tiny window is still left. The provider accepts the message, and the worker crashes before it records that. A duplicate is possible here. Some providers accept their own idempotency token, which closes this gap. For SMS OTPs, a rare duplicate is fine. A missing OTP is not.

### Retries without blocking the partition

If you retry in-line, every message behind the failing one is blocked. Instead, publish failed messages to **delayed retry topics** (for example 1 min, 10 min, 1 h). Their consumers wait until the message''s due time. After the last tier, the message moves to the DLQ. Spring Kafka''s `@RetryableTopic` does this pattern for you. Classify your errors. 4xx-like errors (invalid number, unregistered push token) are permanent. 5xx errors, timeouts and throttling are transient.

### Provider resilience

| Concern | Mechanism |
|---|---|
| Provider outage | a circuit breaker per provider (Resilience4j); fail over to a secondary for HIGH priority |
| Provider rate limits | a token bucket per provider account in the workers; respect 429 / throttling responses |
| Slow provider | timeouts and a bulkhead (a separate thread pool / virtual threads per provider) |
| Cost | send bulk SMS through a cheaper provider, and OTPs through the most reliable one |

### Respecting users

- **Preferences**: check them at enqueue time and again at send time. The user may unsubscribe in between.
- **Quiet hours** and timezone: low-priority messages are delayed into a scheduled store. Transactional ones skip this.
- **Frequency caps**: for example, at most 3 marketing pushes/day per user, using a sliding window counter in Redis.
- **Compliance**: unsubscribe links and the `List-Unsubscribe` header. Large mailbox providers now expect one-click unsubscribe from bulk senders. Also keep consent records for SMS, and suppression lists for hard bounces and complaints.
- **Invalid push tokens**: FCM/APNs report unregistered tokens. Delete them, or you waste throughput.

### Campaign fan-out

A campaign to 10M users must not be one giant transaction. The scheduler pages through the segment (keyset pagination) and emits batches of user IDs. The notification service expands each batch into messages on the `*.low` topics. Throttle the fan-out to match the provider''s capacity. Otherwise messages just pile up and get old.

## 7. Production story

A marketing push to 8M users went to the same topic as the OTP codes. Consumer lag hit 40 minutes. Login OTPs expired before they arrived, and support tickets exploded. The fix was structural. We split `high` and `low` topics, each with its own worker pool. We added a quota on the campaign fan-out rate. And we added an SLO alert on "age of oldest message" in the high topic. Since then, campaigns can lag by an hour and nobody notices. OTP p99 stays around 3 s.

## 8. Trade-offs

| Decision | Choice | Alternative |
|---|---|---|
| Broker | Kafka (throughput, replay) | SQS (simpler, with per-message delay and DLQ built in) |
| Priority | separate topics | one queue with a priority field (head-of-line blocking) |
| Delivery semantics | at-least-once + dedupe | at-most-once (lose messages on a crash) |
| Rendering | at enqueue time | at send time (fresher data, more load on the hot path) |

## Common follow-ups

- **"How do you guarantee ordering?"** Partition by user ID when order matters (for example, "shipped" before "delivered"). But it''s usually better to make each message self-contained.
- **"How do you track opens and clicks?"** For email, use tracking pixels and redirect links. Open tracking is unreliable because of privacy protections. For push, use delivery receipts from SDK callbacks.
- **"How do you test templates?"** Use template versioning, a preview API, and snapshot tests per locale.
- **"What''s the in-app inbox?"** A per-user store (partitioned by user, sorted by time). Add a WebSocket/SSE push for users who are online.

## Pitfalls

- One shared queue for OTPs and campaigns.
- Retrying in-line inside the consumer, which blocks the partition.
- No dedupe, so a consumer rebalance re-sends thousands of messages.
- Ignoring hard bounces and complaints. This hurts sender reputation for everyone.
- Sending marketing at 3am local time because the scheduler used UTC.
' WHERE slug = 'sd-notification-system';
UPDATE interview_questions SET title = 'Design a distributed rate limiter for an API gateway.', spoken_answer = 'First I clarify what we are limiting and why. Is it to protect backends from overload, to enforce paid plan quotas, or to stop abuse? That decides the key. It could be per API key, per user, per IP, or per tenant and route. It also decides the limits, say a hundred requests a minute with bursts. For the algorithm, I usually pick token bucket. It allows short bursts while it holds an average rate, and it needs just two numbers per key. Sliding window counter is my second choice, when I want smooth quotas at the minute level. With dozens of gateway instances, the state has to be shared. So it lives in Redis. The check and decrement runs as one Lua script, so it is atomic without locks. That costs about a millisecond. Keys get a TTL, so memory stays bounded. When a client is over the limit, I return 429 with Retry After and RateLimit headers. The limiter must never take the API down. So if Redis is slow or down, I fail open to a local in memory bucket and send an alert. At very high volume, I would batch locally and sync to Redis from time to time, and accept a few percent of overshoot. In multi region setups, I usually enforce limits per region instead of a strict global count.', content = '## TL;DR

A distributed rate limiter is a **counter with a time dimension, shared by many stateless gateway nodes**. Pick the algorithm (usually **token bucket**). Keep the state in **Redis** and update it atomically with **Lua**. Return **429 + `Retry-After`**. And design for failure. The limiter must **fail open** with a local fallback. A limiter that takes down the API does the opposite of its job.

## 1. Requirements

**Functional**
- Limit requests per key: API key, user, tenant, or IP. Optionally also per route or per cost unit (an expensive search costs 10 tokens).
- Support several rules at once: a 10/s burst and a 10,000/day quota.
- Make limits configurable per plan (free, pro, enterprise) without a redeploy.
- Let clients learn their status through headers.

**Non-functional**
- Added latency p99 < 2 ms.
- Accurate within a few percent. Exact precision rarely matters.
- Highly available. It must never be a single point of failure.
- Scale: say 500k requests/s across 50 gateway nodes, with 10M distinct keys.

## 2. Capacity estimates

| Quantity | Estimate |
|---|---|
| Limiter checks | 500k/s (one Redis round trip each, or fewer with batching) |
| State per key (token bucket) | 2 fields (~50-100 B in a Redis hash, with overhead) |
| Memory for 10M active keys | ~1 GB, so a small Redis Cluster is enough |
| Redis ops capacity | ~100k+ simple ops/s per shard, a bit less for Lua scripts, so 6-10 shards with headroom |

## 3. Where the limiter lives

```mermaid
flowchart LR
  C[Clients] --> E["Edge / WAF (coarse IP limits)"]
  E --> G1[Gateway node 1]
  E --> G2[Gateway node N]
  G1 --> L1["Local bucket (fallback + pre-check)"]
  G1 --> RL[(Redis Cluster: limiter state)]
  G2 --> RL
  CFG[(Rules config)] -. push .-> G1
  CFG -. push .-> G2
  G1 --> S[Backend services]
  G2 --> S
```

Layers matter. Coarse IP limits at the edge (CDN/WAF) stop floods cheaply. The gateway enforces per-identity quotas. And single services may keep their own concurrency limits (bulkheads) as a last line of defense.

## 4. Algorithms

| Algorithm | State per key | Burst behavior | Accuracy | Notes |
|---|---|---|---|---|
| Fixed window counter | 1 int | up to 2x the limit at window edges | low | `INCR` + `EXPIRE`, the simplest |
| Sliding window log | every timestamp | exact | exact | memory O(limit) per key, too costly at scale |
| **Sliding window counter** | 2 ints | smooth | ~approximate (weighted previous window) | great for per-minute quotas |
| **Token bucket** | tokens + last refill time | allows bursts up to capacity | exact for its model | AWS API Gateway, Stripe-style |
| Leaky bucket (queue) | queue | none, constant output | exact | adds latency; good for shaping outbound calls |
| GCRA | 1 timestamp | like token bucket | exact | a neat variant that some libraries use |

**Sliding window counter**: `estimate = current_count + previous_count × (1 − elapsed_fraction_of_current_window)`. Here is an example. The limit is 100/min. You are 30 seconds into the window. Last minute had 80 requests, and this one has 50 so far. So 50 + 80 × 0.5 = 90, and the request is allowed.

**Token bucket**: it has capacity `B` and refill rate `r`. On each request, add `(now − last) × r` tokens, capped at `B`. Then take one token if one is available. It is lazy, so there is no background refill thread.

## 5. Atomic token bucket in Redis

The read-modify-write must be atomic. Otherwise two gateway nodes both read "1 token left" and both allow the request. Lua scripts run atomically on the Redis server.

```lua
-- KEYS[1] = bucket key; ARGV: capacity, refill_per_sec, now_ms, cost
local cap  = tonumber(ARGV[1])
local rate = tonumber(ARGV[2])
local now  = tonumber(ARGV[3])
local cost = tonumber(ARGV[4])
local b = redis.call(''HMGET'', KEYS[1], ''tokens'', ''ts'')
local tokens = tonumber(b[1]) or cap
local ts     = tonumber(b[2]) or now
tokens = math.min(cap, tokens + math.max(0, now - ts) / 1000 * rate)
local allowed = 0
local retry_ms = 0
if tokens >= cost then
  tokens = tokens - cost
  allowed = 1
else
  retry_ms = math.ceil((cost - tokens) / rate * 1000)
end
redis.call(''HSET'', KEYS[1], ''tokens'', tokens, ''ts'', now)
redis.call(''PEXPIRE'', KEYS[1], math.ceil(cap / rate * 1000) + 1000)
return { allowed, math.floor(tokens), retry_ms }
```

Clock source: you can pass the gateway''s time (the nodes then need NTP sync). Or you can call `redis.call(''TIME'')` inside the script, so there is a single clock. Redis time avoids clock skew between gateways.

## 6. Java integration (Spring Cloud Gateway style)

```java
@Component
public class RateLimitFilter implements GlobalFilter, Ordered {
    private final ReactiveStringRedisTemplate redis;
    private final RedisScript<List<Long>> script;            // the Lua above
    private final RuleResolver rules;                          // plan → capacity, rate
    private final LocalLimiter fallback;                       // in-memory token buckets (e.g. Bucket4j)
    private final MeterRegistry metrics;

    @Override
    public Mono<Void> filter(ServerWebExchange ex, GatewayFilterChain chain) {
        String apiKey = ex.getRequest().getHeaders().getFirst("X-Api-Key");
        Rule rule = rules.resolve(apiKey, ex.getRequest().getPath().value());
        String key = "rl:{" + apiKey + "}:" + rule.id();       // hash tag keeps related keys on one shard
        List<String> args = List.of(String.valueOf(rule.capacity()), String.valueOf(rule.ratePerSec()),
                                    String.valueOf(System.currentTimeMillis()), "1");

        return redis.execute(script, List.of(key), args).next()
            .timeout(Duration.ofMillis(5))                       // limiter must be fast or skipped
            .map(r -> new Decision(r.get(0) == 1L, r.get(1), r.get(2)))
            .onErrorResume(e -> {                                // fail open with local approximation
                metrics.counter("ratelimit.fallback").increment();
                return Mono.just(fallback.tryConsume(key, rule));
            })
            .flatMap(d -> {
                var h = ex.getResponse().getHeaders();
                h.add("RateLimit-Limit", String.valueOf(rule.capacity()));
                h.add("RateLimit-Remaining", String.valueOf(d.remaining()));
                if (d.allowed()) return chain.filter(ex);
                ex.getResponse().setStatusCode(HttpStatus.TOO_MANY_REQUESTS);
                h.add(HttpHeaders.RETRY_AFTER, String.valueOf(Math.max(1, d.retryMs() / 1000)));
                return ex.getResponse().setComplete();
            });
    }

    @Override public int getOrder() { return -100; }           // run before routing
    record Decision(boolean allowed, long remaining, long retryMs) {}
}
```

The `RateLimit-*` headers follow the IETF draft. Many APIs still use `X-RateLimit-*`. Pick one and document it.

## 7. Deep dives

### Latency and Redis load

Each check is one network round trip (~0.2-1 ms in the same region). At 500k/s, here are ways to cut the load on Redis:

- **Local pre-aggregation**: each node keeps a local bucket. Every 100 ms or so, it syncs with Redis by consuming a batch of tokens. The overshoot is at most nodes × batch size.
- **Pipelining**: send many keys in one round trip.
- **Local deny cache**: once a key is rejected with `Retry-After: 5`, reject it locally for that time. Don''t ask Redis.

### Hot keys

Say one giant tenant sends 50k/s through one key. That key lives on one Redis shard. Split that tenant''s bucket into N sub-buckets (`rl:{tenant}:0..N-1`), each with capacity/N. Pick the sub-bucket by request hash. It is slightly unfair, but throughput is much better.

### Failure modes

| Failure | Behavior | Why |
|---|---|---|
| Redis timeout / down | fail open to the local limiter, and alert | API availability beats perfect quotas |
| Redis failover (replica promoted) | some counts are lost (async replication) | a short overshoot is acceptable |
| Config service down | keep the last known rules cached | rules rarely change |
| Clock skew | use Redis `TIME` in the script | one clock |

Fail **closed** only for security-critical limits, like login attempts or OTP checks. There, letting traffic through is worse than an outage of that one endpoint.

### Multi-region

A strict global limit needs coordination across regions (~50-150 ms). That is too slow to do inline. You have two options. Split the limit per region (each region gets limit/regions, or a share weighted by traffic). Or count locally and share usage between regions asynchronously (gossip). Then you accept some overshoot during the sync interval.

## 8. Production story

A B2B API kept its per-tenant limits in a single Redis primary. During a Redis failover, the gateway''s Lettuce client waited for its default command timeout (several seconds) on every check. So every API call stalled. The whole platform looked down, even though the backends were healthy. The fix had four parts: a 5 ms limiter timeout, a local Bucket4j fallback sized at limit / node-count, a circuit breaker around the Redis call, and a dashboard that shows the fallback rate. The next failover caused a 10-second window of slightly loose limits. Customers saw no impact.

## 9. Trade-offs

| Decision | Option A | Option B |
|---|---|---|
| Accuracy vs latency | central Redis per request (accurate, +1 ms) | local + periodic sync (fast, some overshoot) |
| Failure policy | fail open (availability) | fail closed (protection) |
| Algorithm | token bucket (bursts OK) | sliding window (smooth, quota-like) |
| Scope | per region (simple, fast) | global (accurate, slow and complex) |

## Common follow-ups

- **"Why not just Nginx `limit_req` or a gateway plugin?"** That is fine for per-node or per-IP limits. But it doesn''t share state across a fleet unless a shared store backs it.
- **"How do you limit by cost, not count?"** Pass `cost` to the script. For example, tokens = estimated rows or LLM tokens. Reconcile the actual cost afterward.
- **"What about concurrency limits?"** Rate limits cap requests per unit of time. Concurrency limits (semaphores, bulkheads) cap in-flight work and protect you from slow backends. You usually need both.
- **"How do clients behave well?"** They honor `Retry-After`, use exponential backoff with jitter, and use client-side token buckets in SDKs.

## Pitfalls

- A non-atomic `GET` then `SET` from the application. It lets in too many requests under concurrency.
- No TTL on keys, so memory grows with every IP that ever called you.
- Fixed windows at minute boundaries that let 2x bursts through.
- Default multi-second Redis client timeouts, which turn the limiter into the outage.
- Limiting only by IP. NAT and mobile carriers put thousands of users behind one address.
' WHERE slug = 'sd-rate-limiter';
UPDATE interview_questions SET title = 'Design a URL shortener (like bit.ly) handling 100M new URLs per month.', spoken_answer = 'I would start by pinning down the requirements. Create a short link, redirect fast, support an optional custom alias and expiry, and track click analytics. A hundred million new links a month is about forty writes a second, maybe four hundred at peak. Reads dominate, say a hundred to one. So that is around four thousand redirects a second on average, and tens of thousands at peak. Over five years that is six billion links, a few terabytes. So storage is not the hard part. The latency and availability of the redirect path are. For the code, I avoid hashing the URL, because then I need collision checks. Instead, each app node leases a block of IDs from a sequence, say a million at a time. It then encodes the number in base sixty two, which fits in seven characters for trillions of links. I would add a small shuffle so codes are not guessable. The data is a plain key value lookup. So DynamoDB, Cassandra, or a partitioned Postgres all work. Redirects hit a CDN and Redis first, because popularity follows a power law. I return 302 when we need analytics. I publish a click event to Kafka asynchronously, so the redirect never waits on analytics. Finally, abuse control matters. Rate limit link creation and scan target URLs for malware.', content = '## TL;DR

A URL shortener is a **read-heavy key-value service**. It has one interesting problem on the write side: generating short, unique codes that people can''t guess. And it has one interesting problem on the read side: serving redirects in single-digit milliseconds with very high availability. The winning design uses **range-allocated 64-bit IDs → base62**, a **KV store** partitioned by code, **CDN + Redis** in front of reads, and **asynchronous click analytics** through Kafka.

## 1. Requirements

**Functional**
- `POST /links` with a long URL returns a short code (optional custom alias, optional expiry).
- `GET /{code}` returns an HTTP redirect to the long URL.
- Click analytics per link (counts, referrer, country, device).
- Owners can disable a link (abuse, takedown).

**Non-functional**
- Redirect p99 < 20 ms at the edge. Availability ≥ 99.99% for redirects (writes can be 99.9%).
- Codes must be unique forever, and ideally not enumerable.
- Analytics can be eventually consistent (seconds to minutes).

## 2. Capacity estimates

| Quantity | Calculation | Result |
|---|---|---|
| Writes | 100M / (30 × 86,400 s) | ≈ **40/s** avg, ~400/s peak |
| Reads | 100:1 read/write | ≈ **4,000/s** avg, 40k/s peak |
| Links over 5 years | 100M × 60 | **6 billion** |
| Row size | code 7 B + URL ~200 B + metadata | ~500 B with overhead |
| Storage | 6B × 500 B | **~3 TB** (+ replicas) |
| Click events | 4k/s × ~200 B | ~70 GB/day raw |
| Key space | 62⁷ | ≈ 3.5 × 10¹² |

The numbers tell you what matters. Storage fits easily on a modest cluster. Write throughput is tiny. The real engineering work is in the read path and in the analytics volume.

## 3. API

```http
POST /v1/links
Authorization: Bearer …
Idempotency-Key: 3c8e…
{ "url": "https://example.com/very/long?x=1", "alias": "promo25", "expiresAt": "2027-01-31T00:00:00Z" }

→ 201 Created
Location: https://sho.rt/promo25
{ "code": "promo25", "shortUrl": "https://sho.rt/promo25", "expiresAt": "2027-01-31T00:00:00Z" }

GET /promo25        → 302 Found, Location: https://example.com/very/long?x=1
GET /v1/links/promo25/stats?from=…&to=…   → aggregated clicks
```

## 4. Data model

```sql
-- Logical model; physically a KV table partitioned by code
CREATE TABLE link (
  code        VARCHAR(16) PRIMARY KEY,   -- partition key
  long_url    TEXT        NOT NULL,
  owner_id    BIGINT,
  created_at  TIMESTAMPTZ NOT NULL,
  expires_at  TIMESTAMPTZ,
  status      SMALLINT    NOT NULL       -- ACTIVE, DISABLED
);
```

Almost every access is `get by code`. So DynamoDB (PK = code, a TTL attribute for expiry), Cassandra, or Postgres hash-partitioned by code all work. A secondary index on `owner_id` serves the "my links" pages. Analytics go to a separate column store (ClickHouse, Druid, or S3 + Athena). They never go to the link table.

## 5. Key generation, the core trade-off

| Option | How | Pros | Cons |
|---|---|---|---|
| Hash(URL) truncated | MD5/SHA-256 → first 7 base62 chars | same URL → same code, stateless | collisions; you must check and retry; the birthday paradox bites at a few million keys per prefix length |
| Random code | 7 random base62 chars | can''t be guessed | a collision check on every insert (conditional put) |
| **Counter + base62** | a global sequence, leased in ranges | no collisions, no read before write | sequential codes can be enumerated unless you permute them |
| Snowflake-style | timestamp + worker + sequence | no coordination | 64-bit values → 11 chars, so longer codes |
| Pre-generated key pool | an offline job fills a table of unused codes | fast handout | an extra service; you must mark keys as used atomically |

My default is **range allocation**. Each node atomically grabs a block (for example 1M IDs) from a tiny coordination table or a DB sequence. It then hands out IDs from memory. If a node crashes, its unused range is lost. That is fine with a space of 3.5 trillion. To stop enumeration, I apply a reversible permutation before encoding. For example, a Feistel network, or multiply by an odd constant mod 62⁷.

```java
/** Leases ID blocks from the database; thread-safe, lock-free in the hot path. */
@Component
public class RangeIdGenerator {
    private static final long BLOCK = 1_000_000;
    private final JdbcClient jdbc;
    private final ReentrantLock refill = new ReentrantLock();
    private volatile Range current = new Range(0, 0);

    public RangeIdGenerator(JdbcClient jdbc) { this.jdbc = jdbc; }

    public long next() {
        while (true) {
            Range r = current;
            long id = r.next.getAndIncrement();
            if (id < r.end) return id;
            refill.lock();
            try {
                if (current == r) {             // only one thread refills
                    long start = jdbc.sql("UPDATE id_block SET next_start = next_start + :b "
                                        + "WHERE name = ''link'' RETURNING next_start - :b")
                                     .param("b", BLOCK).query(Long.class).single();
                    current = new Range(start, start + BLOCK);
                }
            } finally { refill.unlock(); }
        }
    }

    private static final class Range {
        final AtomicLong next; final long end;
        Range(long start, long end) { this.next = new AtomicLong(start); this.end = end; }
    }
}

final class Base62 {
    private static final char[] ALPHABET =
        "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz".toCharArray();
    private static final long SPACE = 3_521_614_606_208L;      // 62^7
    private static final long MULT  = 1_580_030_173L;           // odd, coprime with 62^7

    static String encode7(long id) {
        // id * MULT overflows a long, so do the modular multiply in BigInteger (fine at 400 writes/s)
        long n = BigInteger.valueOf(id).multiply(BigInteger.valueOf(MULT))
                           .mod(BigInteger.valueOf(SPACE)).longValueExact(); // bijection on [0, 62^7)
        char[] out = new char[7];
        for (int i = 6; i >= 0; i--) { out[i] = ALPHABET[(int) (n % 62)]; n /= 62; }
        return new String(out);
    }
}
```

Note: the multiplier must be coprime with 62⁷ (that is, not divisible by 2 or 31). Only then is the mapping a bijection (one-to-one). This stops casual scraping. It is not cryptography.

Custom aliases use a **conditional insert** (`attribute_not_exists(code)` in DynamoDB, `INSERT … ON CONFLICT DO NOTHING` in Postgres). Keep aliases and generated codes in the same namespace. Give generated codes a fixed length or prefix, so they never collide with words users pick.

## 6. Architecture

```mermaid
flowchart LR
  C[Browser] --> CDN["CDN edge (cache 302s briefly)"]
  CDN --> LB[Load balancer]
  LB --> R[Redirect service]
  LB --> W[Link API]
  R --> L1["L1 cache (Caffeine)"]
  R --> RC[(Redis cluster)]
  R --> DB[(KV store: code to url)]
  W --> IDG[ID range allocator]
  W --> DB
  W --> SCAN[URL safety scanner]
  R -- click event --> K[[Kafka clicks topic]]
  K --> AGG[Stream aggregator]
  AGG --> OLAP[(ClickHouse)]
```

Split the read and write services. They scale differently, and the redirect path should depend on as few things as possible.

## 7. Deep dives on bottlenecks

### The redirect path

Popularity follows a power law. A tiny share of links gets most of the clicks. So we use layers:

1. **CDN**: cache the redirect response for a short time (for example `Cache-Control: public, max-age=60`). This absorbs viral spikes. But clicks served at the edge don''t reach your origin. So collect analytics from CDN logs, or keep the TTL short.
2. **In-process L1** (Caffeine, a few hundred thousand entries): sub-microsecond lookups for the hottest codes. This also protects Redis from a hot key.
3. **Redis**: cache-aside with a TTL plus jitter. Also cache negative lookups ("not found") for a short time. Then scanners that guess codes don''t hammer the database.
4. **KV store**: a single-partition point read, a few milliseconds.

```java
@GetMapping("/{code:[0-9A-Za-z]{4,16}}")
ResponseEntity<Void> redirect(@PathVariable String code, HttpServletRequest req) {
    LinkTarget t = cache.get(code, linkRepo::findActive);   // L1 → Redis → DB
    if (t == null || t.isExpired(clock.instant())) return ResponseEntity.notFound().build();
    clicks.publishAsync(new ClickEvent(code, clock.instant(), req.getHeader("Referer"),
                                       req.getHeader("User-Agent"), clientIp(req)));
    return ResponseEntity.status(HttpStatus.FOUND)
                         .location(URI.create(t.longUrl()))
                         .header(HttpHeaders.CACHE_CONTROL, "private, max-age=0")
                         .build();
}
```

`publishAsync` uses a Kafka producer with `acks=1` or `acks=all` and `linger.ms` batching. If Kafka is down, drop the event or buffer it locally. Don''t fail the redirect. Analytics are never allowed to break redirects.

### 301 vs 302 (vs 307/308)

| Code | Browser caches? | Analytics | Use when |
|---|---|---|---|
| 301 Moved Permanently | yes, maybe forever | you lose repeat clicks | static links, no analytics needed |
| 302 Found | no (unless headers say so) | every click reaches you | the default for shorteners |
| 307 / 308 | like 302 / 301, but keep the method | same | rarely matters for GET |

### Analytics at scale

Click events land in Kafka, partitioned by code. A stream job (Kafka Streams or Flink) pre-aggregates per code per minute and writes to ClickHouse. Raw events go to S3 for reprocessing. Hot links create hot partitions. If a single link can get tens of thousands of clicks per second, pre-aggregate in the producer. Count locally for one second, then emit one event.

### Expiry and deletion

Store `expires_at`. Check it lazily on read, and let DynamoDB TTL or a background job delete rows later. On disable, purge the CDN and Redis. Takedowns must be fast, so send explicit CDN invalidations.

## 8. Production story

A marketing team puts one link in a TV ad. Traffic jumps from 4k/s to 120k/s on a single code within seconds. With only Redis, every request for that key lands on one Redis shard. That shard''s single-threaded command loop gets saturated. What saves you is the CDN cache plus the in-process L1 cache. The origin sees a few hundred requests per second, and Redis sees almost nothing for that key. The analytics topic is partitioned by code, so it gets one hot partition. Aggregating in the producer fixes it. The lesson: design the read path for the hottest key, not the average key.

## 9. Trade-offs summary

| Decision | Choice | Why | Cost |
|---|---|---|---|
| Code generation | range-leased counter + permutation | no collisions, no coordination per write | ranges are lost on a crash |
| Store | KV (DynamoDB/Cassandra) | point reads, linear scale | weaker ad-hoc queries |
| Redirect | 302 + async events | analytics without added latency | more origin load than 301 |
| Caching | CDN + L1 + Redis | absorbs viral spikes | takedowns need invalidation |

## Common follow-ups

- **"Same long URL twice: same code?"** Usually no. Different owners want separate analytics. If you need dedup, keep an index from `hash(url, owner)` to the existing code.
- **"How do you make it multi-region?"** Redirects are mostly reads. Replicate the KV store globally (DynamoDB global tables) and serve reads locally. Give each region its own ID ranges, so writes never conflict.
- **"How short can codes be?"** 6 chars = 56 billion, enough for decades at this rate. 7 gives you headroom.
- **"How do you stop abuse?"** Rate limit creation per account/IP. Check URLs against Safe Browsing-style lists at creation and from time to time. Show a warning page (interstitial) for flagged links.

## Pitfalls

- Hashing URLs and ignoring collisions, or doing read-then-write without a conditional put.
- Sequential, guessable codes that let anyone enumerate private links.
- Writing analytics synchronously in the redirect path.
- Using 301 and then wondering why click counts are low.
- Forgetting negative caching, so bots that guess codes hit the database.
' WHERE slug = 'sd-url-shortener';
UPDATE interview_questions SET title = 'What are the most important API security risks (OWASP API Top 10) and how do you prevent them in Spring?', spoken_answer = 'The OWASP API Security Top 10 from 2023 is mostly about authorization, not injection. Number one is broken object level authorization. Think of an endpoint like get order by ID. It checks that you are logged in, but not that the order is yours. So if you change the ID in the URL, you see other customers'' data. I prevent this by putting ownership into the query itself, like find by ID and customer ID, or by using a method security check. And I write tests where user A tries to read user B''s resources. Next is broken authentication. Here I rely on the Spring Security OAuth2 resource server. I validate issuer, audience and expiry, and I keep tokens short lived. Broken property level authorization covers mass assignment and oversharing. So I never bind requests to JPA entities. I use explicit request and response DTOs. Unrestricted resource consumption means rate limits, max page sizes, body size limits and timeouts. Function level authorization means admin endpoints are deny by default. Then there are sensitive business flows, like checkout or OTP, that need anti automation. There is SSRF when we fetch URLs that users give us. There is security misconfiguration, like exposed actuator endpoints or stack traces. There is poor inventory of old API versions. And there is trusting third party APIs blindly. On top of that, I keep parameterized queries, dependency scanning, and secrets in a vault as basic hygiene.', content = '## TL;DR

APIs expose object IDs and business logic directly. So the top risks are **authorization failures**. They come at three levels: object-level (BOLA), property-level (mass assignment, over-exposure), and function-level. After that come **authentication** flaws, **resource consumption** (DoS and cost), **business-flow abuse**, **SSRF**, **misconfiguration**, **inventory** gaps, and **unsafe consumption of third-party APIs**. In Spring, the answer is: an OAuth2 resource server, a deny-by-default `SecurityFilterChain`, ownership in every query, explicit DTOs, limits everywhere, and tests that try to break authorization.

## The OWASP API Security Top 10 (2023)

| # | Risk | Typical bug | Spring-side prevention |
|---|---|---|---|
| API1 | **Broken Object Level Authorization (BOLA)** | `GET /orders/{id}` returns any order | ownership in queries, `@PreAuthorize`/`@PostAuthorize`, tenant filters, cross-user tests |
| API2 | Broken Authentication | unsigned or unvalidated JWT, no brute-force protection | `oauth2ResourceServer().jwt()`, validate `iss`/`aud`/`exp`, short-lived tokens, rate-limited login, MFA |
| API3 | Broken Object Property Level Authorization | the client sets `role` through JSON; the response leaks `passwordHash` | separate request/response DTOs; `@JsonIgnore` is not enough as a strategy |
| API4 | Unrestricted Resource Consumption | `?size=1000000`, huge uploads, expensive SMS sends | max page size, body/multipart limits, timeouts, rate limits, cost quotas |
| API5 | Broken Function Level Authorization | normal users can reach `/admin/users` | deny by default, role checks per route and method, a separate admin surface |
| API6 | Unrestricted Access to Sensitive Business Flows | bots buy all the stock, OTP or referral abuse | velocity limits, device fingerprinting, CAPTCHA/step-up at the flow level |
| API7 | Server Side Request Forgery (SSRF) | "import from URL" fetches `http://169.254.169.254/` | allow-list hosts, block private ranges, resolve then validate, IMDSv2, egress proxy |
| API8 | Security Misconfiguration | stack traces, loose CORS, open actuator | Problem Details without internals, CORS allow-list, locked-down actuator, headers |
| API9 | Improper Inventory Management | a forgotten `/v1` or staging API with weaker controls | an API catalog, exposure only through the gateway, retire old versions |
| API10 | Unsafe Consumption of APIs | trusting partner responses, following redirects blindly | validate upstream data, timeouts, TLS verification, size limits |

## API1: BOLA in depth

```mermaid
sequenceDiagram
  participant Att as Attacker (user 7)
  participant API as Orders API
  participant DB
  Att->>API: GET /orders/1001 (own order)
  API->>DB: SELECT * FROM orders WHERE id = 1001
  DB-->>API: order of user 7
  Att->>API: GET /orders/1002 (changed ID)
  API->>DB: SELECT * FROM orders WHERE id = 1002
  DB-->>API: order of user 9
  API-->>Att: 200 with another customer''s data
  Note over Att,DB: Authentication passed, authorization never checked ownership
```

Random UUIDs make guessing harder, but they are **not** authorization. IDs leak through logs, referrers, and shared links.

```java
@RestController
@RequestMapping("/v1/orders")
class OrderController {
    private final OrderRepository orders;
    OrderController(OrderRepository orders) { this.orders = orders; }

    @GetMapping("/{id}")
    OrderView get(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
        UUID customerId = UUID.fromString(jwt.getSubject());
        return orders.findByIdAndCustomerId(id, customerId)            // ownership is part of the query
                     .map(OrderView::from)                               // response DTO: only intended fields
                     .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND)); // 404: don''t reveal existence
    }
}

interface OrderRepository extends JpaRepository<Order, UUID> {
    Optional<Order> findByIdAndCustomerId(UUID id, UUID customerId);
}
```

For more complex rules (support agents, shared resources, tenants), put the decision in one central place:

```java
@Component("authz")
class OrderAuthz {
    private final OrderRepository orders;
    OrderAuthz(OrderRepository orders) { this.orders = orders; }
    boolean canRead(UUID orderId, Authentication auth) {
        if (auth.getAuthorities().stream().anyMatch(a -> a.getAuthority().equals("SCOPE_orders:read-all"))) return true;
        return orders.existsByIdAndCustomerId(orderId, UUID.fromString(auth.getName()));
    }
}

@PreAuthorize("@authz.canRead(#id, authentication)")
public OrderView getForSupport(UUID id) { ... }
```

Multi-tenant systems add a **tenant filter at the data layer**. This can be Hibernate `@TenantId` / filters, or Postgres row-level security keyed by a session variable. Then a forgotten check in one endpoint doesn''t leak data across tenants.

## Authentication and the filter chain

```java
@Configuration
@EnableMethodSecurity
class SecurityConfig {
    @Bean
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http
            .csrf(csrf -> csrf.disable())                                  // stateless bearer-token API, no cookies
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(a -> a
                .requestMatchers("/actuator/health/**").permitAll()
                .requestMatchers("/v1/admin/**").hasAuthority("SCOPE_admin")      // API5
                .requestMatchers(HttpMethod.DELETE, "/v1/**").hasAuthority("SCOPE_write")
                .requestMatchers("/v1/**").authenticated()
                .anyRequest().denyAll())                                    // deny by default
            .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))    // signature + exp/nbf + issuer
            .build();
    }

    @Bean
    JwtDecoder jwtDecoder(@Value("${spring.security.oauth2.resourceserver.jwt.issuer-uri}") String issuer) {
        NimbusJwtDecoder decoder = JwtDecoders.fromIssuerLocation(issuer);
        OAuth2TokenValidator<Jwt> audience = new JwtClaimValidator<List<String>>("aud",
                aud -> aud != null && aud.contains("orders-api"));         // reject tokens minted for other APIs
        decoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(JwtValidators.createDefaultWithIssuer(issuer), audience));
        return decoder;
    }
}
```

Note: disabling CSRF is correct only for APIs that authenticate with `Authorization` headers. If the API uses session cookies (for example, a BFF), keep CSRF protection on.

## API3: mass assignment and data exposure

```java
// BAD: client can send {"email": "...", "role": "ADMIN", "creditLimit": 1000000}
@PatchMapping("/users/me") User update(@RequestBody User entity) { return repo.save(entity); }

// GOOD: request DTO contains only what the caller may change
record UpdateProfileRequest(@Size(max = 100) String displayName, @Email String email) {}
record UserView(UUID id, String displayName, String email) {           // no hash, no internal flags
    static UserView from(User u) { return new UserView(u.getId(), u.getDisplayName(), u.getEmail()); }
}
```

## API4 and API6: limits and abuse

```yaml
spring:
  servlet:
    multipart:
      max-file-size: 5MB
      max-request-size: 6MB
server:
  tomcat:
    max-swallow-size: 2MB
    connection-timeout: 5s
```

Add more on top. Put `@Max(100)` on the page size. Set query timeouts (`spring.jpa.properties.jakarta.persistence.query.timeout`). Add rate limits per client at the gateway. Add per-user quotas on expensive operations (SMS, exports, LLM calls). And add velocity checks at the flow level, for example max 5 OTP attempts per phone per hour, failing closed.

## API7: SSRF

```java
URI validateOutbound(String raw) throws Exception {
    URI uri = URI.create(raw);
    if (!Set.of("https").contains(uri.getScheme())) throw new IllegalArgumentException("scheme");
    if (!ALLOWED_HOSTS.contains(uri.getHost())) throw new IllegalArgumentException("host");  // allow-list beats deny-list
    for (InetAddress a : InetAddress.getAllByName(uri.getHost())) {
        if (a.isLoopbackAddress() || a.isSiteLocalAddress() || a.isLinkLocalAddress() || a.isAnyLocalAddress())
            throw new IllegalArgumentException("internal address");     // blocks 10/8, 192.168/16, 169.254/16, 127/8
    }
    return uri;   // also: disable redirects in the HTTP client, or re-validate every hop (DNS rebinding)
}
```

On AWS, enforce **IMDSv2** (session tokens, hop limit 1). Then a basic SSRF can''t read instance credentials. Also route outbound traffic through an egress proxy with an allow-list.

## API8: misconfiguration checklist

- Set `server.error.include-stacktrace=never`, and return Problem Details without SQL or class names.
- Actuator: expose only `health`, `info`, and `prometheus`. Put management on a separate port that the internet can''t reach.
- CORS: list origins explicitly. Never use `*` with credentials.
- Add security headers (HSTS, `X-Content-Type-Options`). Allow TLS 1.2+ only.
- Keep no secrets in properties files or images. Use Vault or AWS Secrets Manager.

## Defense in depth

```mermaid
flowchart LR
  C[Client] --> W["WAF + rate limits"]
  W --> G["API gateway: authN, quotas, schema validation"]
  G --> S["Spring service: authZ per object and field, DTOs, limits"]
  S --> D["Data layer: tenant filters / RLS, least-privilege DB user"]
  S --> O["Outbound: egress allow-list, timeouts"]
```

No single layer is enough. A gateway can authenticate, but it rarely knows who owns order 1002. That check must live in the service.

## Production story

A penetration test of a B2B invoicing API found a problem. `GET /v1/invoices/{id}` only checked for a valid token. The IDs were UUIDs, so the team thought it was safe. But invoice URLs were in emails, and customers forwarded those emails to their accountants. The accountants'' tokens (from other companies) could fetch the invoices. The fix had three parts. They used `findByIdAndTenantId` in all repositories. They added a Hibernate tenant filter as a safety net. And they built an automated test suite. It logs in as tenant A, replays every recorded request against tenant B''s resources, and expects 404. The suite caught two more endpoints, including an export job that everyone had missed.

## Common follow-ups

- **"Where should authorization live: gateway or service?"** Do coarse checks (authenticated, scopes) at the gateway. Do object and field authorization in the service, close to the data.
- **"JWT or opaque tokens?"** JWTs avoid a call on every request, but you can''t revoke them before they expire. Keep them short-lived (minutes) and use refresh tokens. Or use opaque tokens with introspection for high-risk APIs.
- **"Is SQL injection still relevant?"** It moved down the list, because ORMs and parameterized queries are now standard. But native queries built from strings, and dynamic `ORDER BY`, still cause it.
- **"How do you test this all the time?"** Run authorization tests in CI, DAST in staging, and dependency scanning (OWASP Dependency-Check, Dependabot). Add regular pentests.

## Pitfalls

- Treating authentication as authorization.
- Relying on IDs that can''t be guessed, instead of ownership checks.
- Binding request bodies directly to JPA entities.
- No limit on page sizes and uploads.
- Exposing actuator endpoints or old API versions to the public.
- Fetching URLs that users give you, with redirects on and no address checks.
' WHERE slug = 'sec-owasp-api-security';
UPDATE interview_questions SET title = 'Describe the Spring bean lifecycle and scopes. How do you inject a prototype into a singleton?', spoken_answer = 'The lifecycle starts before any object exists. Spring first collects bean definitions from component scanning, Bean methods and auto configuration. BeanFactoryPostProcessors can still change those definitions. That is how property placeholders get resolved. Then, for each singleton, Spring creates the bean through the constructor. It injects the remaining dependencies and calls the Aware callbacks. Then it runs every BeanPostProcessor, before and after initialization. In between, PostConstruct, afterPropertiesSet and any custom init method run. The after initialization step is the important one. That is where Spring wraps the bean in a proxy for Transactional, Async or caching. So the object other beans receive is often the proxy, not my class. On shutdown, PreDestroy and destroy methods run, but never for prototypes. Now scopes. Singleton is the default and means one per container. So it must be stateless or thread safe. Prototype gives a new instance per lookup. And there are request, session and application scopes for web apps. If I inject a prototype straight into a singleton, I only get one instance, created once. To get a fresh one each time, I inject an ObjectProvider and call getObject. For request and session beans, I use a scoped proxy. I stick to constructor injection, so dependencies are final and circular dependencies fail fast.', content = '## TL;DR

A Spring bean goes through two big phases. First comes **definition processing** (only metadata, no objects yet). Then comes **instance creation**: constructor → injection → aware callbacks → post-processors → init → ready → destroy. In practice, the step that matters most is `BeanPostProcessor.postProcessAfterInitialization`. That is where AOP proxies (`@Transactional`, `@Async`, `@Cacheable`, `@Validated`) replace your object. Scope decides *how many* instances exist and *when* they are created. If you inject a short-lived scope into a long-lived one, you need indirection (`ObjectProvider`, `@Lookup` or a scoped proxy). Otherwise you silently get one shared instance forever.

## Phase 1: definitions, not objects

When `SpringApplication.run` refreshes the `ApplicationContext`, it first builds a registry of `BeanDefinition`s. Each one holds the class name, scope, constructor arguments, init/destroy method names, `@Lazy`, `@Primary`, `@DependsOn`, and so on.

1. **Sources**: `@ComponentScan` (`@Component`, `@Service`, `@Repository`, `@Controller`), `@Configuration` classes with `@Bean` methods, `@Import`, and Boot auto-configurations whose `@Conditional*` checks pass.
2. **`BeanDefinitionRegistryPostProcessor`** can register more definitions. `ConfigurationClassPostProcessor` is the famous one. It parses `@Configuration` classes, and it is the reason component scanning happens at all.
3. **`BeanFactoryPostProcessor`** can change definitions before any regular bean exists. `PropertySourcesPlaceholderConfigurer` resolves `${...}` placeholders here.

These run before normal beans exist. So a `@Bean` method that returns a `BeanFactoryPostProcessor` should be `static`. If it isn''t, Spring must create the enclosing configuration class too early. You get a log warning, and `@Value` injection breaks in that class.

## Phase 2: creating a singleton

```mermaid
flowchart TD
    A["Instantiate (constructor injection)"] --> B["Populate properties (field and setter injection, @Value)"]
    B --> C["Aware callbacks: BeanNameAware, BeanFactoryAware, ApplicationContextAware"]
    C --> D["BeanPostProcessor.postProcessBeforeInitialization"]
    D --> E["@PostConstruct"]
    E --> F["InitializingBean.afterPropertiesSet"]
    F --> G["custom initMethod"]
    G --> H["BeanPostProcessor.postProcessAfterInitialization (AOP proxy created)"]
    H --> I["Bean ready, SmartInitializingSingleton, ContextRefreshedEvent"]
    I --> J["Shutdown: @PreDestroy, DisposableBean.destroy, destroyMethod"]
```

Here are a few details interviewers like:

- **`@PostConstruct` is itself handled by a post-processor** (`CommonAnnotationBeanPostProcessor`), in its "before initialization" hook. That is why it runs before `afterPropertiesSet`. In the same way, `AutowiredAnnotationBeanPostProcessor` handles `@Autowired` field injection while properties are populated.
- **Proxies are created after init.** Inside `@PostConstruct`, `this` is the raw object. So if you call a `@Transactional` method from there, it runs *without* a transaction. If you need transactional startup work, listen for `ApplicationReadyEvent`. Or implement `SmartInitializingSingleton` (it is called once all non-lazy singletons exist).
- **Destroy order is the reverse of dependency order.** A bean is destroyed before the beans it depends on. For `@Bean` methods, Spring automatically infers a destroy method named `close` or `shutdown`. That is why `HikariDataSource` is closed for you.
- **Graceful shutdown**: `SmartLifecycle` beans (the embedded web server, Kafka listener containers, schedulers) stop in phases *before* the destroy callbacks run. The time budget is `spring.lifecycle.timeout-per-shutdown-phase` (30s by default). Graceful web-server shutdown is on by default since Boot 3.4.

```java
@Component
class PriceCache implements SmartInitializingSingleton {

    private final PriceClient client;
    private final Map<String, BigDecimal> cache = new ConcurrentHashMap<>();

    PriceCache(PriceClient client) {          // 1. constructor injection
        this.client = client;
    }

    @PostConstruct                              // 2. dependencies present, proxies NOT yet applied
    void validate() {
        Objects.requireNonNull(client, "client");
    }

    @Override
    public void afterSingletonsInstantiated() { // 3. whole context is wired, proxies exist
        cache.putAll(client.loadAll());
    }

    @PreDestroy                                 // 4. on context close (singletons only)
    void flush() {
        cache.clear();
    }
}
```

## Scopes

| Scope | Instances | Created | Destroy callbacks | Typical use |
|---|---|---|---|---|
| `singleton` (default) | one per container | eagerly at startup (unless `@Lazy`) | yes | services, repositories, clients |
| `prototype` | one per lookup/injection | on demand | **no**, the caller owns it | stateful builders, helpers that are not thread-safe |
| `request` | one per HTTP request | first access in the request | yes, at request end | per-request context |
| `session` | one per HTTP session | first access in the session | yes, when the session expires | user preferences, wizards |
| `application` | one per `ServletContext` | first access | yes | rarely needed |
| `websocket` | one per WebSocket session | first access | yes | STOMP session state |

In Spring, "singleton" means one per container per bean *name*. It is not the GoF pattern. Two `@Bean` methods that return the same type give you two singletons. What really matters is concurrency. Every request thread (or virtual thread) shares a singleton. So it must be **stateless**, or hold only thread-safe state.

## The scope mismatch problem

Dependencies are injected **once**, when the consumer is created. So a singleton captures whatever instance existed at that moment.

```java
@Component
@Scope(ConfigurableBeanFactory.SCOPE_PROTOTYPE)
class CsvReportBuilder {               // not thread-safe: accumulates rows
    private final List<String> rows = new ArrayList<>();
    CsvReportBuilder add(String r) { rows.add(r); return this; }
    String build() { return String.join("\n", rows); }
}

@Service
class BrokenReportService {
    private final CsvReportBuilder builder;   // injected ONCE, shared by all threads
    BrokenReportService(CsvReportBuilder builder) { this.builder = builder; }
}
```

Now every request appends to the same list. That is a data leak between users and a race condition. Here are the fixes, in order of preference.

### 1. `ObjectProvider` (preferred)

```java
@Service
class ReportService {
    private final ObjectProvider<CsvReportBuilder> builders;

    ReportService(ObjectProvider<CsvReportBuilder> builders) {
        this.builders = builders;
    }

    String export(List<Order> orders) {
        CsvReportBuilder b = builders.getObject();      // new instance per call
        orders.forEach(o -> b.add(o.id() + "," + o.total()));
        return b.build();
    }
}
```

`ObjectProvider` also offers `getIfAvailable`, `getIfUnique` and `stream()`. These help with optional or multiple beans. It also resolves lazily. `jakarta.inject.Provider` works the same way, if you want to keep Spring types out of the class.

### 2. `@Lookup` method injection

Spring subclasses your bean with CGLIB. It overrides the annotated method so that it calls `getBean`. This works, but not for beans created by `@Bean` factory methods. And it is more magic than most teams want.

### 3. Scoped proxy (for request/session)

```java
@Component
@RequestScope   // = @Scope(value = "request", proxyMode = ScopedProxyMode.TARGET_CLASS)
class TenantContext {
    private String tenantId;
    // getters/setters
}
```

The singleton receives a CGLIB proxy. Every method call looks up the real instance for the *current* request. This is ideal for web scopes. But it is a poor fit for prototypes. Each method call on a prototype proxy creates a **new** target. So `b.add(...)` and `b.build()` would hit different objects.

### 4. Just use `new`

If the "prototype" has no injected dependencies, use a plain constructor or a static factory. That is simpler and faster than asking the container. Prototype beans only earn their place when they need injection or AOP.

## Circular dependencies

With constructor injection, if A needs B and B needs A, Spring can build neither. It throws `BeanCurrentlyInCreationException`. Since Boot 2.6, `spring.main.allow-circular-references` defaults to `false`. So even field-injection cycles fail at startup. (Spring used to resolve those through "early singleton references".) Treat a cycle as a design smell. Move the shared logic into a third bean, publish an application event, or invert the dependency. `@Lazy` on one constructor parameter breaks the cycle by injecting a proxy. But it hides the problem instead of fixing it.

## Production story

A team stored the current user''s locale in a field of a singleton `@Service` "for convenience". They set it at the start of each request. It worked under light QA traffic. Under load, users sometimes got emails in another customer''s language. Worse, one export contained another tenant''s header. A thread dump showed nothing, because nothing was blocked. It was a plain data race on shared state. The fix was to make the service stateless and pass the locale explicitly. For the few places where passing the parameter through was awkward, they used a `@RequestScope` `RequestContext` bean. We also added an ArchUnit rule that flags non-final fields in `@Service` classes, so review catches it.

## Common follow-ups

- **"Where exactly is the `@Transactional` proxy created?"** In `postProcessAfterInitialization`, by the auto-proxy creator (`AnnotationAwareAspectJAutoProxyCreator`). For circular references, it can be created earlier through `getEarlyBeanReference`.
- **"JDK proxy or CGLIB?"** Boot defaults to CGLIB (`spring.aop.proxy-target-class=true`), so classes without interfaces get proxied too. CGLIB cannot proxy `final` classes or methods.
- **"Do prototype beans get `@PreDestroy`?"** No. The container forgets them after it hands them out. You release the resources yourself.
- **"`@Lazy` singleton vs prototype?"** `@Lazy` delays creating the single instance until first use. Prototype creates many instances.
- **"Is a singleton bean thread-safe?"** Spring gives no guarantee. It is thread-safe only if you write it that way.
- **"`@Configuration` vs `@Component` with `@Bean` methods?"** `@Configuration` (full mode) is enhanced by CGLIB, so calls between bean methods return the same singleton. With `proxyBeanMethods = false` (lite mode), a direct call creates a new object. Boot auto-configurations use lite mode for faster startup.

## Pitfalls

- Calling transactional or async methods from `@PostConstruct` and expecting proxy behavior.
- Mutable instance fields in singleton services or controllers.
- Injecting a prototype or request-scoped bean directly into a singleton, without a provider or proxy.
- Non-static `@Bean` methods that return `BeanFactoryPostProcessor`.
- Heavy I/O in constructors or `@PostConstruct`. It slows startup and breaks readiness probes. Prefer `ApplicationReadyEvent` for warm-up.
- Expecting destroy callbacks on prototypes. Or relying on shutdown hooks when the pod gets `SIGKILL` after the termination grace period.
' WHERE slug = 'spring-bean-lifecycle-scopes';
UPDATE interview_questions SET title = 'How does Spring Boot auto-configuration work? How would you write a custom starter?', spoken_answer = 'SpringBootApplication combines three annotations. The interesting one is EnableAutoConfiguration. It imports a deferred import selector. That selector reads the AutoConfiguration dot imports file from every jar on the classpath. So each library advertises its own configuration classes. The selector is deferred, so those classes are processed after my own configuration. That is exactly what makes ConditionalOnMissingBean work. If I defined my own DataSource or ObjectMapper, Boot sees it and backs off. Conditions guard every auto configuration. Mostly ConditionalOnClass, so it only turns on when the library is present. ConditionalOnProperty for feature switches. And ConditionalOnMissingBean for defaults I can override. Ordering between them uses the after and before attributes of the AutoConfiguration annotation. When something is configured in a way I don''t expect, I start the app with the debug flag. That gives me the conditions evaluation report. Or I call the actuator conditions endpoint. For a custom starter, I create an autoconfigure module. It has a configuration class, a typed ConfigurationProperties record, the conditions, and the imports file. I add a thin starter module that only pulls in dependencies. I test it with ApplicationContextRunner. At my last company, we used this to standardize tracing, logging and HTTP client timeouts across about forty services.', content = '## TL;DR

Auto-configuration is **just regular `@Configuration` classes**. Spring Boot finds them through a well-known file in each jar. It evaluates them **after** your own configuration, and `@Conditional` checks guard each one. The design idea is "opinionated defaults that back off". Boot provides a bean only if three things are true: the library is on the classpath, the feature is enabled, and you have not defined your own bean. A custom starter packages the same mechanism for your company''s cross-cutting concerns.

## The mechanism step by step

`@SpringBootApplication` = `@SpringBootConfiguration` + `@ComponentScan` + `@EnableAutoConfiguration`.

```mermaid
flowchart TD
    A["@EnableAutoConfiguration"] --> B["AutoConfigurationImportSelector (DeferredImportSelector)"]
    B --> C["Read META-INF/spring/...AutoConfiguration.imports from all jars"]
    C --> D["Remove exclusions (exclude attribute, spring.autoconfigure.exclude)"]
    D --> E["Fast filter via precomputed metadata (OnClass, OnBean, OnWebApplication)"]
    E --> F["Sort by before/after and @AutoConfigureOrder"]
    F --> G["Parse each class, evaluate @Conditional on class and @Bean methods"]
    G --> H["Register surviving bean definitions"]
```

Key details:

1. **The imports file.** Since Boot 2.7, auto-configurations are listed in `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`, one fully qualified class per line. Boot 3.0 removed support for registering auto-configurations through `spring.factories`. (That file is still used for other extension points, such as `EnvironmentPostProcessor` and failure analyzers.)
2. **Deferred import.** `AutoConfigurationImportSelector` is a `DeferredImportSelector`. So it runs after Spring has parsed all user `@Configuration` and component-scanned classes. This ordering is why `@ConditionalOnMissingBean` can see *your* beans.
3. **Fast filtering.** Spring Boot''s annotation processor (`spring-boot-autoconfigure-processor`) writes `META-INF/spring-autoconfigure-metadata.properties` at build time. It records each class''s `@ConditionalOnClass` targets. With this, Boot can drop most of the ~150 candidate configurations **without loading their classes**. That matters for startup time.
4. **Ordering.** Use `@AutoConfiguration(after = DataSourceAutoConfiguration.class)` or `before = ...`. Ordering only affects auto-configs relative to each other. Your own config always comes first.
5. **Exclusion.** Use `@SpringBootApplication(exclude = ...)` or `spring.autoconfigure.exclude=...` in properties.

## The condition annotations you actually use

| Annotation | Matches when | Typical use |
|---|---|---|
| `@ConditionalOnClass` / `OnMissingClass` | the class is (not) on the classpath | turn on only if the library is present |
| `@ConditionalOnBean` / `OnMissingBean` | a bean of that type/name does (not) exist | a default you can override |
| `@ConditionalOnProperty` | the property has a value (with `matchIfMissing`) | feature flag |
| `@ConditionalOnWebApplication` (`type = SERVLET/REACTIVE`) | app type | MVC vs WebFlux variants |
| `@ConditionalOnSingleCandidate` | exactly one bean (or one primary) | wiring to "the" DataSource |
| `@ConditionalOnResource` | the resource exists | optional config files |
| `@ConditionalOnThreading(VIRTUAL)` | virtual threads are enabled (Boot 3.2+) | executor choice |
| `@ConditionalOnCloudPlatform` | running on Kubernetes, etc. | platform defaults |

`@ConditionalOnBean`/`OnMissingBean` only see beans registered *so far*. So they are reliable in auto-configuration classes (which are processed last). But they are fragile in your own `@Configuration` classes. Also, prefer putting `@ConditionalOnClass` at the class level. A `@Bean` method whose return type is missing from the classpath can fail during introspection.

## Debugging "why is this bean here (or not)?"

- `java -jar app.jar --debug` (or `debug=true`) prints the **CONDITIONS EVALUATION REPORT**. It shows positive matches, negative matches with the reason (`@ConditionalOnClass did not find required class ...`), exclusions, and unconditional classes.
- `/actuator/conditions` shows the same report at runtime. `/actuator/beans` lists beans and their dependencies. `/actuator/configprops` shows bound properties (sanitized).
- In tests, `ApplicationContextRunner` reproduces any mix of classpath and properties in milliseconds.

## Writing a custom starter

The convention is two modules. An `acme-http-spring-boot-autoconfigure` module holds the code. An `acme-http-spring-boot-starter` module (a POM with no code) depends on it, plus the libraries it configures. Third-party starters should **not** start with `spring-boot-`. That prefix is reserved for the Spring team.

```java
@AutoConfiguration(after = RestClientAutoConfiguration.class)
@ConditionalOnClass(RestClient.class)
@ConditionalOnProperty(prefix = "acme.http", name = "enabled", matchIfMissing = true)
@EnableConfigurationProperties(AcmeHttpProperties.class)
public class AcmeHttpAutoConfiguration {

    @Bean
    @ConditionalOnMissingBean
    CorrelationIdInterceptor correlationIdInterceptor() {
        return new CorrelationIdInterceptor();
    }

    @Bean
    @ConditionalOnMissingBean(name = "acmeRestClient")
    RestClient acmeRestClient(RestClient.Builder builder,          // Boot''s prototype builder
                              AcmeHttpProperties props,
                              CorrelationIdInterceptor correlation) {
        var settings = ClientHttpRequestFactorySettings.defaults()
                .withConnectTimeout(props.connectTimeout())
                .withReadTimeout(props.readTimeout());
        return builder
                .baseUrl(props.baseUrl().toString())
                .requestFactory(ClientHttpRequestFactoryBuilder.detect().build(settings))
                .requestInterceptor(correlation)
                .build();
    }
}

@ConfigurationProperties("acme.http")
@Validated
public record AcmeHttpProperties(
        @NotNull URI baseUrl,
        @DefaultValue("2s") Duration connectTimeout,
        @DefaultValue("5s") Duration readTimeout,
        @DefaultValue("true") boolean enabled) {}
```

```text
# src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports
com.acme.http.AcmeHttpAutoConfiguration
```

Add `spring-boot-configuration-processor` as an annotation processor. It generates `spring-configuration-metadata.json`, so IDEs get autocomplete and docs for `acme.http.*`. Also add `spring-boot-autoconfigure-processor` for the fast-filter metadata.

### Testing it

```java
class AcmeHttpAutoConfigurationTest {

    private final ApplicationContextRunner runner = new ApplicationContextRunner()
            .withConfiguration(AutoConfigurations.of(
                    RestClientAutoConfiguration.class, AcmeHttpAutoConfiguration.class))
            .withPropertyValues("acme.http.base-url=https://api.acme.test");

    @Test
    void createsClientByDefault() {
        runner.run(ctx -> assertThat(ctx).hasBean("acmeRestClient"));
    }

    @Test
    void backsOffWhenUserDefinesOwnClient() {
        RestClient custom = RestClient.create();
        runner.withBean("acmeRestClient", RestClient.class, () -> custom)
              .run(ctx -> assertThat(ctx.getBean("acmeRestClient")).isSameAs(custom));
    }

    @Test
    void disabledByProperty() {
        runner.withPropertyValues("acme.http.enabled=false")
              .run(ctx -> assertThat(ctx).doesNotHaveBean("acmeRestClient"));
    }

    @Test
    void notActiveWithoutRestClientOnClasspath() {
        runner.withClassLoader(new FilteredClassLoader(RestClient.class))
              .run(ctx -> assertThat(ctx).doesNotHaveBean(AcmeHttpAutoConfiguration.class));
    }
}
```

## Design guidelines for a good starter

| Do | Don''t |
|---|---|
| Make every bean overridable with `@ConditionalOnMissingBean` | Force a bean the user cannot replace |
| Use typed, validated `@ConfigurationProperties` records | Scatter `@Value` strings around |
| Guard on classes with `@ConditionalOnClass` | Assume optional libraries exist |
| Offer a single `enabled` switch | Require exclusions to turn it off |
| Use `proxyBeanMethods = false` (implied by `@AutoConfiguration`) | Rely on calls between bean methods |
| Keep the starter POM thin and version-aligned through a BOM | Pull in conflicting transitive versions |
| Ship customizer interfaces (`AcmeHttpCustomizer`) | Make users copy your config to change one setting |

## Production story

We had about forty Spring Boot services. Each one set up tracing, JSON logging, HTTP client timeouts and a `ProblemDetail` error format a little differently. Incidents were harder to trace, because half the services dropped the trace header on outbound calls. So we built an internal `platform-spring-boot-starter`. It had an auto-configuration for a `RestClient` with sane timeouts and propagation, and a logback JSON encoder. It added Micrometer common tags (service, region, version) through a `MeterRegistryCustomizer`, and a global exception handler. Everything was overridable. Adopting it meant a one-line dependency change plus deleting local config. It was versioned and backed by `ApplicationContextRunner` tests. So upgrading Boot across the fleet became a single starter release, followed by Renovate PRs. One lesson learned: at first we used `@ConditionalOnBean(ObjectMapper.class)` in a user-level config. It was evaluated before Jackson''s auto-config, so it silently never matched. Moving it into the auto-configuration class fixed it.

## Common follow-ups

- **"How do I override one auto-configured bean?"** Define a bean of the same type. `@ConditionalOnMissingBean` makes Boot back off. For small tweaks, prefer customizers (`Jackson2ObjectMapperBuilderCustomizer`, `RestClientCustomizer`) or properties.
- **"What is the difference between `@Configuration` and `@AutoConfiguration`?"** `@AutoConfiguration` is meta-annotated with `@Configuration(proxyBeanMethods = false)` and adds ordering attributes. It is meant to be loaded from the imports file, never by component scanning.
- **"What if component scanning picks up my auto-config?"** Then it runs too early, and the conditions misbehave. Keep auto-configs in a package outside the app''s scan base. Boot''s `AutoConfigurationExcludeFilter` also skips classes listed in the imports file.
- **"How does Boot know the order of property sources?"** That is unrelated to auto-config: command line > env vars > profile-specific files > `application.yml` > defaults.
- **"Does auto-configuration slow startup?"** A little. The metadata fast-filter keeps it cheap. For big gains, look at lazy initialization, CDS (class data sharing), or GraalVM native images with Spring AOT. AOT evaluates the conditions at build time.

## Pitfalls

- Using `@ConditionalOnBean` in application configuration, where ordering is not guaranteed.
- Putting auto-configuration classes under the application''s component-scan package.
- Still registering auto-configurations in `spring.factories` after upgrading to Boot 3 (they are ignored).
- Naming your starter `spring-boot-starter-xyz`.
- Declaring a `@Bean` whose return type comes from an optional dependency, without a class-level `@ConditionalOnClass` (or a nested configuration class with its own guard).
- Excluding auto-configurations to "fix" a problem before you read the conditions report.
' WHERE slug = 'spring-boot-autoconfiguration';
UPDATE interview_questions SET title = 'What is the N+1 query problem in JPA/Hibernate and how do you fix it?', spoken_answer = 'N plus one happens when I load a list of N entities with one query. Then, touching a lazy association on each of them fires one more query per entity. A typical case: I load a hundred orders for a page. Then I get a hundred extra selects for their customers. This is often hidden in a mapper or a Jackson serializer, so the code looks innocent. Each query is fast. But a hundred round trips add up, and they also hold a connection longer. I detect it with SQL logging or Hibernate statistics in tests. In production, I use APM traces that show many identical selects per request. I also like a test that asserts the number of statements. The fix depends on the use case. For a known screen, I use a fetch join in JPQL or an EntityGraph on the repository method, so it becomes one query. As a safety net, I set the default batch fetch size. Then Hibernate loads lazy associations in IN clauses of, say, fifty ids. For read only APIs, I prefer DTO projections that select exactly the columns I need. I keep every to one association lazy, because eager is the default there and causes hidden N plus ones. And I am careful with a fetch join on a collection together with pagination. Hibernate then paginates in memory. So I page over ids first.', content = '## TL;DR

N+1 is **1 query for the parent rows + N queries for an association**. The extra queries fire lazily as you iterate. It is the most common JPA performance bug. You can''t see it in the code, and it is fast on a laptop with 10 rows. Fix it per use case. Use a **fetch join / `@EntityGraph`** when you need the entities. Use **DTO projections** for read APIs. And use **`default_batch_fetch_size`** as a global safety net that turns N queries into about N/50. Detect it automatically with query-count assertions. Don''t just hope code review catches it.

## How it happens under the hood

Hibernate represents a lazy `@ManyToOne` as a **proxy**. That is a bytecode-generated subclass that holds only the id. A lazy collection becomes a `PersistentBag`/`PersistentSet` wrapper. The first time you call a non-id getter on the proxy, or iterate the collection, Hibernate checks that the session is open. Then it issues a `SELECT` for that one entity or collection.

```java
@Entity
class Order {
    @Id Long id;
    @ManyToOne(fetch = FetchType.LAZY)        // default is EAGER for to-one!
    Customer customer;
    @OneToMany(mappedBy = "order")            // default LAZY for collections
    List<OrderLine> lines = new ArrayList<>();
}

// Controller -> service -> mapper
List<Order> orders = orderRepo.findByStatus(Status.PAID);   // 1 query
return orders.stream()
        .map(o -> new OrderDto(o.getId(),
                               o.getCustomer().getName(),   // +1 per distinct customer
                               o.getLines().size()))        // +1 per order
        .toList();
```

```mermaid
sequenceDiagram
    participant S as Service
    participant H as Hibernate Session
    participant DB as Database
    S->>H: findByStatus(PAID)
    H->>DB: select * from orders where status=''PAID''
    DB-->>H: 100 rows
    loop for each order
        S->>H: order.getCustomer().getName()
        H->>DB: select * from customer where id=?
        S->>H: order.getLines().size()
        H->>DB: select * from order_line where order_id=?
    end
    Note over S,DB: 1 + 100 + 100 = 201 round trips
```

At 0.5 ms per round trip inside a data center, that is already ~100 ms. Across availability zones, or with a busy database, it easily becomes seconds. And the request holds a pooled connection the whole time.

Note that **`FetchType.EAGER` does not fix it**. With `findAll()` or any JPQL query, Hibernate still runs the main query first. Then it loads eager associations with **separate** selects. EAGER just makes the N+1 happen every time.

### Where it hides

- **Open Session in View** (`spring.jpa.open-in-view`, default `true`; Boot logs a warning about it). The session stays open until the response is written. So when Jackson serializes an entity graph, it silently triggers lazy loads. Set it to `false`. Then you get a `LazyInitializationException` early, in tests, instead of N+1 in production.
- `toString()`, `equals()`/`hashCode()`, or Lombok `@Data` touching associations.
- MapStruct/ModelMapper mapping nested objects.
- `@ManyToOne` without `LAZY`, because the JPA default for to-one is EAGER.

## Detection

```yaml
# application-test.yml
spring:
  jpa:
    open-in-view: false
    properties:
      hibernate:
        generate_statistics: true
logging.level:
  org.hibernate.SQL: debug
  org.hibernate.stat: debug          # prints "N JDBC statements executed" per session
```

Make it a test, not a log you might read:

```java
@DataJpaTest
class OrderQueryCountTest {

    @Autowired OrderRepository repo;
    @Autowired EntityManagerFactory emf;

    @Test
    void listingPaidOrdersUsesOneQuery() {
        Statistics stats = emf.unwrap(SessionFactory.class).getStatistics();
        stats.clear();

        var dtos = repo.findPaidWithCustomer(Status.PAID).stream()
                .map(o -> o.getCustomer().getName())
                .toList();

        assertThat(dtos).hasSize(100);
        assertThat(stats.getPrepareStatementCount()).isEqualTo(1);
    }
}
```

Libraries such as datasource-proxy or Hypersistence Utils (`SQLStatementCountValidator`) give you the same assertion with nicer messages. In production, an APM (OpenTelemetry JDBC instrumentation, Datadog, New Relic) shows a trace with dozens of identical spans. And `pg_stat_statements` shows a tiny query with a huge `calls` count.

## Fixes and when to use each

### 1. Fetch join (JPQL)

```java
@Query("""
       select o from Order o
       join fetch o.customer
       where o.status = :status
       """)
List<Order> findPaidWithCustomer(@Param("status") Status status);
```

You get one SQL join, and the entities are fully initialized. Since Hibernate 6, duplicate root entities from collection joins are removed automatically. So you no longer need `distinct` for that.

### 2. `@EntityGraph` (declarative, reusable on derived queries)

```java
interface OrderRepository extends JpaRepository<Order, Long> {
    @EntityGraph(attributePaths = {"customer", "lines"})
    List<Order> findByStatus(Status status);
}
```

This has the same effect as a fetch join, without writing JPQL. It is good when different screens need different graphs for the same query.

### 3. Batch fetching (global safety net)

```yaml
spring.jpa.properties.hibernate.default_batch_fetch_size: 50
```

When you touch the first lazy proxy, Hibernate loads up to 50 pending proxies or collections of that type with `where id in (?, ?, ...)`. So 100 orders become 1 + 2 + 2 queries. You can tune it per association with `@BatchSize(size = 50)`. `@Fetch(FetchMode.SUBSELECT)` on a collection reloads all collections for the previous query in one subselect.

### 4. DTO projections (best for read APIs)

```java
public record OrderView(Long id, String customerName, BigDecimal total) {}

@Query("""
       select new com.acme.order.OrderView(o.id, c.name, o.total)
       from Order o join o.customer c
       where o.status = :status
       """)
List<OrderView> findViews(@Param("status") Status status);
```

No proxies, no dirty checking, no persistence-context memory, and only the columns you need. Spring Data interface projections work too. But closed DTO/record projections are the most predictable.

| Technique | Queries | Pagination-safe | Returns managed entities | Best for |
|---|---|---|---|---|
| Fetch join to-one | 1 | yes | yes | detail + list views with parent data |
| Fetch join collection | 1 | **no** (in-memory paging) | yes | loading a single aggregate |
| `@EntityGraph` | 1 | same rules as fetch join | yes | reusable variations |
| Batch fetch size | 1 + N/size | yes | yes | global default, unknown access paths |
| DTO projection | 1 | yes | no | read endpoints, reports |

## The collection + pagination trap

```java
@Query("select o from Order o join fetch o.lines")
Page<Order> findAllWithLines(Pageable p);   // looks fine...
```

SQL cannot `LIMIT` the parents when child rows multiply them. So Hibernate fetches **everything** and paginates in memory. It logs `HHH90003004: firstResult/maxResults specified with collection fetch; applying in memory`. On a big table, that is an OOM waiting to happen. Set `hibernate.query.fail_on_pagination_over_collection_fetch=true` to turn it into an exception. Then use the two-step pattern:

```java
@Query("select o.id from Order o where o.status = :s")
Page<Long> findIds(@Param("s") Status s, Pageable p);

@EntityGraph(attributePaths = "lines")
List<Order> findByIdIn(Collection<Long> ids);
```

One more thing. Fetching two `List` (bag) collections in one query throws `MultipleBagFetchException`. Even with `Set`, it produces a Cartesian product (lines × payments rows). Fetch one collection per query, and rely on batch fetching for the other.

## Production story

An order-history endpoint was fine at launch. Then p99 crept above 3 seconds as customers built up orders. The trace showed one `select ... from orders` and ~400 `select ... from product where id=?` spans. The DTO mapper touched `line.getProduct().getName()`. And `@ManyToOne Product` was left at its EAGER default. So the per-row loads ran on every query that touched order lines, not just this one. Also, no batch fetch size was set. Here is what we did. We made all to-one associations `LAZY`. We replaced the entity listing with a record projection that joins order, line and product (one query, ~40 ms). We turned `open-in-view` off. And we added a query-count assertion to the endpoint''s integration test. Database CPU dropped by about a third, because the hot query count fell by two orders of magnitude.

## Common follow-ups

- **"Is EAGER a fix?"** No. It removes `LazyInitializationException`, but it still issues extra selects, for every query, forever.
- **"Why not just keep OSIV on?"** It hides N+1. It holds a connection for the whole request, including view rendering. And it blurs the transaction boundary.
- **"`JOIN FETCH` vs `JOIN`?"** A plain `join` filters, but it does not initialize the association. `join fetch` fills it in.
- **"How does Spring Data `findAll(Specification)` interact?"** Use an `@EntityGraph` on the repository method, or a fetch inside the specification. Guard against count queries (`query.getResultType()`).
- **"Second-level cache?"** It can hide N+1 for reference data (countries, products). But N cache lookups are still N lookups, and it adds invalidation complexity. Fix the access pattern first.

## Pitfalls

- Leaving `@ManyToOne`/`@OneToOne` at their EAGER default.
- Serializing entities directly in controllers instead of using DTOs.
- Fetch-joining collections with `Pageable`.
- Fetching multiple bags or several collections in one query (Cartesian explosion).
- Assuming batch fetching fixes everything. It reduces N+1 to N/50+1, but a projection may still be ten times faster.
- Measuring with tiny dev datasets. Always test with realistic cardinalities.
' WHERE slug = 'spring-jpa-n-plus-one';
UPDATE interview_questions SET title = 'How would you secure a Spring Boot REST API with OAuth2 / JWT?', spoken_answer = 'I would not build login or token issuing into the service. Users log in against an identity provider, such as Keycloak, Okta or Entra ID. They use the authorization code flow with PKCE. The provider issues a short lived, signed JWT access token. My Spring Boot service is just an OAuth2 resource server. I set the issuer URI. Spring discovers the JWKS endpoint and caches the public keys. Then it validates every request locally. It checks the signature, the expiry, the issuer and the audience, so a token made for another API is rejected. Next, I map scopes or roles from the token into authorities with a JwtAuthenticationConverter. Coarse rules go into the SecurityFilterChain, for example, this endpoint needs the orders write scope. Business rules go into method security. For example, PreAuthorize checks that the caller owns the order. Broken object level authorization is the most common API vulnerability. The API is stateless, so no session, and no CSRF for bearer tokens. I keep access tokens to a few minutes. I never put sensitive data in them, because they are signed but not encrypted. Revocation is the weak spot, and I accept that. So I rely on short expiry, plus a denylist for critical cases. Service to service calls use the client credentials grant or mTLS.', content = '## TL;DR

Make the API an **OAuth2 resource server**. An external authorization server (Keycloak, Okta, Auth0, Entra ID, Spring Authorization Server) authenticates users. It issues **short-lived JWT access tokens with asymmetric signatures**. The API validates them **locally** with cached public keys (JWKS). It checks `iss`, `aud`, `exp` and `nbf`, and maps claims to authorities. Then it enforces authorization at two levels: URL rules in the `SecurityFilterChain`, and object-level rules in method security. Keep the API stateless. Don''t invent your own token format. And plan for revocation and key rotation from day one.

## The moving parts

| Role (OAuth2 term) | In practice | Responsibility |
|---|---|---|
| Resource owner | the end user | gives consent |
| Client | SPA, mobile app, BFF, another service | gets tokens, calls the API |
| Authorization server | Keycloak, Okta, Entra ID | authenticates, issues tokens, publishes JWKS |
| Resource server | **your Spring Boot API** | validates tokens, authorizes requests |

OAuth2 is about **delegated authorization**. OpenID Connect adds identity (the ID token, `/userinfo`). An API should accept **access tokens** only, never ID tokens.

```mermaid
sequenceDiagram
    participant U as User browser
    participant C as Client (BFF or SPA)
    participant AS as Authorization server
    participant API as Orders API (resource server)
    U->>C: open app
    C->>AS: authorization code + PKCE
    AS-->>U: login page, MFA
    AS-->>C: access token (JWT, 5 min) + refresh token
    C->>API: GET /orders/42 with Bearer token
    API->>AS: fetch JWKS (first time, then cached)
    API->>API: verify signature, iss, aud, exp, map scopes
    API-->>C: 200 or 401 / 403
```

## What the resource server does on every request

1. `BearerTokenAuthenticationFilter` takes the token from the `Authorization: Bearer` header.
2. `NimbusJwtDecoder` parses the JWS. It reads the `kid` header and finds the matching public key in the cached JWKS. An unknown `kid` triggers a refresh. That is how **key rotation** works without restarts.
3. Validators check the signature algorithm (RS256/ES256 by default, never `none`). They check `exp`/`nbf` with a default clock skew of 60 seconds, `iss`, and `aud` if it is configured.
4. `JwtAuthenticationConverter` turns claims into `GrantedAuthority`s. By default, `scope`/`scp` becomes `SCOPE_xxx`.
5. The resulting `JwtAuthenticationToken` goes into the `SecurityContext`. Authorization filters and method interceptors then make decisions.

There is no network call per request. Validation uses only CPU (an RSA-2048 verify takes tens of microseconds). This is the main reason to pick JWT over opaque tokens with introspection.

## Configuration (Spring Boot 3.x, Spring Security 6.x)

```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://auth.example.com/realms/shop   # discovers jwks_uri, validates iss
          audiences: orders-api                              # reject tokens for other APIs
          # authorities-claim-name / authority-prefix exist for simple claim mapping;
          # for nested claims (Keycloak) use a custom converter as below
```

```java
@Configuration
@EnableMethodSecurity            // enables @PreAuthorize / @PostAuthorize
class SecurityConfig {

    @Bean
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http
            .csrf(AbstractHttpConfigurer::disable)                      // bearer tokens, no cookies
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .cors(Customizer.withDefaults())
            .authorizeHttpRequests(a -> a
                .requestMatchers("/actuator/health/**").permitAll()
                .requestMatchers(HttpMethod.GET, "/orders/**").hasAuthority("SCOPE_orders:read")
                .requestMatchers(HttpMethod.POST, "/orders").hasAuthority("SCOPE_orders:write")
                .requestMatchers("/admin/**").hasRole("ADMIN")
                .anyRequest().authenticated())                          // deny-by-default posture
            .oauth2ResourceServer(o -> o.jwt(j -> j.jwtAuthenticationConverter(jwtConverter())))
            .build();
    }

    // Keycloak puts roles under realm_access.roles; merge them with scopes
    private Converter<Jwt, AbstractAuthenticationToken> jwtConverter() {
        var scopes = new JwtGrantedAuthoritiesConverter();               // SCOPE_ prefix
        return jwt -> {
            Collection<GrantedAuthority> authorities = new ArrayList<>(scopes.convert(jwt));
            Map<String, Object> realm = jwt.getClaimAsMap("realm_access");
            if (realm != null && realm.get("roles") instanceof List<?> roles) {
                roles.forEach(r -> authorities.add(new SimpleGrantedAuthority("ROLE_" + r)));
            }
            return new JwtAuthenticationToken(jwt, authorities, jwt.getSubject());
        };
    }
}
```

### Object-level authorization (the part people forget)

`hasAuthority("SCOPE_orders:read")` says the caller may read orders. It does not say **which** orders. The OWASP API Security Top 10 ranks Broken Object Level Authorization (BOLA/IDOR) first for a reason.

```java
@Service
class OrderService {

    @PreAuthorize("hasRole(''SUPPORT'') or @orderAccess.isOwner(#id, authentication)")
    public OrderDto get(UUID id) { ... }
}

@Component("orderAccess")
class OrderAccess {
    private final OrderRepository repo;
    OrderAccess(OrderRepository repo) { this.repo = repo; }

    boolean isOwner(UUID orderId, Authentication auth) {
        return repo.existsByIdAndCustomerId(orderId, auth.getName());   // sub claim
    }
}
```

An even safer pattern is to scope the queries by the caller: `findByIdAndCustomerId(id, currentUser)`. Then a missing check cannot leak data. Return 404 instead of 403, so you don''t confirm that the resource exists.

## Token design and lifecycle

| Concern | Recommendation |
|---|---|
| Signing | RS256 or ES256 (asymmetric). Avoid HS256 with a secret shared across services: anyone who can verify can also forge |
| Access token lifetime | 5 to 15 minutes |
| Refresh tokens | only in the client/BFF, rotated on use, revocable at the auth server |
| Claims | `sub`, `iss`, `aud`, `exp`, `scope`, maybe tenant. No PII or secrets: the JWT payload is Base64, and anyone can read it |
| Revocation | short TTL; for critical cases, a `jti` denylist in Redis, or opaque tokens with introspection |
| Key rotation | publish the new key in JWKS before you sign with it; keep the old key until its tokens expire |
| Browser clients | BFF pattern: tokens stay on the server, and the browser gets an HttpOnly SameSite cookie (then you need CSRF protection again) |
| Service to service | client credentials grant with its own audience, or mTLS / service mesh identity |
| Token theft | sender-constrained tokens (mTLS-bound or DPoP) for high-value APIs |

### JWT vs opaque tokens

| | Self-contained JWT | Opaque + introspection |
|---|---|---|
| Validation | local, no network | a call to the auth server per request (cache it) |
| Revocation | hard until expiry | immediate |
| Token size | 1 to 2 KB headers | small |
| Privacy | clients can see the claims | nothing visible |
| Spring support | `oauth2ResourceServer().jwt()` | `oauth2ResourceServer().opaqueToken()` |

## Testing

```java
@WebMvcTest(OrderController.class)
@Import(SecurityConfig.class)
class OrderControllerSecurityTest {

    @Autowired MockMvc mvc;
    @MockitoBean OrderService service;

    @Test
    void writeRequiresScope() throws Exception {
        mvc.perform(post("/orders").with(jwt().authorities(new SimpleGrantedAuthority("SCOPE_orders:read")))
                .contentType(APPLICATION_JSON).content("{}"))
           .andExpect(status().isForbidden());
    }

    @Test
    void anonymousIsRejected() throws Exception {
        mvc.perform(get("/orders/1")).andExpect(status().isUnauthorized());
    }
}
```

`SecurityMockMvcRequestPostProcessors.jwt()` builds an authenticated token without a real authorization server. Add one end-to-end test with Testcontainers Keycloak to check the issuer and audience settings.

## Production story

A partner integration reused a token issued for our mobile app (same issuer, different client). It used it to call an internal admin API. That API only validated the signature and the issuer. Nothing in the token said it was meant for admin APIs, but the API accepted it anyway. We added `aud` validation on every resource server (one property). We had the authorization server issue audience-restricted tokens per API. And we moved the admin API behind a separate realm. During the audit, we also found an endpoint that took `customerId` from the request body instead of the token. We changed it to get the identity from `sub`. We also added BOLA tests that try to read another user''s resources.

## Common follow-ups

- **"Why disable CSRF?"** CSRF abuses ambient credentials (cookies). The client adds bearer tokens explicitly, so a cross-site form cannot attach them. If you switch to cookies (BFF), turn CSRF back on.
- **"401 vs 403?"** 401 means no token or an invalid token (with `WWW-Authenticate`). 403 means a valid identity without enough permission.
- **"How do you log out a JWT?"** You can''t, on the server side, without state. Use short expiry, revoke the refresh token, and denylist the `jti` for emergencies.
- **"Where do roles come from?"** From the authorization server. Map them with a converter. Don''t trust role claims from tokens your issuer did not sign.
- **"Can I pass the token downstream?"** Token relay is fine within one trust domain, if the audiences allow it. Otherwise use token exchange (RFC 8693) or client credentials.
- **"Rate limiting?"** Do it at the gateway, per `sub` or client id. Spring Security doesn''t do it.

## Pitfalls

- Validating the signature but not `aud`, or accepting tokens from any issuer.
- Putting PII, or permissions that change often, into long-lived tokens.
- Using `permitAll()` patterns that match more paths than you meant. Prefer deny-by-default with `anyRequest().authenticated()`.
- Storing tokens in `localStorage` in SPAs (XSS can steal them). Prefer a BFF with HttpOnly cookies.
- HS256 with a hard-coded secret in `application.yml`.
- Logging full `Authorization` headers.
- Relying only on URL rules and skipping ownership checks.
' WHERE slug = 'spring-security-jwt';
UPDATE interview_questions SET title = 'How does @Transactional work, and what are its most common pitfalls?', spoken_answer = 'Transactional works through an AOP proxy. Other beans don''t hold my service. They hold a proxy. When a call goes through it, the TransactionInterceptor asks the transaction manager for a transaction. It gets a connection from the pool, turns off auto commit, and binds that connection to the current thread. Repositories and JdbcTemplate find it through that thread local. When the method returns, the interceptor commits. If the method threw, it rolls back. Almost every pitfall comes from that design. Self invocation means calling a transactional method from another method of the same class. That call never goes through the proxy, so the annotation is ignored. Private and final methods cannot be proxied. By default, it rolls back only on unchecked exceptions and errors. So a checked exception commits, unless I set rollbackFor. Say an inner REQUIRED method throws and I catch it. The transaction is already marked rollback only, and I get UnexpectedRollbackException at commit. REQUIRES_NEW suspends the outer transaction and takes a second connection. Under load, that can deadlock the pool. Work on another thread, like Async, is not in my transaction. And the biggest production issue is long transactions that call remote APIs while they hold connections and row locks. So I keep HTTP calls outside, and I use the outbox pattern to publish events reliably.', content = '## TL;DR

`@Transactional` is **declarative transaction demarcation through a proxy**. A `TransactionInterceptor` wraps your method. It gets a transaction from a `PlatformTransactionManager` and binds the JDBC connection (and the JPA `EntityManager`) to the **current thread**. Then it runs your code, and commits or rolls back. So it only applies to calls that **go through the proxy**, on **the same thread**. And by default it rolls back only for **unchecked** exceptions. Most bugs come from forgetting one of these three facts, or from making transactions too long.

## What happens under the hood

```mermaid
sequenceDiagram
    participant C as Controller
    participant P as OrderService proxy (CGLIB)
    participant TI as TransactionInterceptor
    participant TM as JpaTransactionManager
    participant T as OrderService target
    participant DB as Database
    C->>P: placeOrder(cmd)
    P->>TI: invoke
    TI->>TM: getTransaction(REQUIRED, readOnly=false)
    TM->>DB: borrow connection, setAutoCommit(false)
    TM-->>TI: TransactionStatus (resources bound to ThreadLocal)
    TI->>T: placeOrder(cmd)
    T->>DB: SQL via repositories (same connection)
    T-->>TI: return or throw
    alt success
        TI->>TM: commit (Hibernate flush, then COMMIT)
    else RuntimeException or Error
        TI->>TM: rollback
    end
    TM->>DB: return connection to pool
```

Details worth knowing:

- **`TransactionSynchronizationManager`** holds the thread-bound resources (connection holder, `EntityManager`). It also holds the read-only flag, the isolation level, and registered synchronizations (which `@TransactionalEventListener` uses).
- **Flush happens at commit.** With JPA, inserts and updates are usually sent at flush time. So a unique-constraint violation often shows up **when the proxy commits**, outside your method''s `try/catch`.
- **Proxy type.** Spring Boot uses CGLIB class proxies by default. Since Spring Framework 6.0, class-based proxies support `protected` and package-private methods. `private`, `final` and `static` methods are never intercepted.
- **The isolation default** is the database default: PostgreSQL uses READ COMMITTED, MySQL InnoDB uses REPEATABLE READ. Setting `isolation` on a method that joins an existing transaction has no effect.

## Propagation in one table

| Propagation | Existing tx | No tx | Notes |
|---|---|---|---|
| `REQUIRED` (default) | join | create | an inner failure marks the whole tx rollback-only |
| `REQUIRES_NEW` | suspend, create new | create | needs a **second connection**; commits independently |
| `NESTED` | savepoint | create | JDBC savepoints; works with `DataSourceTransactionManager`, not with JPA''s in general |
| `SUPPORTS` | join | run without | |
| `MANDATORY` | join | throw | a good guard for "must be called inside a tx" |
| `NOT_SUPPORTED` | suspend | run without | |
| `NEVER` | throw | run without | |

## The pitfalls

### 1. Self-invocation bypasses the proxy

```java
@Service
public class InvoiceService {

    public void importAll(List<Invoice> invoices) {
        invoices.forEach(this::importOne);        // "this" is the target, not the proxy
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void importOne(Invoice i) { ... }      // annotation silently ignored here
}
```

Fixes: move `importOne` to another bean (the cleanest). Or use `TransactionTemplate` in code. Or inject the bean''s own proxy (a `@Lazy` self-reference or `ObjectProvider`). AspectJ load-time weaving also works, but few teams want it.

```java
@Service
public class InvoiceImporter {
    private final TransactionTemplate requiresNew;
    private final InvoiceRepository repo;

    InvoiceImporter(PlatformTransactionManager tm, InvoiceRepository repo) {
        this.requiresNew = new TransactionTemplate(tm);
        this.requiresNew.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        this.repo = repo;
    }

    public ImportReport importAll(List<Invoice> invoices) {
        var report = new ImportReport();
        for (Invoice i : invoices) {
            try {
                requiresNew.executeWithoutResult(status -> repo.save(i));  // one tx per invoice
                report.ok(i);
            } catch (DataAccessException e) {
                report.failed(i, e);                                       // others still commit
            }
        }
        return report;
    }
}
```

### 2. Checked exceptions commit

The default rule (inherited from EJB) is this: roll back on `RuntimeException` and `Error`, and **commit** on checked exceptions. Use `rollbackFor = Exception.class`, or make your domain exceptions unchecked. Spring Framework 6.2 added a global switch, `@EnableTransactionManagement(rollbackOn = RollbackOn.ALL_EXCEPTIONS)`.

### 3. Catching an inner failure: `UnexpectedRollbackException`

```java
@Transactional
public void checkout(Cart cart) {
    orderService.create(cart);                 // REQUIRED, joins
    try {
        loyaltyService.addPoints(cart);        // REQUIRED, joins, throws RuntimeException
    } catch (RuntimeException e) {
        log.warn("points failed, continuing");  // ...but tx is already rollback-only
    }
}   // commit attempt -> UnexpectedRollbackException, the order is NOT saved
```

When the exception crossed the inner proxy, that proxy marked the shared transaction rollback-only. If the inner step is truly optional, run it in `REQUIRES_NEW` (in a separate bean). Even better, run it after commit through an event.

### 4. `REQUIRES_NEW` and pool exhaustion

Each `REQUIRES_NEW` holds the outer connection *and* takes another one. Picture a Hikari pool of 10 and 10 concurrent requests, each entering `REQUIRES_NEW`. All 10 connections are held by outer transactions that wait for an 11th. That is a **pool deadlock**. It ends in `Connection is not available, request timed out after 30000ms`. Size your pools for the nesting depth, or avoid nesting.

### 5. Remote calls and long transactions

```java
@Transactional
public void pay(PaymentCmd cmd) {
    var p = repo.save(Payment.pending(cmd));
    gateway.charge(cmd);          // 2 s HTTP call holding a connection and row locks
    p.markPaid();
}
```

There are several problems. Connections are held for seconds (pool starvation). Row locks block other requests. And if the commit fails after the charge succeeded, money moved but you have no record of it. Keep the transaction around database work only. Call the gateway outside it, with an idempotency key. Publish events through the **transactional outbox**: write the event row in the same transaction, then relay it with a poller or Debezium CDC.

```java
@Transactional
public void placeOrder(PlaceOrder cmd) {
    Order order = orderRepo.save(Order.from(cmd));
    outboxRepo.save(OutboxEvent.of("OrderPlaced", order.getId(), toJson(order)));  // same tx
}
```

### 6. Other threads, other transactions

`@Async`, `CompletableFuture.supplyAsync`, parallel streams, Reactor schedulers, and virtual threads you start by hand do not inherit the thread-bound transaction. Each one needs its own boundary. Also, `@TransactionalEventListener(phase = AFTER_COMMIT)` runs after commit. The resources are still bound, but the transaction is finished. So writes there need `REQUIRES_NEW`.

### 7. `readOnly = true` is a hint, not a guard

It does three things. It sets Hibernate''s flush mode to manual. That skips dirty checking at commit and saves CPU and memory on large reads. It calls `Connection.setReadOnly(true)`, so PostgreSQL runs the transaction as `READ ONLY`. And it can drive routing to a replica through `AbstractRoutingDataSource` plus `LazyConnectionDataSourceProxy`. But it doesn''t stop a direct `UPDATE` on every database.

### 8. Tests that lie

`@Transactional` on a test rolls back at the end. So Hibernate may **never flush**, and constraint violations and lazy-loading bugs never appear. Call `entityManager.flush()` explicitly, or test the real boundary without a test transaction.

## Quick reference

| Symptom | Likely cause |
|---|---|
| Data not saved, no error | self-invocation, a `private`/`final` method, a checked exception |
| `UnexpectedRollbackException` | a caught exception from a joined inner method |
| `LazyInitializationException` | accessing an entity after the tx ended, or on another thread |
| Hikari timeouts under load | long tx, remote calls, `REQUIRES_NEW` nesting |
| Constraint error escapes `try/catch` | the flush happens at commit |
| `isolation` setting ignored | the method joins an existing tx |

## Production story

A checkout service called the payment provider inside `@Transactional`. Then the provider slowed down (p99 went from 300 ms to 8 s). Every request held a DB connection for 8 seconds. The 20-connection pool drained in under a second. Unrelated endpoints, like product search, started failing. We split the flow. Transaction 1 saves the order as `PENDING`, with an outbox row. The payment call happens outside any transaction, with an idempotency key and a 2-second timeout. Transaction 2 marks the order `PAID`. A reconciler retries `PENDING` orders that get stuck. Connection hold time fell from seconds to single-digit milliseconds. And a provider incident no longer took down unrelated features.

## Common follow-ups

- **"Where do you put `@Transactional`?"** On the service (use case) layer, on the public method that defines the unit of work. Not on controllers. Rarely on repositories, because Spring Data already makes its methods transactional.
- **"Class or interface level?"** On the class or method of the implementation. Annotations on interfaces only work with interface-based proxies.
- **"Does it work with WebFlux?"** Yes, with a `ReactiveTransactionManager` (R2DBC). The context travels in the Reactor `Context`, not in a `ThreadLocal`.
- **"How do I see what happens?"** Set `logging.level.org.springframework.transaction.interceptor=TRACE` and `org.springframework.orm.jpa.JpaTransactionManager=DEBUG`.
- **"Distributed transactions?"** Avoid XA/2PC across services. Use sagas plus an outbox and idempotent consumers.

## Pitfalls

- Expecting self-invoked or `private` methods to be transactional.
- Swallowing exceptions inside a joined transaction.
- Remote calls, file I/O or message publishing inside a transaction.
- `REQUIRES_NEW` in loops or deep nesting without sizing the pool.
- Relying on `readOnly` as an authorization guard.
- Test-level `@Transactional` that hides failures at flush time.
' WHERE slug = 'spring-transactional-pitfalls';
UPDATE interview_questions SET title = 'Spring MVC vs WebFlux — when would you choose reactive?', spoken_answer = 'Spring MVC is the servlet model, with one thread per request. While my code waits for the database or another service, the thread just blocks. That is simple to write, debug and profile. And it works with JDBC, JPA and every library. Its limit used to be threads. Tomcat has about two hundred by default, each with a megabyte or so of stack. WebFlux is non blocking. It runs on Netty with a handful of event loop threads, roughly one per core, and uses the Reactor types Mono and Flux. A thread never waits. It registers a callback and moves on. So a few threads can handle tens of thousands of concurrent connections. And Reactive Streams gives you backpressure. The price is real. It is a different programming model, stack traces are harder, and you need context propagation for tracing and security. One accidental blocking call on the event loop stalls everyone. It only pays off if the whole path is non blocking, including R2DBC or reactive drivers. Since Java 21, virtual threads changed my default. With Spring Boot 3.2 and above, I turn on virtual threads and keep plain MVC and blocking code. I get most of the concurrency benefit. I would still pick WebFlux for streaming, like server sent events or websockets. Also for gateways that fan out to many services, or where the ecosystem is already reactive, like Spring Cloud Gateway.', content = '## TL;DR

Both stacks solve the same problem, serving HTTP. They use different **concurrency models**. MVC uses a thread per request, and that thread blocks on I/O. WebFlux uses a few event-loop threads that never block, and composes work asynchronously through Reactor. Reactive used to be the only way to handle very high concurrency with I/O-bound workloads. Since **Java 21 virtual threads**, MVC with blocking code scales about as well for most business services. So today the default is **MVC + virtual threads**. WebFlux is a deliberate choice for **streaming, backpressure, gateways with high fan-out, or a stack that is already reactive**.

## How each model uses threads

```mermaid
flowchart LR
    subgraph MVC["Spring MVC on Tomcat"]
        R1[request 1] --> T1["worker thread 1 (blocks on DB)"]
        R2[request 2] --> T2["worker thread 2 (blocks on HTTP)"]
        R3[request 201] --> Q["queue (pool of 200 exhausted)"]
    end
    subgraph WF["WebFlux on Netty"]
        A[10k connections] --> EL["event loops (about 1 per core)"]
        EL --> CB["non-blocking I/O, callbacks resume the pipeline"]
    end
```

**MVC (platform threads).** Tomcat''s default `server.tomcat.threads.max` is 200. A request may spend 95% of its time waiting on I/O, but it still holds a thread. Each platform thread costs a reserved stack (typically up to 1 MB) plus kernel scheduling. Throughput ≈ threads ÷ latency (Little''s law). So 200 threads with 200 ms latency cap you near 1,000 requests per second, no matter how much CPU you have.

**WebFlux.** Reactor Netty creates as many event-loop threads as there are CPUs (minimum 4). A handler returns a `Mono`/`Flux` that describes the pipeline. When a socket is ready, the event loop runs the next step. Nothing waits. So memory and downstream capacity limit concurrency, not threads. **Backpressure** (Reactive Streams `request(n)`) lets a slow consumer limit how fast a producer emits. That matters for streams.

**MVC + virtual threads (Java 21+).** With `spring.threads.virtual.enabled=true` (Boot 3.2+), Tomcat runs each request on a virtual thread. When it blocks on a socket, the JVM unmounts it from its carrier thread. So blocking becomes cheap. You keep imperative code and libraries based on thread-locals. JDK 24 (JEP 491) removed most pinning caused by `synchronized`. On JDK 21, some drivers still pinned carriers.

## The same endpoint three ways

```java
// 1. MVC, blocking, ideal with virtual threads
@RestController
class ProfileController {
    private final UserRepository users;          // JPA
    private final RestClient recommendations;

    ProfileController(UserRepository users, RestClient recommendations) {
        this.users = users;
        this.recommendations = recommendations;
    }

    @GetMapping("/profiles/{id}")
    ProfileDto get(@PathVariable long id) {
        User u = users.findById(id).orElseThrow();
        List<Item> recs = recommendations.get().uri("/recs/{id}", id)
                .retrieve().body(new ParameterizedTypeReference<>() {});
        return ProfileDto.of(u, recs);
    }
}
```

```java
// 2. WebFlux, fully non-blocking: R2DBC + WebClient, calls run concurrently
@RestController
class ReactiveProfileController {
    private final ReactiveUserRepository users;  // R2DBC
    private final WebClient recommendations;
    private final PriceFeed priceFeed;           // exposes Flux<Price> stream()

    ReactiveProfileController(ReactiveUserRepository users, WebClient recommendations,
                              PriceFeed priceFeed) {
        this.users = users;
        this.recommendations = recommendations;
        this.priceFeed = priceFeed;
    }

    @GetMapping("/profiles/{id}")
    Mono<ProfileDto> get(@PathVariable long id) {
        Mono<User> user = users.findById(id)
                .switchIfEmpty(Mono.error(new ResponseStatusException(HttpStatus.NOT_FOUND)));
        Mono<List<Item>> recs = recommendations.get().uri("/recs/{id}", id)
                .retrieve().bodyToFlux(Item.class).collectList()
                .timeout(Duration.ofMillis(300))
                .onErrorReturn(List.of());                       // degrade gracefully
        return Mono.zip(user, recs, ProfileDto::of);
    }

    @GetMapping(value = "/prices/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    Flux<Price> prices() {                                       // SSE: where reactive shines
        return priceFeed.stream().onBackpressureLatest();
    }
}
```

```java
// 3. Parallel fan-out on virtual threads (blocking style, concurrent calls)
ProfileDto get(long id) throws Exception {
    try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
        Future<User> user = exec.submit(() -> users.findById(id).orElseThrow());
        Future<List<Item>> recs = exec.submit(() -> fetchRecs(id));
        return ProfileDto.of(user.get(), recs.get());
    }
}
```

## Comparison

| | Spring MVC (platform threads) | Spring MVC + virtual threads | Spring WebFlux |
|---|---|---|---|
| Programming model | imperative | imperative | functional, `Mono`/`Flux` |
| Server | Tomcat/Jetty/Undertow | Tomcat/Jetty | Netty (or servlet containers) |
| Concurrency limit | thread pool (200) | memory, downstream limits | memory, downstream limits |
| Data access | JDBC/JPA | JDBC/JPA (watch the pool size) | R2DBC, reactive Mongo/Redis/Cassandra |
| ThreadLocal (MDC, security, tx) | works | works | needs Reactor `Context` + context-propagation |
| Debugging | plain stack traces | plain stack traces | `checkpoint()`, `Hooks.onOperatorDebug`, BlockHound |
| Backpressure | no | no | yes |
| Streaming / SSE / WebSocket at scale | limited | OK | excellent |
| Learning curve | low | low | high |

One important detail: virtual threads remove the **thread** bottleneck, not the **downstream** one. A Hikari pool of 20 connections still allows only 20 concurrent queries. Thousands of virtual threads will queue on it. Use semaphores or bulkheads to protect your dependencies in both models.

## When I would choose WebFlux

1. **Streaming**: SSE, WebSockets, long-polling, or streaming LLM tokens to thousands of clients.
2. **API gateway / BFF** with heavy fan-out that mostly proxies (Spring Cloud Gateway is built on WebFlux).
3. **Pipelines that need backpressure**: consuming Kafka or other streams and writing to a slower sink.
4. **An ecosystem that is already reactive**: reactive drivers everywhere, and a team that knows Reactor well.

And when I would not: CRUD services on JPA, teams new to reactive, heavy use of blocking libraries, or anything CPU-bound. Reactive does not make CPU work faster.

## Rule zero of WebFlux: never block the event loop

```java
// BAD: blocks a Netty event loop; with 8 loops, 8 slow calls freeze the whole server
Mono<Report> r = Mono.just(jdbcTemplate.queryForObject(SQL, mapper));

// If you must call blocking code, offload it explicitly and lazily
Mono<Report> ok = Mono.fromCallable(() -> jdbcTemplate.queryForObject(SQL, mapper))
        .subscribeOn(Schedulers.boundedElastic());
```

Add BlockHound in tests. It fails the test when blocking calls run on non-blocking threads. Also remember two things. Nothing happens until something subscribes. And `.block()` inside a reactive chain is a bug.

## Testing each stack

- **MVC**: use `@WebMvcTest` with `MockMvc` (or `MockMvcTester` since Boot 3.4) for slices. Use `@SpringBootTest(webEnvironment = RANDOM_PORT)` with `RestClient` or `WebTestClient` for full tests.
- **WebFlux**: use `@WebFluxTest` with `WebTestClient`. Use `StepVerifier` from `reactor-test` to assert emissions, errors and timing. It includes virtual time for `delay`/`timeout` operators, so tests don''t really sleep.
- **Load tests** settle the argument. Run Gatling or k6 against both prototypes with realistic downstream latency (for example, a WireMock stub with a 200 ms delay). Compare throughput, p99 and memory at the same CPU, not how elegant the code looks.

## Production story

A notification service was written in WebFlux "for scale". But it used JPA through `Mono.fromCallable` without `subscribeOn`. During a traffic spike, p99 latency jumped from 40 ms to 6 seconds, while CPU sat at 20%. A thread dump showed all `reactor-http-nio` threads inside `SocketInputStream.read` from the JDBC driver. In the short term, we offloaded the calls to `boundedElastic`. Later, we rewrote the service as MVC with virtual threads and deleted about 30% of the code. We kept one WebFlux SSE endpoint in a separate small gateway service. Load tests showed the same throughput at the same CPU. And new team members could debug it.

## Common follow-ups

- **"Can I use WebClient in MVC?"** Yes. But in new code, `RestClient` (Spring 6.1+) is the blocking-style equivalent. With virtual threads, blocking calls are fine.
- **"Is reactive faster?"** Not per request. It uses fewer threads under high concurrency. Latency for a single request is similar or slightly worse.
- **"How do you propagate trace IDs in WebFlux?"** Micrometer Tracing with `Hooks.enableAutomaticContextPropagation()` (Reactor 3.5.3+). It bridges `ThreadLocal`s and the Reactor `Context`.
- **"Do virtual threads make WebFlux obsolete?"** For request/response services, mostly yes. For streams and backpressure, no.
- **"Can MVC return `Mono`?"** Yes. MVC adapts reactive return types through async servlet support. This is handy for a step-by-step migration.

## Pitfalls

- Blocking calls (JDBC, `Thread.sleep`, file I/O, legacy SDKs) on event-loop threads.
- Mixing `spring-boot-starter-web` and `-webflux`. Boot picks MVC when both are present.
- Assuming virtual threads remove the need for connection-pool sizing and timeouts.
- Losing MDC, security context or transactions across operators.
- Choosing reactive because it looks good on a resume, not because the workload needs it.
' WHERE slug = 'spring-webflux-vs-mvc';
