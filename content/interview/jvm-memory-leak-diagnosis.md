---
title: A service's heap keeps growing until OOM in production. How do you investigate?
topic: jvm
kind: concept
difficulty: hard
tags: [troubleshooting, heap-dump, production]
order: 30
spokenAnswer: >-
  First I confirm it's a real leak and not just a heap that's too small: I look at old generation usage after each
  full or mixed GC in GC logs or metrics. If the floor keeps rising, it's a leak. I make sure the JVM writes a heap dump
  on OutOfMemoryError, or I take one with jcmd GC.heap_dump on a pod I've pulled out of the load balancer, then open it in
  Eclipse MAT and look at the dominator tree and the leak suspects report to find which objects retain most memory
  and their GC root path. Typical culprits are unbounded caches or maps, ThreadLocals in thread pools, listeners never
  removed, and classloader leaks on redeploy. If the heap is fine but the pod still gets killed, it's native memory, so I
  use Native Memory Tracking. Then I fix, add a bounded cache or eviction, and add an alert on old-gen after GC.
createdAt: 2026-12-13T00:00:00.000Z
---

## Step by step

1. **Confirm**: old-gen occupancy *after* GC trending up (Micrometer `jvm_memory_used_bytes{area="heap"}`, GC logs). Saw-tooth with stable floor = not a leak.
2. **Capture evidence** safely:
   ```bash
   -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps
   jcmd <pid> GC.class_histogram | head -30      # cheap, quick look
   jcmd <pid> GC.heap_dump /dumps/app.hprof       # STW! drain traffic first
   ```
3. **Analyze** in Eclipse MAT: *Leak Suspects*, *Dominator Tree*, *Path to GC Roots (exclude weak refs)*. Compare two histograms taken minutes apart.
4. **Common causes**

| Cause | Fix |
|---|---|
| Unbounded `static Map` cache | Caffeine with `maximumSize` / TTL |
| `ThreadLocal` in pooled threads | `remove()` in `finally` |
| Listeners/callbacks not deregistered | Weak refs or explicit lifecycle |
| Huge result sets loaded in memory | Pagination / streaming (`Stream<T>` with fetch size) |
| Classloader leak (hot redeploy) | Stop threads/drivers on shutdown |
| Native: direct buffers, Netty, glibc arenas | NMT, `MALLOC_ARENA_MAX=2`, jemalloc |

5. **Prevent**: alert on heap-after-GC > 80 %, load test with soak runs, JFR continuous recording (`-XX:StartFlightRecording`) for allocation profiling.
