---
title: "Java & Spring Boot Mastery (Part 2): JVM Classloading, Memory Model & GC Tuning"
excerpt: "How JVM Classloaders, Heap generations, TLABs, Metaspace, and Escape Analysis work—plus choosing between G1GC and Generational ZGC."
category: "java"
tags:
  - jvm
  - garbage-collection
  - zgc
  - g1gc
  - java
status: "published"
series: "Java & Spring Boot Mastery"
part: 2
createdAt: "2026-12-03T08:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** The JVM allocates fast via thread-local TLABs and JIT escape analysis, splits memory into Heap (`-Xmx`) and native Metaspace/Stacks, and gives you G1GC (balanced throughput) or Generational ZGC (sub-millisecond pauses).

## Classloading & JVM Memory Regions

1. **Classloading**: Bootstrap -> Platform -> Application classloaders load bytecode using **parent delegation** (`load` -> `link` -> `initialize`).
2. **Heap (`-Xmx`)**: Holds objects across Young Gen (Eden + Survivor spaces) and Old Gen. Each thread gets a private **TLAB** (Thread-Local Allocation Buffer) for lock-free pointer-bump allocation.
3. **Non-Heap Native Memory**: **Metaspace** (class metadata—watch leaks from dynamic proxy generation!), JIT Code Cache, Thread Stacks (`~1MB` per platform thread), and Direct `ByteBuffer`s (Netty/NIO).

```mermaid
flowchart LR
    Alloc["new OrderDTO()"] --> Escape{"JIT Escape Analysis?"}
    Escape -- "Does not escape method" --> Stack["Scalar Replacement / Stack Alloc (Zero GC!)"]
    Escape -- "Escapes method" --> TLAB["Fast Bump-Pointer in Thread TLAB (Eden)"]
```

## G1GC vs Generational ZGC (Java 21+)

| Dimension | G1GC (Default) | Generational ZGC (`-XX:+UseZGC -XX:+ZGenerational`) |
| :--- | :--- | :--- |
| **Pause Times** | Typically 50–200ms STW evacuation pauses | Sub-millisecond (`< 1ms`) concurrent relocation |
| **Throughput / CPU** | Higher peak throughput, lower CPU overhead | Slightly higher CPU overhead for colored pointers/barriers |
| **Container Flag** | `-XX:MaxRAMPercentage=75.0` | `-XX:MaxRAMPercentage=75.0 -XX:+UseZGC -XX:+ZGenerational` |

> [!TIP]
> For a deeper dive into container sizing and GC logging flags, see [Java Backend Engineering Handbook](/books/java-backend-handbook).

## Recommended Sources

- [Oracle HotSpot VM Garbage Collection Tuning Guide](https://docs.oracle.com/en/java/javase/21/gctuning/)
- [Baeldung — JVM Memory & Garbage Collectors](https://www.baeldung.com/jvm-garbage-collectors)
