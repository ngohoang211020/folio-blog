---
title: Compare G1, ZGC and Parallel GC. How do you choose and tune a collector?
topic: jvm
kind: concept
difficulty: hard
tags: [gc, g1, zgc, tuning]
order: 20
spokenAnswer: >-
  Parallel GC maximizes throughput with stop-the-world collections, good for batch jobs where pauses don't matter.
  G1, the default since Java 9, splits the heap into regions, collects the regions with the most garbage first and
  targets a pause goal, 200 milliseconds by default, a good balance for most services. ZGC, generational since Java 21,
  does almost everything concurrently with colored pointers and load barriers, giving sub-millisecond pauses even on
  huge heaps, at the cost of some CPU and throughput. My approach: start with G1 and a sensible heap size, turn on GC
  logging, measure p99 latency and allocation rate, and switch to ZGC only if pause times are a real SLO problem.
  Most GC issues are actually allocation or leak problems, so I fix the code before tuning flags.
createdAt: 2026-12-13T00:00:00.000Z
---

## Generational hypothesis
Most objects die young → cheap young collections (copying Eden → Survivor → promote to Old after tenuring threshold).

| Collector | Pauses | Best for | Notes |
|---|---|---|---|
| Serial | STW, single thread | tiny heaps, CLI | default in very small containers (<2 CPU / <1.8 GB) |
| Parallel | STW, multi-thread | batch, throughput | |
| **G1** (default) | short STW + concurrent marking | most services, 4–32 GB | `-XX:MaxGCPauseMillis=200`, humongous objects ≥ ½ region |
| **ZGC** (gen. in 21+) | < 1 ms | latency-sensitive, large heaps | colored pointers + load barriers; more CPU |
| Shenandoah | < 10 ms | similar to ZGC | concurrent compaction via forwarding pointers |

## Tuning workflow
1. Enable logs: `-Xlog:gc*:file=gc.log:time,uptime,level,tags`.
2. Look at: allocation rate, promotion rate, pause p99, time in GC %, old-gen after full GC (leak?).
3. Fix code first: reduce allocation (pooling buffers, avoiding boxing, streaming large payloads).
4. Size heap (`-Xms = -Xmx` in prod for predictability).
5. Only then flags: pause target, `G1HeapRegionSize` for humongous allocations, or switch collector.

```bash
-XX:+UseZGC -XX:+ZGenerational   # Java 21 (generational is default from 23)
```

**Follow-ups:** What is a safepoint? What triggers a Full GC in G1 (evacuation failure, humongous allocation failure, metaspace)?
