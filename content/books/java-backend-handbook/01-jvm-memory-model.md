---
title: "JVM Runtime Memory Architecture & Object Allocation"
part: "Part I: JVM Foundations"
order: 1
excerpt: "How Heap generations, Thread Stacks, Metaspace, and TLABs work together when a Java microservice handles requests."
status: "published"
createdAt: "2026-11-15T10:05:00.000Z"
updatedAt: "2026-11-15T10:05:00.000Z"
---

Think about any performance problem or OutOfMemory incident in a Java service. In the end, it always comes back to one question: where does the data live inside the JVM process? There are four main places. They are the **Heap**, **Metaspace**, **Thread Stacks**, and **Off-Heap Direct Buffers**.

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

Say your service runs 64 threads that all create objects on the heap. You don't want them all fighting for one global lock. So the JVM gives each thread its own private area inside Eden space. We call it a **Thread-Local Allocation Buffer (TLAB)**. Because of this, `new OrderDTO()` runs as a single pointer bump (`top += size`). No lock is needed.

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
> Never set `-Xmx` to 100% of your Kubernetes pod memory limit. Leave 25–30% extra room for Metaspace, thread stacks, the JIT code cache, and Netty off-heap buffers. If you skip this step, the Linux OOM killer can suddenly stop your JVM.

```bash
java \
  -XX:InitialRAMPercentage=50.0 \
  -XX:MaxRAMPercentage=70.0 \
  -XX:+ExitOnOutOfMemoryError \
  -jar service.jar
```
