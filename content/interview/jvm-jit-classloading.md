---
title: How does the JIT compiler work, and why do Java services need warm-up?
topic: jvm
kind: concept
difficulty: medium
tags: [jit, performance, startup]
order: 40
spokenAnswer: >-
  The JVM starts by interpreting bytecode, profiles which methods are hot, and compiles them with tiered compilation:
  C1 for quick compilation with profiling, then C2 for heavily optimized code using inlining, escape analysis and
  speculative optimizations based on observed types. If an assumption breaks, it deoptimizes back to the interpreter.
  That's why a freshly started service has worse latency for the first minutes. To deal with it I use readiness probes
  plus warm-up traffic, and for fast startup options like Class Data Sharing, CRaC checkpoints, or GraalVM native image,
  which trades peak throughput and some dynamic features for millisecond startup. Spring Boot 3 supports both AOT and native.
createdAt: 2026-12-13T00:00:00.000Z
---

## Tiered compilation
`Interpreter (level 0)` → `C1 with profiling (3)` → `C2 optimized (4)`.
Key C2 optimizations: **inlining** (the mother of all optimizations), escape analysis / scalar replacement, loop unrolling, lock elision, devirtualization of monomorphic call sites.

## Warm-up strategies

| Technique | Trade-off |
|---|---|
| Readiness probe + synthetic warm-up requests | simple; slower rollout |
| AppCDS / CDS archives (`-XX:SharedArchiveFile`) | faster class loading, small gain |
| Project Leyden AOT cache (JDK 24+) | caches loaded/linked classes & profiles |
| CRaC (checkpoint/restore) | near-instant start; must handle open sockets/secrets |
| GraalVM native image | ms startup, low RSS; closed-world, reflection config, lower peak perf |

## Class loading (bonus)
Bootstrap → Platform → Application loaders, **parent delegation**. Phases: load → link (verify, prepare, resolve) → initialize (`<clinit>`, thread-safe → basis of the *holder idiom* singleton).
