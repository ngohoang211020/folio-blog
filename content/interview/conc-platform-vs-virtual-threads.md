---
title: Platform threads vs virtual threads — what happens under the hood?
topic: concurrency
kind: concept
difficulty: hard
tags: [virtual-threads, loom, os-threads, continuations, scheduling, pinning]
order: 25
spokenAnswer: >-
  A platform thread is a thin wrapper over an operating system thread. It reserves a native stack, about one megabyte
  by default on 64-bit Linux. The kernel schedules it preemptively, and creating one is a system call. So we pool them,
  and a service can really run only a few thousand at most. A virtual thread is a Java object that the JVM schedules.
  Its frames live on the heap as stack chunks that grow and shrink. So an idle one costs around a kilobyte. The JVM
  runs virtual threads on a small ForkJoinPool of carrier threads, one per core by default. When a virtual thread hits
  a blocking call, like a socket read, a lock, a queue take, or sleep, the JDK code parks it. Its continuation is
  unmounted, the frames stay on the heap, and the carrier picks up another virtual thread. When the IO is ready, the
  poller schedules it again on any carrier. The catch is pinning. Native frames, and synchronized blocks before JDK 24,
  stop the unmount and block the carrier. JEP 491 in JDK 24 fixed the synchronized case. So virtual threads give
  simple thread per request code the scalability of async code for blocking work. But they do not make CPU-bound code
  faster. And you still need to limit concurrency against databases.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| | Platform thread | Virtual thread |
|---|---|---|
| Backed by | 1:1 with an OS thread | M:N, mounted on carrier platform threads |
| Stack | native, fixed reservation (`-Xss`, 1 MB default on 64-bit Linux) | stack chunks on the heap, grow as needed |
| Creation cost | OS call, tens of microseconds plus memory | object allocation, about a microsecond or less |
| Scheduler | OS kernel, preemptive, time-sliced | JVM `ForkJoinPool`, switches only at blocking points |
| Context switch | kernel switch, with cache and TLB effects | save and restore of Java frames in user space |
| Practical count | low thousands | millions |
| Pool them? | yes | no, one per task |
| `ThreadLocal` | fine | works, but multiplied by millions of threads |

Both are `java.lang.Thread`. You get the same API, the same debugger, and the same thread dumps (via `jcmd <pid> Thread.dump_to_file`). The whole difference is in how the JVM maps them to the CPU.

## Platform threads: what you pay for

When you call `new Thread(r).start()`, the JVM calls `pthread_create` (on Linux). The kernel allocates a task struct. The JVM reserves the stack plus guard pages. This is virtual memory, and it gets committed lazily as the stack grows. From now on, the kernel scheduler time-slices this thread against every other runnable thread on the machine.

Here are the costs that matter at scale:

- **Memory**: the reservation is mostly virtual. But committed stack, thread-local allocation buffers, and kernel structures add up. Things usually start to hurt at about ten thousand threads.
- **Context switches**: each one costs a few microseconds, plus cold CPU caches. At tens of thousands of switches per second, you can see this in CPU profiles.
- **Blocking wastes the thread**: say a thread waits 200 ms on a downstream HTTP call. For that whole time, it holds its stack and its slot in your pool.

That is why classic servers cap the request pool (Tomcat's default `maxThreads` is 200). It is also why async and reactive frameworks exist.

## Virtual threads: continuation plus scheduler

A virtual thread is two things glued together:

1. A **continuation**: a sequence of Java frames that you can pause and resume. When it yields, the frames are copied from the carrier's native stack into a `StackChunk` object on the heap. This copy happens lazily, in chunks.
2. A **scheduler**: by default, a dedicated `ForkJoinPool` in FIFO mode. Its parallelism equals `availableProcessors()`, and you can tune it with `jdk.virtualThreadScheduler.parallelism`. In some blocking cases, it can grow up to 256 carriers (`jdk.virtualThreadScheduler.maxPoolSize`) to make up for lost ones.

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

So how does this stay invisible to your code? The JDK's blocking APIs were rewritten. `Socket`, `ServerSocket`, NIO channels, `LockSupport.park`, `Thread.sleep`, `BlockingQueue`, `ReentrantLock`, `CompletableFuture.get`, and `HttpClient` all check "am I on a virtual thread?". If yes, they park the continuation instead of the OS thread. Under the hood, sockets switch to non-blocking mode and get registered with a poller.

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

A virtual thread is **pinned** when its frames cannot move off the carrier. Then a blocking call blocks the carrier itself:

| Cause | Status |
|---|---|
| Blocking inside `synchronized` or `Object.wait()` | pinned on JDK 21-23; **fixed in JDK 24 (JEP 491)** |
| A native method or foreign function frame on the stack | still pins |
| Blocking during class initialization (`<clinit>`) | still pins |
| File IO (`FileInputStream`, most file system calls) | cannot unmount; the scheduler adds a carrier for a while to make up for it |
| DNS lookup via `InetAddress` | blocking native call, handled the same way |

How do you detect it? The JFR event `jdk.VirtualThreadPinned` shows the stack. It is on by default, with a 20 ms threshold. On JDK 21-23 you can also run with `-Djdk.tracePinnedThreads=full`. Here is why it matters. With 8 carriers, 8 pinned virtual threads at the same time freeze the whole virtual thread scheduler. It looks like a deadlock, even when nothing is technically deadlocked.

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

Little's law says concurrency = throughput x latency. Say a service must handle 5,000 RPS, and each request waits 200 ms on IO. Then it needs about **1,000 concurrent requests in flight**. With platform threads, that means a 1,000-thread pool (or reactive code). With virtual threads, it is 1,000 cheap objects, and you can survive spikes to 20,000. But the CPU work per request does not change. So if CPU is your bottleneck, virtual threads give you nothing.

| Workload | Platform thread pool | Virtual threads |
|---|---|---|
| CPU-bound (hashing, JSON at scale, image resize) | best: size it to the cores | no gain, adds scheduling overhead |
| Blocking IO, high concurrency | limited by pool size | large throughput gain |
| Long-held locks or heavy `synchronized` on JDK 21 | fine | pinning risk |
| Very deep stacks, huge `ThreadLocal` caches | fine | memory multiplied per thread |

## Production story

A team turned on `spring.threads.virtual.enabled=true` in a JDK 21 order service. Throughput tests looked great. Then a soak test hung for minutes at a time. JFR showed `jdk.VirtualThreadPinned` events from two places: a legacy JDBC driver, and a `synchronized` cache method that made an HTTP call inside the lock. With 8 carriers, 8 pinned threads stalled every request. The fixes were three. They upgraded the driver to a version that replaced `synchronized` with `ReentrantLock`. They moved the HTTP call outside the lock. And they added a `Semaphore(40)` in front of the database. Why? Because 5,000 concurrent virtual threads were now queuing on a HikariCP pool of 20, which caused connection timeouts. Later, the upgrade to JDK 25 removed the whole class of `synchronized` pinning problems.

## Common follow-ups

- **Are virtual threads preemptive?** They are not time-sliced. They yield only at blocking points. So a tight CPU loop holds its carrier until it finishes.
- **Can a virtual thread be a daemon or have a priority?** They are always daemon threads. Priority is ignored.
- **Do virtual threads replace reactive programming?** For request/response IO concurrency, mostly yes. Reactive still gives you streaming, backpressure operators, and fine-grained control.
- **What about `ThreadLocal`?** It is supported. But with a million threads, every cached object is multiplied. Scoped values (final in JDK 25) are the planned replacement for passing context.
- **Is `Thread.currentThread()` the carrier?** No, it returns the virtual thread. Java code cannot see the carriers.
- **How do you see virtual threads in a dump?** Use `jcmd <pid> Thread.dump_to_file -format=json out.json`. The classic `jstack` output lists only platform threads.

## Pitfalls

- Pooling virtual threads in a fixed-size executor. That brings back the limit you wanted to remove.
- Expecting lower latency for a single request. The gain is throughput under concurrency.
- Ignoring downstream limits. The database pool becomes the queue.
- Blocking inside `synchronized` or native code on JDK 21-23.
- Running CPU-heavy work on virtual threads, which starves other virtual threads of carriers.
- Keeping large per-thread caches in `ThreadLocal`.
