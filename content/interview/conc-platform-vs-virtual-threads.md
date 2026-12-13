---
title: Platform threads vs virtual threads — what happens under the hood?
topic: concurrency
kind: concept
difficulty: hard
tags: [virtual-threads, loom, os-threads, continuations, scheduling, pinning]
order: 25
spokenAnswer: >-
  A platform thread is a thin wrapper over an operating system thread. It reserves a native stack, about one megabyte by
  default on 64-bit Linux, the kernel schedules it preemptively, and creating one is a system call, so we pool them and a
  service realistically runs a few thousand at most. A virtual thread is a Java object scheduled by the JVM. Its frames
  live on the heap as stack chunks that grow and shrink, so an idle one costs on the order of a kilobyte. The JVM runs
  virtual threads on a small ForkJoinPool of carrier threads, one per core by default. When a virtual thread hits a
  blocking call such as a socket read, a lock, a queue take or sleep, the JDK code parks it: its continuation is
  unmounted, the frames stay on the heap, and the carrier picks up another virtual thread. When the IO is ready, the
  poller reschedules it on any carrier. The catch is pinning: native frames, and synchronized blocks before JDK 24,
  prevent unmounting and block the carrier. JEP 491 in JDK 24 fixed the synchronized case. So virtual threads give
  thread-per-request code the scalability of async code for blocking workloads, but they do not make CPU-bound code
  faster and they don't remove the need to limit concurrency against databases.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| | Platform thread | Virtual thread |
|---|---|---|
| Backed by | 1:1 OS thread | M:N, mounted on carrier platform threads |
| Stack | native, fixed reservation (`-Xss`, 1 MB default on 64-bit Linux) | heap-allocated stack chunks, grow as needed |
| Creation cost | OS call, tens of microseconds plus memory | object allocation, around a microsecond or less |
| Scheduler | OS kernel, preemptive, time-sliced | JVM `ForkJoinPool`, switches only at blocking points |
| Context switch | kernel switch, cache and TLB effects | save/restore of Java frames in user space |
| Practical count | low thousands | millions |
| Pool them? | yes | no, one per task |
| `ThreadLocal` | fine | works, but multiplied by millions of threads |

Both are `java.lang.Thread`. Same API, same debugger, same thread dumps (via `jcmd <pid> Thread.dump_to_file`). The difference is entirely in how the JVM maps them to the CPU.

## Platform threads: what you pay for

When you call `new Thread(r).start()` the JVM calls `pthread_create` (Linux). The kernel allocates a task struct, the JVM reserves the stack (virtual memory, committed lazily as the stack grows) plus guard pages, and the kernel scheduler now time-slices this thread against every other runnable thread on the box.

Costs that matter at scale:

- **Memory**: the reservation is mostly virtual, but committed stack, thread-local allocation buffers, and kernel structures add up. Ten thousand threads is usually where things become painful.
- **Context switches**: a few microseconds each, plus cold CPU caches. At tens of thousands of switches per second this is visible in CPU profiles.
- **Blocking wastes the thread**: a thread waiting 200 ms on a downstream HTTP call holds its stack and its slot in your pool the whole time.

That is why classic servers cap the request pool (Tomcat's default `maxThreads` is 200) and why async/reactive frameworks exist.

## Virtual threads: continuation plus scheduler

A virtual thread is two things glued together:

1. A **continuation**: a resumable sequence of Java frames. When it yields, the frames are copied (lazily, in chunks) from the carrier's native stack into a `StackChunk` object on the heap.
2. A **scheduler**: by default a dedicated FIFO-mode `ForkJoinPool`, parallelism equal to `availableProcessors()` (tunable with `jdk.virtualThreadScheduler.parallelism`), able to grow up to 256 carriers (`jdk.virtualThreadScheduler.maxPoolSize`) to compensate in some blocking cases.

```mermaid
sequenceDiagram
    participant VT as Virtual thread
    participant C as Carrier thread (FJP worker)
    participant P as Read poller (epoll/kqueue)
    participant S as Scheduler queue
    VT->>C: mounted, runs Java code
    VT->>VT: socket.read() with no data available
    VT->>P: register socket fd for readiness
    VT->>C: yield, frames copied to heap StackChunk
    C->>S: take next runnable virtual thread
    P-->>S: fd readable, VT becomes runnable
    S->>C: any free carrier mounts VT again
    C->>VT: frames restored, read() returns data
```

The trick that makes this transparent is that the JDK's blocking APIs were rewritten. `Socket`, `ServerSocket`, NIO channels, `LockSupport.park`, `Thread.sleep`, `BlockingQueue`, `ReentrantLock`, `CompletableFuture.get`, `HttpClient` all check "am I on a virtual thread?" and, if so, park the continuation instead of the OS thread. Sockets are switched to non-blocking mode under the hood and registered with a poller.

```mermaid
stateDiagram-v2
    [*] --> NEW
    NEW --> RUNNABLE: start, submitted to scheduler
    RUNNABLE --> RUNNING: mounted on carrier
    RUNNING --> PARKED: blocking call, unmount
    PARKED --> RUNNABLE: unpark, IO ready, lock free
    RUNNING --> PINNED: blocking while pinned
    PINNED --> RUNNING: operation completes, carrier was blocked meanwhile
    RUNNING --> TERMINATED: task returns
```

## Pinning: when unmounting cannot happen

A virtual thread is **pinned** when its frames cannot be moved off the carrier, so a blocking call blocks the carrier itself:

| Cause | Status |
|---|---|
| Blocking inside `synchronized` or `Object.wait()` | pinned on JDK 21-23; **fixed in JDK 24 (JEP 491)** |
| Native method or foreign function frame on the stack | still pins |
| Blocking during class initialization (`<clinit>`) | still pins |
| File IO (`FileInputStream`, most file system calls) | not unmountable; the scheduler temporarily adds a carrier to compensate |
| DNS lookup via `InetAddress` | blocking native call, compensated similarly |

Detection: the JFR event `jdk.VirtualThreadPinned` (enabled by default with a 20 ms threshold) shows the stack. On JDK 21-23 you can also run with `-Djdk.tracePinnedThreads=full`. With 8 carriers, 8 simultaneously pinned virtual threads freeze the whole virtual thread scheduler, which looks like a deadlock even when nothing is technically deadlocked.

## Creating and using them

```java
// Platform thread, explicit name for dumps
Thread worker = Thread.ofPlatform().name("ledger-flusher").daemon(false).start(flushTask);

// One-off virtual thread
Thread vt = Thread.ofVirtual().name("req-", 0).start(() -> handle(request));

// The idiomatic way: one virtual thread per task, closed with try-with-resources
try (ExecutorService exec = Executors.newVirtualThreadPerTaskExecutor()) {
    List<Future<Quote>> quotes = suppliers.stream()
            .map(s -> exec.submit(() -> s.quote(sku)))        // each call blocks cheaply
            .toList();
    return quotes.stream().map(Main::getQuietly).toList();
}   // close() waits for all submitted tasks

// Spring Boot 3.2+: Tomcat request handling, @Async, schedulers use virtual threads
// application.yml
//   spring.threads.virtual.enabled: true
```

## Memory and throughput, roughly

By Little's law, concurrency = throughput x latency. A service that must handle 5,000 RPS where each request waits 200 ms on IO needs about **1,000 concurrent requests in flight**. With platform threads that means a 1,000-thread pool (or reactive code). With virtual threads it is 1,000 cheap objects, and spikes to 20,000 are survivable. The CPU work per request is unchanged, so if CPU is your bottleneck, virtual threads give nothing.

| Workload | Platform thread pool | Virtual threads |
|---|---|---|
| CPU-bound (hashing, JSON at scale, image resize) | best: size to cores | no gain, adds scheduling overhead |
| Blocking IO, high concurrency | limited by pool size | large throughput gain |
| Long-held locks / heavy `synchronized` on JDK 21 | fine | pinning risk |
| Very deep stacks, huge `ThreadLocal` caches | fine | memory multiplied per thread |

## Production story

A team flipped `spring.threads.virtual.enabled=true` on a JDK 21 order service. Throughput tests looked great until a soak test hung for minutes at a time. JFR showed `jdk.VirtualThreadPinned` events from a legacy JDBC driver and a `synchronized` cache method that performed an HTTP call inside the lock. With 8 carriers, 8 pinned threads stalled every request. Fixes: upgrade the driver to a version that replaced `synchronized` with `ReentrantLock`, move the HTTP call outside the lock, and add a `Semaphore(40)` in front of the database because 5,000 concurrent virtual threads were now queuing on a HikariCP pool of 20, causing connection timeouts. Upgrading to JDK 25 later removed the `synchronized` pinning class of problems entirely.

## Common follow-ups

- **Are virtual threads preemptive?** Not time-sliced. They yield only at blocking points, so a tight CPU loop holds its carrier until it finishes.
- **Can a virtual thread be a daemon or have a priority?** They are always daemon threads; priority is ignored.
- **Do virtual threads replace reactive programming?** For request/response IO concurrency, largely yes. Reactive still offers streaming, backpressure operators and fine-grained control.
- **What about `ThreadLocal`?** Supported, but with a million threads every cached object is multiplied. Scoped values (final in JDK 25) are the intended replacement for passing context.
- **Is `Thread.currentThread()` the carrier?** No, it returns the virtual thread. Carriers are hidden from Java code.
- **How do you see virtual threads in a dump?** `jcmd <pid> Thread.dump_to_file -format=json out.json`; the classic `jstack` output lists only platform threads.

## Pitfalls

- Pooling virtual threads in a fixed-size executor; that brings back the limit you wanted to remove.
- Expecting lower latency for a single request; the gain is throughput under concurrency.
- Ignoring downstream limits: the database pool becomes the queue.
- Blocking inside `synchronized` or native code on JDK 21-23.
- CPU-heavy work on virtual threads starving other virtual threads of carriers.
- Large per-thread caches in `ThreadLocal`.
