---
title: Describe the JVM memory areas. What lives on the heap vs the stack vs metaspace?
topic: jvm
kind: concept
difficulty: medium
tags: [jvm, memory, heap, stack, metaspace, containers, native-memory, escape-analysis]
order: 10
spokenAnswer: >-
  I split JVM memory into per-thread areas and shared areas. Each thread has its own stack, made of frames, one per
  method call, holding local variables, the operand stack and the return address. Primitive locals and references
  live there, and the stack is freed automatically when the method returns, so the GC never touches it. Each thread
  also has a program counter. The heap is shared and holds all objects and arrays, including the string pool since
  Java 7, and it is what the garbage collector manages, usually split into young and old generations. Metaspace, which
  replaced PermGen in Java 8, holds class metadata in native memory, so it grows outside the heap and is only bounded
  if I set MaxMetaspaceSize. Then there is the code cache for JIT-compiled code, and other native memory, direct byte
  buffers, thread stacks themselves, GC data structures and memory used by native libraries. This matters a lot in
  containers, because the pod limit has to cover all of it, not just the heap. So I set MaxRAMPercentage to around 70
  to 75 percent, keep thread counts sane, cap direct memory if I use Netty, and when the pod is OOM killed while the
  heap looks fine, I use Native Memory Tracking to find which area is growing.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The JVM process memory is **much more than the heap**. Per thread: stack + PC register. Shared: heap (GC-managed objects), metaspace (class metadata, native), code cache (JIT output), plus native allocations for direct buffers, GC bookkeeping, symbols and libraries. Errors, tuning flags and diagnostic tools differ per area, and in containers the **sum** must stay below the memory limit or the kernel OOM-kills the process with no Java stack trace.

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

| Area | Per thread / shared | Contents | Sized by | Error when exhausted |
|---|---|---|---|---|
| Java stack | per thread | frames: locals, operand stack, frame data | `-Xss` (default 1 MB on 64-bit Linux) | `StackOverflowError` |
| PC register | per thread | current bytecode address | n/a | n/a |
| Heap | shared | objects, arrays, string pool, static fields' *values* (the objects) | `-Xmx`, `-Xms`, `MaxRAMPercentage` | `OOM: Java heap space` |
| Metaspace | shared, native | class metadata, method bytecode, constant pools | `MaxMetaspaceSize` (unbounded by default) | `OOM: Metaspace` |
| Compressed class space | shared, native | compressed class pointers part of metaspace | `CompressedClassSpaceSize` (1 GB default) | `OOM: Compressed class space` |
| Code cache | shared, native | JIT compiled code, stubs | `ReservedCodeCacheSize` (240 MB with tiered) | JIT stops: "CodeCache is full" |
| Direct memory | shared, native | `ByteBuffer.allocateDirect`, NIO, Netty | `MaxDirectMemorySize` (defaults to ~max heap) | `OOM: Direct buffer memory` |
| Thread stacks (native side) | per thread | reserved virtual memory per thread | `-Xss` × threads | `unable to create native thread` |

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

- When the method returns, its frame is popped instantly; nothing for the GC to do.
- Objects survive as long as something reachable refers to them.
- Static fields: the *reference* lives with the class (in the `java.lang.Class` mirror object, which is on the heap since Java 7), the object itself on the heap.
- With virtual threads (Java 21), stack frames of a parked virtual thread are copied to **heap** objects (stack chunks), which is why millions of virtual threads are affordable.

### Escape analysis

"All objects live on the heap" is the logical model. C2's escape analysis can prove an object never leaves the method (or thread) and then **scalar-replace** it: its fields become locals in registers or stack slots, and no allocation happens at all. Iterators in simple loops and small temporary value objects often disappear this way. It is an optimization, not a guarantee, and only in compiled, hot code.

## Heap layout and the generations

- **Young generation**: Eden (new objects, allocated via thread-local allocation buffers) + two Survivor spaces. Minor GCs copy live objects out.
- **Old generation**: objects that survived several young GCs (tenuring threshold up to 15) or large ("humongous" in G1) objects.
- G1 and generational ZGC manage these as **regions/pages** rather than fixed contiguous spaces, but the generational idea is the same.
- **Object layout**: 12-byte header with compressed class pointers (mark word + klass pointer), fields, padding to 8 bytes. JDK 24's compact object headers (JEP 450, experimental, `-XX:+UseCompactObjectHeaders`) shrink it to 8 bytes; JDK 25 made it a product feature.
- **Compressed oops**: with heaps under ~32 GB, references are 4 bytes instead of 8. Going from a 31 GB to a 33 GB heap can actually *reduce* usable capacity. Keep heaps under ~31 GB unless you go much bigger.

## Metaspace: PermGen's replacement

- Java 7 and earlier: class metadata and interned strings in **PermGen**, a fixed-size part of the heap. `OOM: PermGen space` on redeploys was routine.
- Java 7 moved interned strings and static values to the heap; Java 8 replaced PermGen with **Metaspace** in native memory.
- Metaspace is freed when a **class loader** becomes unreachable, all its classes at once. Leaks come from loaders that stay reachable: hot redeploy in app servers, frameworks generating classes per request (dynamic proxies, Groovy/JS script engines compiling scripts repeatedly), or caches keyed by `Class`.
- Since unbounded metaspace can eat the container's memory, I set `-XX:MaxMetaspaceSize` (e.g. 256-512 MB for typical Spring apps) so a leak fails loudly instead of OOM-killing the pod.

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

Since Java 10 (and 8u191) the JVM reads cgroup limits (v1 and v2) for CPU and memory. Default max heap is **25%** of the container limit, which wastes memory for typical services, so set it explicitly:

```bash
JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 \
  -XX:MaxMetaspaceSize=256m \
  -XX:MaxDirectMemorySize=256m \
  -XX:+ExitOnOutOfMemoryError \
  -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps"
```

How much headroom? Measure. Typical Spring Boot services land around 250-500 MB of non-heap memory; Netty-heavy or thread-heavy services more. For small containers (under 1 GiB), 75% heap is often too aggressive; 60-65% is safer.

### Diagnosing a native OOM-kill

```bash
java -XX:NativeMemoryTracking=summary ...      # adds some overhead; enable when investigating
jcmd <pid> VM.native_memory summary
# Output categories: Java Heap, Class, Thread, Code, GC, Compiler, Internal, Other, Symbol, Arena Chunk ...
jcmd <pid> VM.native_memory baseline           # later: summary.diff to see what grows
```

If NMT totals are stable but RSS keeps growing, suspect memory outside the JVM's view: glibc malloc arena fragmentation (`MALLOC_ARENA_MAX=2` or jemalloc), JNI libraries, or memory-mapped files.

## Production story

A Spring Cloud Gateway service (Netty) ran in 1 GiB pods with `-Xmx768m`. Pods got `OOMKilled` under load spikes, yet heap graphs peaked at only 600 MB and no heap dump ever appeared, because the kernel killed the process, not the JVM. NMT showed "Other" (direct buffers) climbing to ~300 MB during spikes, plus ~120 MB metaspace, ~60 MB threads, and ~80 MB code cache and GC. The sum exceeded 1 GiB. The fix: `MaxRAMPercentage=60` instead of a fixed `-Xmx`, `-XX:MaxDirectMemorySize=192m` so Netty applies backpressure via its pooled allocator limits instead of growing, and the pod limit raised to 1.25 GiB. OOM-kills stopped, and when direct memory is now exhausted it surfaces as a Java error with a stack trace.

## Common follow-ups

- **"Where are static variables stored?"** The static field slots live with the class mirror (`java.lang.Class` instance) on the heap since Java 7; objects they reference are ordinary heap objects. The *metadata* about the field is in metaspace.
- **"Is the string pool on the heap?"** Yes since Java 7; its hashtable structure is native.
- **"What causes `StackOverflowError`?"** Deep or unbounded recursion (e.g. bidirectional JPA `toString`, recursive JSON serialization). Raising `-Xss` is a patch; fix the recursion or convert to iteration.
- **"Does the JMM relate to these areas?"** Different concept: the Java Memory Model defines visibility and ordering between threads (happens-before), not physical layout. Interviewers sometimes mix them up; clarify politely.
- **"Why is RSS bigger than -Xmx right after startup?"** Metaspace, code cache, thread stacks, GC data structures and the CDS archive are all outside the heap.

## Pitfalls

- Setting `-Xmx` equal to the container limit.
- Relying on the 25% default heap in containers.
- Leaving metaspace and direct memory unbounded in small pods.
- Thousands of platform threads with the default 1 MB stack reservation (prefer virtual threads or bounded pools).
- Heaps just above 32 GB, losing compressed oops.
- Assuming "no Java OOM" means "no memory problem"; check `kubectl describe pod` for `OOMKilled`.
