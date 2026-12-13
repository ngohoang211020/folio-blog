---
title: How does the JIT compiler work, and why do Java services need warm-up?
topic: jvm
kind: concept
difficulty: medium
tags: [jit, performance, startup, classloading, graalvm, crac, leyden, cds]
order: 40
spokenAnswer: >-
  When a Java service starts, the JVM first has to load, verify and initialize thousands of classes, and then it runs
  bytecode in the interpreter, which is slow. While interpreting, it counts method invocations and loop iterations
  and collects a profile, such as which types actually show up at each call site and which branches are taken. With
  tiered compilation, methods that get warm are compiled quickly by C1 with profiling code, and methods that get hot
  are recompiled by C2, the optimizing compiler, which uses the profile to inline aggressively, remove allocations
  with escape analysis, eliminate locks and devirtualize calls. Many of those optimizations are speculative, so if an
  assumption breaks, for example a new subclass appears at a call site, the JVM deoptimizes back to the interpreter
  and recompiles later. All of that means a fresh instance is slow for its first seconds or minutes, with high CPU from
  compiler threads and bad latency. In production I handle it with readiness probes that only open after a warm-up
  phase, synthetic warm-up requests, and gradual traffic shifting. For startup itself I use Class Data Sharing or the
  newer Leyden AOT cache, CRaC checkpoint and restore where it fits, or GraalVM native image when fast startup and low
  memory matter more than peak throughput.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A JVM starts **cold**: classes must be loaded and linked, code runs in the interpreter, and the JIT needs *profiles* before it can produce fast machine code. HotSpot's **tiered compilation** (interpreter → C1 → C2) gets you from slow to very fast within seconds to minutes, using speculative, profile-guided optimizations that can be undone (**deoptimization**). Warm-up is therefore a real production concern: first requests after a deploy are slow and CPU is high. The tools are traffic management (readiness, gradual rollout, warm-up requests) and startup technologies (CDS/AOT cache, CRaC, native image).

## Phase 1: class loading

```mermaid
flowchart LR
    L["Loading: find bytes, define Class"] --> V["Verify: bytecode safety"]
    V --> P["Prepare: allocate statics, default values"]
    P --> R["Resolve: symbolic refs to direct refs (lazy)"]
    R --> I["Initialize: run static init (clinit), once, thread-safe"]
```

- **Loaders**: Bootstrap (core `java.*` from the runtime image), Platform (other JDK modules), Application/System (your classpath or module path). Frameworks add their own (Spring Boot's `LaunchedClassLoader` for nested jars, app servers per web app).
- **Parent delegation**: a loader asks its parent first, so nobody can replace `java.lang.String` with their own. A class's identity is *(name, defining loader)*: the same class loaded by two loaders gives `ClassCastException: Foo cannot be cast to Foo`.
- **Initialization** happens on first active use (new instance, static method call, non-constant static field access). The JVM guarantees it runs once under a lock, which is why the **holder idiom** is a lazy, thread-safe singleton:

```java
public final class Registry {
    private Registry() {}
    private static final class Holder {          // not initialized until getInstance() is called
        static final Registry INSTANCE = new Registry();
    }
    public static Registry getInstance() { return Holder.INSTANCE; }
}
```

A Spring Boot app typically loads 10,000-20,000+ classes at startup; that alone is a large part of startup time, which is what CDS attacks.

## Phase 2: interpretation and profiling

The template interpreter executes bytecode and keeps **invocation counters** and **back-edge (loop) counters** per method, plus a `MethodData` profile: receiver types at virtual call sites, branch frequencies, null checks seen, and so on.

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
| 0 | Interpreter | runs everything first, collects basic counts |
| 1 | C1, no profiling | trivial methods (getters) where profiling is pointless |
| 2 | C1, limited profiling | used when the C2 queue is long |
| 3 | C1, full profiling | fast to compile, gathers types/branches for C2 |
| 4 | C2 (or Graal JIT) | heavily optimized code using the profile |

Thresholds are adaptive and scale with compile-queue length; the commonly quoted defaults are about 200 invocations for tier 3 and about 5,000-15,000 for tier 4. Compiled code lives in the **code cache** (segmented since Java 9, 240 MB reserved by default with tiered compilation). If it fills, the JIT stops compiling and performance degrades permanently; watch for "CodeCache is full" warnings.

**On-Stack Replacement (OSR)**: a long-running loop in a method called only once (a `main` loop, a batch job) can be switched to compiled code mid-execution.

## What C2 does with the profile

| Optimization | What it means | Why it matters |
|---|---|---|
| Inlining | Copies callee body into caller (small and hot methods, up to bytecode-size limits) | Enables almost every other optimization |
| Devirtualization | If a call site only ever saw `ArrayList`, call it directly, guarded by a type check | Interfaces cost nearly nothing when monomorphic |
| Escape analysis + scalar replacement | Object never escapes the method, so its fields become locals: no allocation | Iterators, small temporary objects become free |
| Lock elision / coarsening | Remove locks on non-escaping objects; merge adjacent locks | `StringBuffer` in a local scope costs ~nothing |
| Loop opts | Unrolling, range-check elimination, vectorization (SIMD) | Tight numeric loops approach C speed |
| Intrinsics | Hand-written assembly for `System.arraycopy`, `String.equals`, CRC32, AES | Big wins for common JDK methods |
| Null-check / branch pruning | Uncommon branches compiled as traps | Smaller, faster code |

Call sites matter: **monomorphic** (1 type) and **bimorphic** (2 types) are inlined; **megamorphic** (3+ types) fall back to a virtual call via vtable/itable and block further inlining.

### Deoptimization

```java
interface Discount { long apply(long cents); }
// For 10 minutes only NoDiscount was seen -> C2 inlined it with a type guard.
// A promotion starts and PercentDiscount appears at the same call site:
// the guard fails, the frame is deoptimized to the interpreter, then recompiled (now bimorphic).
```

Deopt storms show up as latency spikes after a traffic-pattern change. `-Xlog:jit+compilation=debug` or JFR's `jdk.Deoptimization` events reveal them.

## Why warm-up hurts in production

- The first requests run interpreted code and trigger class loading, lazy Spring bean init, connection pool filling, TLS handshakes and cache misses.
- **Compiler threads** compete for CPU with request threads. With a CPU limit of 1-2 cores, warm-up can last minutes and p99 can be 10x worse.
- Kubernetes may route full traffic as soon as the readiness probe passes, so a rolling deploy causes a visible latency spike.

## Warm-up and startup strategies

| Technique | What it saves | Trade-offs |
|---|---|---|
| Readiness gating + warm-up requests | JIT profile and caches before real traffic | Slower rollout; warm-up must exercise real code paths |
| Gradual traffic shift (slow start in LB, canary) | Spreads cold cost over time | Needs mesh/LB support |
| More CPU at startup (no tight CPU limit, or burstable) | Faster compilation | Cost; Kubernetes in-place resize helps |
| CDS / AppCDS (`-XX:SharedArchiveFile`, `-XX:+AutoCreateSharedArchive` in 19+) | Class parsing/verification: often 20-40% faster startup | Archive must match the JDK and classpath |
| Leyden AOT cache (JDK 24+, JEP 483; profiles added in JDK 25, JEP 515) | Loaded/linked classes, and method profiles so JIT warms faster | New; training run needed; same JDK required |
| CRaC (checkpoint/restore, Azul and some other builds, Spring Boot 3.2+ support) | Restores an already warmed JVM in tens of ms | Must close/reopen sockets and files, secrets and randomness in the snapshot, Linux only |
| GraalVM native image (Spring Boot 3 AOT) | Startup in tens of ms, low RSS | Closed-world: reflection/proxy config, longer builds, lower peak throughput without PGO, no runtime JIT |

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

Warm-up calls must be **side-effect free** (no writes, no external payments) and representative; warming the wrong types can even cause later deoptimizations.

## Production story

A team moved a quote service from VMs to Kubernetes with a 1-CPU limit. After each deploy, p99 jumped from 60 ms to over 2 s for several minutes, and HPA scaled up because of CPU, adding more cold pods. JFR showed C2 compiler threads using most of the CPU and lots of class loading. The fix combined: CPU limit raised to 2 (requests unchanged), an AppCDS archive built in the Docker image, a warm-up phase behind the readiness probe, and a 2-minute slow-start in the load balancer. Post-deploy p99 stayed under 120 ms.

## Common follow-ups

- **"Should I disable tiered compilation?"** Almost never; `-XX:-TieredCompilation` delays good code. Older advice for huge heaps does not apply today.
- **"How do I see what got compiled?"** `-XX:+PrintCompilation`, JFR compilation events, JITWatch on `-XX:+LogCompilation` output.
- **"Why are microbenchmarks wrong without JMH?"** No warm-up, dead-code elimination, OSR artifacts, constant folding. JMH handles forks, warm-up iterations and blackholes.
- **"Graal JIT vs C2?"** GraalVM can replace C2 with the Graal compiler (written in Java), stronger at some optimizations like partial escape analysis.
- **"Class loading in containers: what is a metaspace leak?"** Repeatedly creating class loaders (dynamic proxies, scripting engines, redeploys) whose classes cannot be unloaded because something still references them.

## Pitfalls

- Judging performance from the first minute after startup.
- Warm-up traffic with side effects, or that exercises unrealistic types.
- Tight CPU limits starving compiler threads.
- Code cache too small for very large apps (`-XX:ReservedCodeCacheSize`).
- Huge methods: C2 refuses to compile methods above `HugeMethodLimit` (8000 bytecodes) by default.
- Assuming native image is a free win; measure peak throughput and memory under real load.
