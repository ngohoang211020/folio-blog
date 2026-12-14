---
title: "Java Virtual Threads (Project Loom) Deep Dive: Carrier Threads, Pinning & Throughput"
excerpt: "How JVM virtual threads separate concurrency from OS threads, when pinning happens on synchronized blocks, and how to benchmark I/O-heavy microservices."
category: "java"
tags:
  - java
  - jvm
  - concurrency
  - virtual-threads
status: "published"
featured: true
createdAt: "2026-11-24T14:20:00.000Z"
updatedAt: "2026-11-29T08:15:00.000Z"
---

For twenty years, you had two ways to scale blocking Java services. You could tune platform thread pools (`200` Tomcat threads). Or you could rewrite simple imperative code into reactive `Mono`/`Flux` chains. Java 21 added virtual threads. They bring lightweight `M:N` user-mode scheduling right into the JVM.

## How Virtual Threads Schedule onto Carrier Threads

Every platform thread wraps one OS kernel thread (`1:1`). Each one uses about 1 MB of native stack memory. Virtual threads are different. They live as lightweight continuation objects on the Java heap. They mount onto a `ForkJoinPool` of carrier threads only while they are actually computing.

```mermaid
flowchart LR
    subgraph Virtual["Thousands of Virtual Threads (Heap Continuations)"]
        VT1[Virtual Thread #1]
        VT2[Virtual Thread #2]
        VT3[Virtual Thread #3]
    end
    subgraph Carriers["OS Carrier Pool (CPU Cores)"]
        C1[Carrier Thread 1]
        C2[Carrier Thread 2]
    end
    VT1 -- "Mounted (CPU work)" --> C1
    VT2 -- "Unmounted on Blocking I/O" -.-> Park[(Heap Continuation Stack)]
    VT3 -- "Mounted while VT2 waits" --> C2
```

So what happens when a virtual thread calls a blocking socket read or `Thread.sleep()`? The JVM parks its stack chunk on the heap. Then it frees the carrier thread right away, so it can run another virtual thread.

## Thread-Per-Task Simplicity in Modern Java

```java
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.concurrent.Executors;

public class VirtualThreadFanOut {
    private static final HttpClient CLIENT = HttpClient.newHttpClient();

    public static void main(String[] args) throws Exception {
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int i = 0; i < 10_000; i++) {
                int id = i;
                executor.submit(() -> fetchOrder(id));
            }
        }
    }

    private static String fetchOrder(int id) throws Exception {
        var req = HttpRequest.newBuilder(URI.create("https://httpbin.org/anything/" + id)).build();
        return CLIENT.send(req, HttpResponse.BodyHandlers.ofString()).body();
    }
}
```

## Platform vs Virtual Threads Comparison

| Dimension | Platform Threads | Virtual Threads |
| :--- | :--- | :--- |
| Memory per thread | About 1 MB native stack | A few KB heap stack chunk |
| Practical concurrency | Hundreds to low thousands | Hundreds of thousands |
| Scheduling | Preemptive, by the OS kernel | Cooperative unmount on the JVM `ForkJoinPool` |
| Best workload | Heavy CPU-bound math | Lots of concurrent network / DB I/O |
| Pooling pattern | Required (`ExecutorService` pool) | **Never pool**. Create one per task |

## Watch Out for Pinning (`synchronized` + I/O)

> [!CAUTION]
> In Java 21 to 23, there is a catch. If you hold a `synchronized` monitor lock while doing blocking I/O, the virtual thread gets pinned to its OS carrier thread. So look at hot-path `synchronized` blocks that guard network or JDBC calls. Replace them with `ReentrantLock`. (Note: Java 24, through JEP 491, fixes monitor pinning directly in the JVM.)

```java
private final ReentrantLock lock = new ReentrantLock();

public String fetchWithLock() {
    lock.lock();
    try {
        return remoteClient.callBlockingApi();
    } finally {
        lock.unlock();
    }
}
```

> [!NOTE]
> In staging, turn on `-Djdk.tracePinnedThreads=full` or watch the `jdk.VirtualThreadPinned` JFR events. This way you catch accidental pinning before you roll out to production.
