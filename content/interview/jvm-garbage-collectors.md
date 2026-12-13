---
title: Compare G1, ZGC and Parallel GC. How do you choose and tune a collector?
topic: jvm
kind: concept
difficulty: hard
tags: [gc, g1, zgc, tuning, parallel-gc, shenandoah, latency, gc-logs]
order: 20
spokenAnswer: >-
  All three are generational collectors built on the idea that most objects die young, but they optimize for
  different things. Parallel GC maximizes throughput. It stops the world for both young and full collections and
  uses all cores to finish fast, so it is great for batch jobs where a pause of a second does not matter. G1 is the
  default since Java 9. It splits the heap into equal regions, does short stop-the-world evacuations of young regions,
  marks the old generation concurrently, and then runs mixed collections that pick the regions with the most garbage
  first, trying to stay within a pause target of 200 milliseconds by default. That is a good balance for most services
  with heaps up to a few tens of gigabytes. ZGC does almost all the work, including compaction, concurrently with the
  application using colored pointers and load barriers, so pauses stay well under a millisecond regardless of heap
  size, and since Java 21 it is generational, which fixed most of its throughput gap. The price is some extra CPU and
  memory headroom. My approach is to start with G1, size the heap correctly in the container, enable GC logging, and
  look at allocation rate, pause percentiles and old generation after GC. Most GC problems are really allocation or
  leak problems, so I fix the code first, and I only switch to ZGC when pause times actually break a latency SLO.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Every collector trades off **throughput** (share of CPU doing application work), **latency** (pause length) and **footprint** (extra memory). Parallel optimizes throughput, ZGC optimizes latency, G1 sits in the middle and is the safe default. The senior skill is not memorizing flags but **reading GC logs, finding whether the problem is allocation, retention or sizing, and choosing the minimum change**.

## The generational foundation

```mermaid
flowchart LR
    N[new object] --> E[Eden]
    E -- survives young GC --> S["Survivor (S0 / S1)"]
    S -- "survives N times (tenuring threshold, max 15)" --> O[Old generation]
    E -- "dies (most objects)" --> X[reclaimed for free]
    S -- dies --> X
    O -- "dies (needs old/mixed/full GC)" --> X
```

- Allocation is a **pointer bump** inside a thread-local allocation buffer (TLAB): a few nanoseconds.
- Young collections **copy** live objects out of Eden; their cost is proportional to **live** data, not garbage. Lots of short-lived garbage is cheap.
- Old-generation work is expensive. What hurts is objects that live "medium long": survive a few young GCs, get promoted, then die (session caches, large batches held in memory).
- A **card table** with write barriers tracks old-to-young references so young GCs do not scan the whole old generation.

## The collectors

| | Serial | Parallel | G1 (default) | ZGC | Shenandoah |
|---|---|---|---|---|---|
| Young GC | STW, 1 thread | STW, parallel | STW, parallel (evacuation) | concurrent (generational since 21) | concurrent |
| Old GC | STW mark-compact | STW parallel mark-compact | concurrent mark + STW mixed evacuation | concurrent mark + concurrent relocate | concurrent mark + concurrent evacuation |
| Typical pause | 10s-100s ms+ | 100 ms to seconds (full GC) | ~10-200 ms target | under 1 ms | ~1-10 ms |
| Throughput | ok | best | very good | good (gen. ZGC much improved) | good |
| Heap sweet spot | under ~100 MB | any, batch | ~1-64 GB | 4 GB to multi-TB | similar to ZGC |
| Key mechanism | | | regions, remembered sets, SATB | colored pointers + load barriers | Brooks/forwarding pointers + barriers |

Note the JVM picks **Serial** automatically if it does not consider the machine "server class": fewer than 2 available CPUs or less than about 1792 MB of memory. A container with `cpus: 1` silently gets Serial GC. Set the collector explicitly.

## G1 in more detail

- Heap divided into **1-32 MB regions** (size chosen to get about 2048 regions; Java 18+ allows up to 512 MB). Each region is Eden, Survivor, Old, Humongous or free.
- **Humongous objects**: anything ≥ 50% of a region goes into contiguous humongous regions directly in old gen. Large `byte[]` buffers or big JSON strings can fragment the heap and trigger full GCs. Fix by streaming data or raising `-XX:G1HeapRegionSize`.
- **Remembered sets** per region track incoming references so regions can be evacuated independently.
- **Concurrent marking** starts when old occupancy crosses the IHOP (Initiating Heap Occupancy Percent, adaptive, starting at 45%).
- **Mixed collections** then evacuate young regions plus the old regions with the most garbage ("Garbage First").
- **Pause target** `-XX:MaxGCPauseMillis=200` is a goal, not a guarantee; G1 adapts young-gen size to meet it.
- Failure modes: **to-space exhausted / evacuation failure** (no free regions to copy into) and **Full GC** (parallel since Java 10, but still a long STW).

## ZGC in more detail

```mermaid
sequenceDiagram
    participant App as Application threads
    participant Z as ZGC threads
    App->>Z: tiny STW: mark start (roots)
    Z-->>App: concurrent mark (app keeps running)
    App->>Z: tiny STW: mark end
    Z-->>App: concurrent relocation of sparse pages
    Note over App,Z: load barrier: if an app thread loads a stale pointer, it fixes it (and may relocate the object) on the spot
```

- Pointers carry metadata bits ("colors") telling whether a reference is good for the current phase. A **load barrier** on every reference load checks those bits and heals bad pointers.
- STW pauses only scan thread stacks/roots, so pause time does not grow with heap or live-set size.
- **Generational ZGC** (JEP 439, Java 21 with `-XX:+ZGenerational`; default from Java 23; the non-generational mode was removed in Java 24) collects young objects more often, drastically reducing CPU and allocation stalls.
- Its failure mode is an **allocation stall**: the application allocates faster than ZGC can reclaim, so threads block. Give it headroom (heap larger than the live set, often 20-30%+) and enough CPU.

## Choosing

```mermaid
flowchart TD
    A[What matters most?] --> B{Batch / offline job?}
    B -- yes --> P[Parallel GC]
    B -- no --> C{"p99 latency SLO broken by GC pauses?"}
    C -- no --> G["G1 (default), tune heap size only"]
    C -- yes --> D{"spare CPU and memory headroom?"}
    D -- yes --> Z["Generational ZGC"]
    D -- no --> F[Reduce allocation / live set first, then revisit]
```

## Tuning workflow

1. **Turn on logs** (cheap, always in production):
   ```bash
   -Xlog:gc*,gc+phases=debug:file=/var/log/app/gc.log:time,uptime,level,tags:filecount=5,filesize=20m
   ```
2. **Measure**: allocation rate (MB/s), promotion rate, pause p50/p99/max, GC CPU share, old-gen occupancy **after** GC. Tools: GCeasy, GCViewer, JDK Mission Control, Micrometer `jvm.gc.pause` and `jvm.gc.memory.allocated`.
3. **Diagnose**:

| Symptom | Likely cause | Action |
|---|---|---|
| Old gen after GC keeps rising | leak / unbounded cache | heap dump, fix retention |
| Frequent young GCs, high alloc rate | allocation-heavy code (boxing, copies, logging) | JFR allocation profiling, reduce garbage |
| Long G1 pauses with "Humongous" in logs | large arrays/strings | stream payloads, bigger regions |
| "To-space exhausted", Full GC | heap too small or late marking | more heap, lower IHOP |
| ZGC "Allocation Stall" | not enough headroom/CPU | more heap, more cores, less allocation |
| High GC time in a 1-CPU container | Serial GC chosen automatically | give 2+ CPUs, select collector explicitly |

4. **Size the heap**: in containers use `-XX:MaxRAMPercentage=70-75` (or explicit `-Xmx`), and `-Xms` equal to `-Xmx` for predictable latency services. Remember non-heap memory.
5. **Only then** collector flags, one change at a time, verified under realistic load.

```bash
# Typical latency-sensitive service on Java 21
JAVA_TOOL_OPTIONS="-XX:+UseZGC -XX:+ZGenerational -XX:MaxRAMPercentage=70 -XX:+AlwaysPreTouch"
# On Java 23+ just -XX:+UseZGC (generational is the only mode from 24)
```

## Production story

A payment authorization API on Java 17 with G1 and a 16 GB heap had a p99 of ~120 ms but p999 spikes of 600-800 ms several times an hour. GC logs showed mixed collections with long "Object Copy" phases and frequent humongous allocations from 4-8 MB JSON audit payloads built as `String`s. Step one was code: stream the audit payload to Kafka instead of materializing it, which removed most humongous allocations and cut allocation rate by about a third. Spikes dropped to ~300 ms. Step two, after upgrading to Java 21, was generational ZGC with 25% heap headroom: GC pauses fell below 1 ms and p999 became dominated by downstream calls, with CPU usage up only a few percent. The order mattered: changing the collector first would have hidden the allocation problem behind more CPU.

## Common follow-ups

- **"What is a safepoint?"** A point where all Java threads are paused at known states so the VM can inspect stacks. STW phases need one; time-to-safepoint (a thread in a long counted loop) can add hidden pause time. Look at `-Xlog:safepoint`.
- **"What triggers a Full GC in G1?"** Evacuation failure that cannot be recovered, humongous allocation failure, explicit `System.gc()` (unless disabled), or metaspace exhaustion.
- **"Does `System.gc()` matter?"** It triggers a full collection with most collectors; some libraries call it (for direct buffers). `-XX:+DisableExplicitGC` stops it but can hurt direct-memory cleanup.
- **"Why `-Xms = -Xmx`?"** Avoids heap resizing pauses and makes container memory usage predictable; `AlwaysPreTouch` additionally commits pages at startup.
- **"Epsilon GC?"** A no-op collector for benchmarks and very short-lived jobs; the JVM dies when the heap is full.

## Pitfalls

- Tuning flags copied from blog posts without measuring.
- Setting `-Xmx` equal to the container limit, leaving no room for metaspace, threads and direct memory.
- Relying on default collector selection in small containers.
- Huge heaps "just in case": longer marking cycles and slower full GCs if they happen.
- Ignoring allocation rate; the cheapest GC is the one that does not run.
- Treating `MaxGCPauseMillis=10` as a guarantee; G1 will shrink young gen and collect more often, hurting throughput.
