---
title: How does the JIT compiler work, and why do Java services need warm-up?
topic: jvm
kind: concept
difficulty: medium
tags: [jit, performance, startup, classloading, graalvm, crac, leyden, cds]
order: 40
spokenAnswer: >-
  When a Java service starts, the JVM first has to load, verify, and initialize thousands of classes. Then it runs
  bytecode in the interpreter, which is slow. While it interprets, it counts method calls and loop iterations. It also
  collects a profile, such as which types really show up at each call site and which branches are taken. With tiered
  compilation, warm methods are compiled quickly by C1 with profiling code. Hot methods are compiled again by C2, the
  optimizing compiler. C2 uses the profile to inline aggressively, remove allocations with escape analysis, remove
  locks, and devirtualize calls. Many of these optimizations are speculative. So if an assumption breaks, for example a
  new subclass appears at a call site, the JVM deoptimizes back to the interpreter and compiles again later. All of this
  means a fresh instance is slow for its first seconds or minutes. You see high CPU from compiler threads and bad
  latency. In production I handle it with readiness probes that only open after a warm-up phase, synthetic warm-up
  requests, and gradual traffic shifting. For startup itself I use Class Data Sharing or the newer Leyden AOT cache.
  I use CRaC checkpoint and restore where it fits. And I use GraalVM native image when fast startup and low memory
  matter more than peak throughput.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A JVM starts **cold**. Classes must be loaded and linked. Code runs in the interpreter. And the JIT needs *profiles* before it can produce fast machine code. HotSpot's **tiered compilation** (interpreter → C1 → C2) takes you from slow to very fast in seconds to minutes. It uses speculative, profile-guided optimizations that can be undone (**deoptimization**). So warm-up is a real production problem. The first requests after a deploy are slow, and CPU is high. You have two kinds of tools. There is traffic management (readiness, gradual rollout, warm-up requests). And there are startup technologies (CDS/AOT cache, CRaC, native image).

## Phase 1: class loading

```mermaid
flowchart LR
    L["Loading: find bytes, define Class"] --> V["Verify: bytecode safety"]
    V --> P["Prepare: allocate statics, default values"]
    P --> R["Resolve: symbolic refs to direct refs (lazy)"]
    R --> I["Initialize: run static init (clinit), once, thread-safe"]
```

- **Loaders**: there are three built-in ones. Bootstrap loads core `java.*` classes from the runtime image. Platform loads the other JDK modules. Application/System loads your classpath or module path. Frameworks add their own loaders. For example, Spring Boot has `LaunchedClassLoader` for nested jars, and app servers use one per web app.
- **Parent delegation**: a loader asks its parent first. So nobody can replace `java.lang.String` with their own version. A class's identity is *(name, defining loader)*. If two loaders load the same class, you get `ClassCastException: Foo cannot be cast to Foo`.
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
| Inlining | Copies the callee's body into the caller (small and hot methods, up to bytecode-size limits) | It makes almost every other optimization possible |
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

Deopt storms show up as latency spikes after the traffic pattern changes. You can find them with `-Xlog:jit+compilation=debug` or JFR's `jdk.Deoptimization` events.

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
