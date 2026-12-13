---
title: Platform threads vs virtual threads — what happens under the hood?
topic: concurrency
kind: concept
difficulty: hard
tags: [virtual-threads, loom, os-threads]
order: 25
spokenAnswer: >-
  A platform thread is a thin wrapper over an operating system thread: about one megabyte of reserved stack, scheduled
  by the OS kernel, expensive to create and context switch, so we pool them and can only have a few thousand. A virtual
  thread is a Java object scheduled by the JVM. Its stack lives on the heap as stack chunks and grows as needed, so it
  costs a few hundred bytes to a few kilobytes. The JVM runs virtual threads on a small ForkJoinPool of carrier platform
  threads. When a virtual thread blocks on IO, a lock or sleep, the JVM saves its continuation, unmounts it from the
  carrier, and mounts another one, so blocking becomes cheap. Since JDK 24 even synchronized blocks no longer pin the
  carrier. The result: thread-per-request code that scales like async code, but it doesn't make CPU-bound work faster.
createdAt: 2026-12-13T00:00:00.000Z
---

| | Platform thread | Virtual thread |
|---|---|---|
| Backed by | 1:1 OS thread | M:N on carrier threads (ForkJoinPool, ≈ #cores) |
| Stack | fixed, ~1 MB reserved, native | growable stack chunks on the **heap** |
| Creation cost | ~µs + syscall | ~ns, just an object |
| Scheduling | OS kernel, preemptive | JVM, cooperative at blocking points |
| How many | thousands | millions |
| Pool them? | yes | **no** — one per task |

## Mount / unmount
1. Virtual thread runs → **mounted** on a carrier.
2. Hits a blocking op (socket read, `LockSupport.park`, `Thread.sleep`, `BlockingQueue.take`) → JDK code yields: continuation frames are copied to the heap, carrier is freed.
3. When IO is ready → continuation is re-scheduled on any carrier.

## Pinning (when unmount can't happen)
- Native frames / JNI, and (JDK 21–23) `synchronized` blocks → carrier blocked too.
- **JDK 24 — JEP 491** makes `synchronized` release the carrier; remaining pinning cases are rarer (native code, class init).
- Detect with JFR event `jdk.VirtualThreadPinned`.

```java
Thread.ofPlatform().name("worker").start(task);
Thread.ofVirtual().name("req-", 0).start(task);
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) { ... }
```

**Interview trap:** "Virtual threads are faster" → no; they increase *throughput* for blocking workloads, not per-request speed.
