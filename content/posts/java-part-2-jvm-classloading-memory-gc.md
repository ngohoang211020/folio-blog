---
title: "Java & Spring Boot Mastery (Part 2): JVM Classloading, Memory Model & GC Tuning"
excerpt: "How JVM Classloaders, Heap generations, TLABs, Metaspace, and Escape Analysis work, plus how to choose between G1GC and Generational ZGC."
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
> **TL;DR:** The JVM allocates objects fast, thanks to thread-local TLABs and JIT escape analysis. It splits memory into the Heap (`-Xmx`) and native memory (Metaspace and Stacks). For GC, you pick G1GC (balanced throughput) or Generational ZGC (pauses under a millisecond).

## Classloading & JVM Memory Regions

1. **Classloading**: Three classloaders load bytecode: Bootstrap, then Platform, then Application. They use **parent delegation**, which means each loader asks its parent first. The steps are `load`, then `link`, then `initialize`.
2. **Heap (`-Xmx`)**: This holds your objects. It has a Young Gen (Eden plus Survivor spaces) and an Old Gen. Each thread gets its own **TLAB** (Thread-Local Allocation Buffer). Inside it, the thread allocates by just bumping a pointer, with no locks.
3. **Non-Heap Native Memory**: This includes **Metaspace** (class metadata; watch for leaks from dynamic proxy generation), the JIT Code Cache, Thread Stacks (`~1MB` per platform thread), and Direct `ByteBuffer`s (Netty/NIO).

```mermaid
flowchart LR
    Alloc["new OrderDTO()"] --> Escape{"JIT Escape Analysis?"}
    Escape -- "Does not escape method" --> Stack["Scalar Replacement / Stack Alloc (Zero GC!)"]
    Escape -- "Escapes method" --> TLAB["Fast Bump-Pointer in Thread TLAB (Eden)"]
```

## G1GC vs Generational ZGC (Java 21+)

| Dimension | G1GC (Default) | Generational ZGC (`-XX:+UseZGC -XX:+ZGenerational`) |
| :--- | :--- | :--- |
| **Pause Times** | Usually 50–200ms stop-the-world (STW) evacuation pauses | Under a millisecond (`< 1ms`), with concurrent relocation |
| **Throughput / CPU** | Higher peak throughput, less CPU overhead | A bit more CPU overhead for colored pointers and barriers |
| **Container Flag** | `-XX:MaxRAMPercentage=75.0` | `-XX:MaxRAMPercentage=75.0 -XX:+UseZGC -XX:+ZGenerational` |

> [!TIP]
> Want to go deeper on container sizing and GC logging flags? See the [Java Backend Engineering Handbook](/books/java-backend-handbook).

## Recommended Sources

- [Oracle HotSpot VM Garbage Collection Tuning Guide](https://docs.oracle.com/en/java/javase/21/gctuning/)
- [Baeldung — JVM Memory & Garbage Collectors](https://www.baeldung.com/jvm-garbage-collectors)
