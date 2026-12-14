---
title: Describe the JVM memory areas. What lives on the heap vs the stack vs metaspace?
topic: jvm
kind: concept
difficulty: medium
tags: [jvm, memory, heap, stack, metaspace, containers, native-memory, escape-analysis]
order: 10
spokenAnswer: >-
  I split JVM memory into per-thread areas and shared areas. Each thread has its own stack. The stack is made of
  frames, one per method call. A frame holds local variables, the operand stack, and the return address. Primitive
  locals and references live there. The stack is freed automatically when the method returns, so the GC never touches
  it. Each thread also has a program counter. The heap is shared. It holds all objects and arrays, including the string
  pool since Java 7. The garbage collector manages it, and it is usually split into young and old generations.
  Metaspace replaced PermGen in Java 8. It holds class metadata in native memory. So it grows outside the heap, and it
  is only bounded if I set MaxMetaspaceSize. Then there is the code cache for JIT-compiled code. And there is other
  native memory: direct byte buffers, the thread stacks themselves, GC data structures, and memory used by native
  libraries. This matters a lot in containers, because the pod limit has to cover all of it, not just the heap. So I set
  MaxRAMPercentage to around 70 to 75 percent. I keep thread counts sane, and I cap direct memory if I use Netty. When
  the pod is OOM killed but the heap looks fine, I use Native Memory Tracking to find which area is growing.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The JVM process uses **much more memory than the heap**. Each thread has a stack and a PC register. Shared areas are the heap (objects managed by the GC), metaspace (class metadata, native), and the code cache (JIT output). On top of that come native allocations for direct buffers, GC bookkeeping, symbols, and libraries. Each area has its own errors, tuning flags, and diagnostic tools. In containers, the **sum** must stay below the memory limit. If it does not, the kernel OOM-kills the process, and you get no Java stack trace.

## The map

```mermaid
flowchart TB
    subgraph PerThread["Per thread"]
        ST["Java stack: frames (locals, operand stack)"]
        PC[PC register]
        NS[Native method stack]
    end
    subgraph Shared["Shared by all threads"]
        subgraph HeapBox["Heap (-Xmx)"]
            Y["Young: Eden + Survivors"]
            O["Old generation"]
        end
        MS["Metaspace (native)"]
        CC["Code cache (native)"]
        DM["Direct buffers, GC structures, symbols, malloc (native)"]
    end
```

| Area | Per thread / shared | Contents | Sized by | Error when full |
|---|---|---|---|---|
| Java stack | per thread | frames: locals, operand stack, frame data | `-Xss` (default 1 MB on 64-bit Linux) | `StackOverflowError` |
| PC register | per thread | address of the current bytecode | n/a | n/a |
| Heap | shared | objects, arrays, string pool, the *values* of static fields (the objects) | `-Xmx`, `-Xms`, `MaxRAMPercentage` | `OOM: Java heap space` |
| Metaspace | shared, native | class metadata, method bytecode, constant pools | `MaxMetaspaceSize` (no limit by default) | `OOM: Metaspace` |
| Compressed class space | shared, native | the compressed class pointers part of metaspace | `CompressedClassSpaceSize` (1 GB default) | `OOM: Compressed class space` |
| Code cache | shared, native | JIT-compiled code, stubs | `ReservedCodeCacheSize` (240 MB with tiered) | the JIT stops: "CodeCache is full" |
| Direct memory | shared, native | `ByteBuffer.allocateDirect`, NIO, Netty | `MaxDirectMemorySize` (defaults to ~max heap) | `OOM: Direct buffer memory` |
| Thread stacks (native side) | per thread | virtual memory reserved for each thread | `-Xss` × threads | `unable to create native thread` |

## Stack vs heap, concretely

```java
public Order createOrder(long customerId, List<Item> items) {
    int count = items.size();                         // primitive local -> stack slot
    BigDecimal total = BigDecimal.ZERO;               // reference on stack, object on heap (shared constant)
    for (Item i : items) {                            // iterator object: heap (or scalar-replaced, see below)
        total = total.add(i.price());                 // each add() creates a new BigDecimal on the heap
    }
    var order = new Order(customerId, items, total);  // reference on stack, Order object on heap
    return order;                                     // the reference escapes to the caller
}
```

- When the method returns, its frame is popped right away. The GC has nothing to do.
- Objects stay alive as long as something reachable points to them.
- Static fields: the *reference* lives with the class, in the `java.lang.Class` mirror object (on the heap since Java 7). The object itself is on the heap.
- With virtual threads (Java 21), the stack frames of a parked virtual thread are copied to **heap** objects (stack chunks). This is why you can afford millions of virtual threads.

### Escape analysis

"All objects live on the heap" is the logical model. But C2's escape analysis can prove that an object never leaves the method (or thread). Then it can **scalar-replace** it. Its fields become locals in registers or stack slots, and no allocation happens at all. Iterators in simple loops and small temporary value objects often disappear this way. Keep in mind this is an optimization, not a guarantee. It only happens in compiled, hot code.

## Heap layout and the generations

- **Young generation**: Eden plus two Survivor spaces. New objects go to Eden, allocated through thread-local allocation buffers. Minor GCs copy the live objects out.
- **Old generation**: objects that survived several young GCs (the tenuring threshold is up to 15), and large objects ("humongous" in G1).
- G1 and generational ZGC manage these as **regions/pages**, not as fixed contiguous spaces. But the generational idea is the same.
- **Object layout**: a 12-byte header with compressed class pointers (mark word + klass pointer), then the fields, then padding to 8 bytes. JDK 24's compact object headers (JEP 450, experimental, `-XX:+UseCompactObjectHeaders`) shrink the header to 8 bytes. JDK 25 made it a product feature.
- **Compressed oops**: with heaps under ~32 GB, references take 4 bytes instead of 8. So going from a 31 GB heap to a 33 GB heap can actually *reduce* the space you can use. Keep heaps under ~31 GB, unless you go much bigger.

## Metaspace: PermGen's replacement

- In Java 7 and earlier, class metadata and interned strings lived in **PermGen**, a fixed-size part of the heap. Seeing `OOM: PermGen space` after redeploys was normal.
- Java 7 moved interned strings and static values to the heap. Java 8 replaced PermGen with **Metaspace** in native memory.
- Metaspace is freed when a **class loader** becomes unreachable. All its classes go at once. Leaks come from loaders that stay reachable. Examples: hot redeploy in app servers, frameworks that generate classes per request (dynamic proxies, Groovy/JS script engines that compile scripts again and again), or caches keyed by `Class`.
- Metaspace with no limit can eat the container's memory. So I set `-XX:MaxMetaspaceSize` (for example 256-512 MB for typical Spring apps). That way a leak fails loudly, instead of getting the pod OOM-killed.

```bash
jcmd <pid> VM.metaspace           # usage per loader type, fragmentation
jcmd <pid> VM.classloader_stats   # how many loaders, classes per loader
```

## Containers: the practical part

```mermaid
flowchart LR
    L["Container limit e.g. 2 GiB"] --> H["Heap ~70-75%"]
    L --> M["Metaspace ~100-250 MB"]
    L --> T["Threads: count x stack (committed part)"]
    L --> C["Code cache ~50-240 MB"]
    L --> D["Direct / Netty buffers"]
    L --> G["GC structures (G1 remsets, ZGC metadata)"]
    L --> X["malloc arenas, libraries, page cache headroom"]
```

Since Java 10 (and 8u191), the JVM reads cgroup limits (v1 and v2) for CPU and memory. The default max heap is **25%** of the container limit. That wastes memory for typical services, so set it yourself:

```bash
JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 \
  -XX:MaxMetaspaceSize=256m \
  -XX:MaxDirectMemorySize=256m \
  -XX:+ExitOnOutOfMemoryError \
  -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps"
```

How much headroom do you need? Measure it. Typical Spring Boot services use about 250-500 MB of non-heap memory. Services with lots of Netty or lots of threads use more. For small containers (under 1 GiB), 75% heap is often too aggressive. 60-65% is safer.

### Diagnosing a native OOM-kill

```bash
java -XX:NativeMemoryTracking=summary ...      # adds some overhead; enable when investigating
jcmd <pid> VM.native_memory summary
# Output categories: Java Heap, Class, Thread, Code, GC, Compiler, Internal, Other, Symbol, Arena Chunk ...
jcmd <pid> VM.native_memory baseline           # later: summary.diff to see what grows
```

What if the NMT totals are stable but RSS keeps growing? Then suspect memory the JVM cannot see. That can be glibc malloc arena fragmentation (`MALLOC_ARENA_MAX=2` or jemalloc), JNI libraries, or memory-mapped files.

## Production story

A Spring Cloud Gateway service (Netty) ran in 1 GiB pods with `-Xmx768m`. Pods got `OOMKilled` during load spikes. Yet the heap graphs peaked at only 600 MB, and no heap dump ever showed up. Why? The kernel killed the process, not the JVM. NMT showed "Other" (direct buffers) climbing to ~300 MB during spikes. On top of that came ~120 MB metaspace, ~60 MB threads, and ~80 MB for code cache and GC. The sum went over 1 GiB. The fix had three parts. They used `MaxRAMPercentage=60` instead of a fixed `-Xmx`. They set `-XX:MaxDirectMemorySize=192m`, so Netty applies backpressure through its pooled allocator limits instead of growing. And they raised the pod limit to 1.25 GiB. The OOM-kills stopped. Now, when direct memory runs out, it shows up as a Java error with a stack trace.

## Common follow-ups

- **"Where are static variables stored?"** Since Java 7, the static field slots live with the class mirror (the `java.lang.Class` instance) on the heap. The objects they point to are normal heap objects. The *metadata* about the field is in metaspace.
- **"Is the string pool on the heap?"** Yes, since Java 7. Its hashtable structure is native.
- **"What causes `StackOverflowError`?"** Deep or unbounded recursion (for example a bidirectional JPA `toString`, or recursive JSON serialization). Raising `-Xss` is only a patch. Fix the recursion, or turn it into a loop.
- **"Does the JMM relate to these areas?"** No, it is a different concept. The Java Memory Model defines visibility and ordering between threads (happens-before), not the physical layout. Interviewers sometimes mix them up, so clarify politely.
- **"Why is RSS bigger than -Xmx right after startup?"** Because metaspace, the code cache, thread stacks, GC data structures, and the CDS archive all live outside the heap.

## Pitfalls

- Setting `-Xmx` equal to the container limit.
- Relying on the 25% default heap in containers.
- Leaving metaspace and direct memory unbounded in small pods.
- Thousands of platform threads, each with the default 1 MB stack reservation (prefer virtual threads or bounded pools).
- Heaps just above 32 GB, which lose compressed oops.
- Assuming "no Java OOM" means "no memory problem". Check `kubectl describe pod` for `OOMKilled`.
