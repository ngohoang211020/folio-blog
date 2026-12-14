---
title: Compare G1, ZGC and Parallel GC. How do you choose and tune a collector?
topic: jvm
kind: concept
difficulty: hard
tags: [gc, g1, zgc, tuning, parallel-gc, shenandoah, latency, gc-logs]
order: 20
spokenAnswer: >-
  All three are generational collectors. They build on the idea that most objects die young. But they optimize for
  different things. Parallel GC maximizes throughput. It stops the world for both young and full collections, and uses
  all cores to finish fast. So it is great for batch jobs, where a one second pause does not matter. G1 has been the
  default since Java 9. It splits the heap into equal regions. It does short stop the world evacuations of young
  regions, and marks the old generation concurrently. Then it runs mixed collections that pick the regions with the
  most garbage first. It tries to stay within a pause target of 200 milliseconds by default. That is a good balance for
  most services with heaps up to a few tens of gigabytes. ZGC does almost all its work concurrently with the
  application, including compaction. It uses colored pointers and load barriers. So pauses stay well under a
  millisecond, whatever the heap size. Since Java 21 it is generational, which fixed most of its throughput gap. The
  price is some extra CPU and memory headroom. My approach is to start with G1 and size the heap correctly in the
  container. I turn on GC logging. I look at allocation rate, pause percentiles, and old generation after GC. Most GC
  problems are really allocation or leak problems, so I fix the code first. I only switch to ZGC when pause times
  actually break a latency SLO.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Every collector makes a trade-off between three things. **Throughput** is the share of CPU spent on application work. **Latency** is pause length. **Footprint** is extra memory. Parallel optimizes throughput. ZGC optimizes latency. G1 sits in the middle and is the safe default. The senior skill is not memorizing flags. It is **reading GC logs, finding out whether the problem is allocation, retention, or sizing, and choosing the smallest change**.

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

- Allocation is a **pointer bump** inside a thread-local allocation buffer (TLAB). It takes a few nanoseconds.
- Young collections **copy** live objects out of Eden. Their cost depends on the amount of **live** data, not garbage. So lots of short-lived garbage is cheap.
- Old-generation work is expensive. What hurts is objects that live "medium long". They survive a few young GCs, get promoted, and then die (session caches, large batches held in memory).
- A **card table** with write barriers tracks references from old to young objects. So young GCs don't have to scan the whole old generation.

## The collectors

| | Serial | Parallel | G1 (default) | ZGC | Shenandoah |
|---|---|---|---|---|---|
| Young GC | STW, 1 thread | STW, parallel | STW, parallel (evacuation) | concurrent (generational since 21) | concurrent |
| Old GC | STW mark-compact | STW parallel mark-compact | concurrent mark + STW mixed evacuation | concurrent mark + concurrent relocate | concurrent mark + concurrent evacuation |
| Typical pause | 10s-100s ms+ | 100 ms to seconds (full GC) | ~10-200 ms target | under 1 ms | ~1-10 ms |
| Throughput | ok | best | very good | good (gen. ZGC much better) | good |
| Heap sweet spot | under ~100 MB | any, batch | ~1-64 GB | 4 GB to multi-TB | similar to ZGC |
| Key mechanism | | | regions, remembered sets, SATB | colored pointers + load barriers | Brooks/forwarding pointers + barriers |

Note that the JVM picks **Serial** automatically if it doesn't see the machine as "server class". That means fewer than 2 available CPUs, or less than about 1792 MB of memory. A container with `cpus: 1` silently gets Serial GC. So set the collector explicitly.

## G1 in more detail

- The heap is split into **1-32 MB regions**. The size is chosen to get about 2048 regions (Java 18+ allows up to 512 MB). Each region is Eden, Survivor, Old, Humongous, or free.
- **Humongous objects**: anything ≥ 50% of a region goes straight into contiguous humongous regions in the old gen. Large `byte[]` buffers or big JSON strings can fragment the heap and trigger full GCs. Fix this by streaming the data, or by raising `-XX:G1HeapRegionSize`.
- **Remembered sets** per region track incoming references. That way each region can be evacuated on its own.
- **Concurrent marking** starts when old occupancy crosses the IHOP (Initiating Heap Occupancy Percent). It is adaptive and starts at 45%.
- **Mixed collections** then evacuate the young regions plus the old regions with the most garbage ("Garbage First").
- The **pause target** `-XX:MaxGCPauseMillis=200` is a goal, not a guarantee. G1 adjusts the young-gen size to meet it.
- Failure modes: **to-space exhausted / evacuation failure** (no free regions to copy into), and **Full GC** (parallel since Java 10, but still a long STW pause).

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

- Pointers carry metadata bits ("colors"). These bits say whether a reference is good for the current phase. A **load barrier** on every reference load checks the bits and heals bad pointers.
- STW pauses only scan thread stacks and roots. So pause time doesn't grow with the heap or the live set.
- **Generational ZGC** (JEP 439) arrived in Java 21 with `-XX:+ZGenerational`. It became the default in Java 23, and the non-generational mode was removed in Java 24. It collects young objects more often, which greatly reduces CPU use and allocation stalls.
- Its failure mode is an **allocation stall**. The application allocates faster than ZGC can reclaim, so threads block. Give it headroom (a heap larger than the live set, often by 20-30% or more) and enough CPU.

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

1. **Turn on logs** (cheap, so always do it in production):
   ```bash
   -Xlog:gc*,gc+phases=debug:file=/var/log/app/gc.log:time,uptime,level,tags:filecount=5,filesize=20m
   ```
2. **Measure**: allocation rate (MB/s), promotion rate, pause p50/p99/max, the share of CPU spent in GC, and old-gen occupancy **after** GC. Tools: GCeasy, GCViewer, JDK Mission Control, Micrometer `jvm.gc.pause` and `jvm.gc.memory.allocated`.
3. **Diagnose**:

| Symptom | Likely cause | Action |
|---|---|---|
| Old gen after GC keeps rising | leak / unbounded cache | take a heap dump, fix retention |
| Frequent young GCs, high alloc rate | allocation-heavy code (boxing, copies, logging) | JFR allocation profiling, reduce garbage |
| Long G1 pauses with "Humongous" in logs | large arrays/strings | stream payloads, bigger regions |
| "To-space exhausted", Full GC | heap too small or marking starts too late | more heap, lower IHOP |
| ZGC "Allocation Stall" | not enough headroom/CPU | more heap, more cores, less allocation |
| High GC time in a 1-CPU container | Serial GC was chosen automatically | give it 2+ CPUs, select the collector explicitly |

4. **Size the heap**: in containers, use `-XX:MaxRAMPercentage=70-75` (or an explicit `-Xmx`). For latency-sensitive services, set `-Xms` equal to `-Xmx` for predictable behavior. And remember non-heap memory.
5. **Only then** touch collector flags. Change one thing at a time, and verify it under realistic load.

```bash
# Typical latency-sensitive service on Java 21
JAVA_TOOL_OPTIONS="-XX:+UseZGC -XX:+ZGenerational -XX:MaxRAMPercentage=70 -XX:+AlwaysPreTouch"
# On Java 23+ just -XX:+UseZGC (generational is the only mode from 24)
```

## Production story

A payment authorization API ran on Java 17 with G1 and a 16 GB heap. Its p99 was about 120 ms. But p999 spiked to 600-800 ms several times an hour. GC logs showed mixed collections with long "Object Copy" phases. They also showed frequent humongous allocations, from 4-8 MB JSON audit payloads built as `String`s. Step one was a code change. The team streamed the audit payload to Kafka instead of building it in memory. That removed most humongous allocations and cut the allocation rate by about a third. Spikes dropped to about 300 ms. Step two came after the upgrade to Java 21: generational ZGC with 25% heap headroom. GC pauses fell below 1 ms. p999 was now driven mostly by downstream calls, and CPU usage went up only a few percent. The order mattered. Changing the collector first would have hidden the allocation problem behind more CPU.

## Common follow-ups

- **"What is a safepoint?"** It is a point where all Java threads pause in known states, so the VM can inspect their stacks. STW phases need one. Time-to-safepoint can add hidden pause time (for example, a thread stuck in a long counted loop). Look at `-Xlog:safepoint`.
- **"What triggers a Full GC in G1?"** An evacuation failure it can't recover from, a failed humongous allocation, an explicit `System.gc()` (unless disabled), or running out of metaspace.
- **"Does `System.gc()` matter?"** With most collectors, it triggers a full collection. Some libraries call it (for direct buffers). `-XX:+DisableExplicitGC` stops it, but it can hurt direct-memory cleanup.
- **"Why `-Xms = -Xmx`?"** It avoids heap resizing pauses and makes container memory use predictable. `AlwaysPreTouch` also commits the pages at startup.
- **"Epsilon GC?"** A no-op collector for benchmarks and very short-lived jobs. The JVM dies when the heap is full.

## Pitfalls

- Copying tuning flags from blog posts without measuring.
- Setting `-Xmx` equal to the container limit. That leaves no room for metaspace, threads, and direct memory.
- Relying on the default collector choice in small containers.
- Huge heaps "just in case". They mean longer marking cycles, and slower full GCs if they happen.
- Ignoring allocation rate. The cheapest GC is the one that never runs.
- Treating `MaxGCPauseMillis=10` as a guarantee. G1 will shrink the young gen and collect more often, which hurts throughput.
