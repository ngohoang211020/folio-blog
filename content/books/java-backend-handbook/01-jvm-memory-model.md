---
title: "JVM Runtime Memory Architecture & Object Allocation"
part: "Part I: JVM Foundations"
order: 1
excerpt: "How Heap generations, Thread Stacks, Metaspace, and TLABs work together when a Java microservice serves requests."
status: "published"
createdAt: "2026-11-15T10:05:00.000Z"
updatedAt: "2026-11-15T10:05:00.000Z"
---

Every performance or OutOfMemory incident in a Java service comes back to where data lives inside the JVM process: **Heap**, **Metaspace**, **Thread Stacks**, or **Off-Heap Direct Buffers**.

## Memory Regions Overview

```mermaid
flowchart TB
    JVM[JVM Process Memory] --> Heap["Java Heap (-Xmx)"]
    JVM --> NonHeap[Native / Non-Heap Memory]

    Heap --> Young["Young Gen (Eden + S0/S1)"]
    Heap --> Old[Old / Tenured Gen]

    NonHeap --> Meta["Metaspace (Class Metadata)"]
    NonHeap --> CodeCache[JIT Code Cache]
    NonHeap --> Stacks[Per-Thread Stacks]
    NonHeap --> Direct[Direct ByteBuffers / Netty]
```

## Fast Object Allocation with TLAB

Creating objects on the heap must not require a global synchronization lock across 64 threads. Each thread reserves a private **Thread-Local Allocation Buffer (TLAB)** inside Eden space so `new OrderDTO()` executes as a single pointer bump (`top += size`).

```java
// Escape analysis can even eliminate heap allocation entirely
public double distance(double x1, double y1, double x2, double y2) {
    record Point(double x, double y) {}
    var p1 = new Point(x1, y1);
    var p2 = new Point(x2, y2);
    return Math.hypot(p2.x() - p1.x(), p2.y() - p1.y());
}
```

## Container Memory Sizing Checklist

> [!IMPORTANT]
> Never set `-Xmx` to 100% of your Kubernetes pod memory limit. Leave 25–30% headroom for Metaspace, thread stacks, JIT code cache, and Netty off-heap buffers so the Linux OOM killer never terminates your JVM abruptly.

```bash
java \
  -XX:InitialRAMPercentage=50.0 \
  -XX:MaxRAMPercentage=70.0 \
  -XX:+ExitOnOutOfMemoryError \
  -jar service.jar
```
