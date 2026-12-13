---
title: Describe the JVM memory areas. What lives on the heap vs the stack vs metaspace?
topic: jvm
kind: concept
difficulty: medium
tags: [jvm, memory, heap]
order: 10
spokenAnswer: >-
  Each thread has its own stack with frames holding local primitives and references, plus a program counter. The
  heap is shared and holds all objects and arrays, and it's what the garbage collector manages, usually split into
  young and old generations. Metaspace, since Java 8, holds class metadata in native memory instead of the old
  PermGen, so it's bounded by MaxMetaspaceSize rather than heap. There's also the code cache for JIT-compiled code,
  and direct buffers and thread stacks in native memory. In containers this matters: total memory is heap plus
  metaspace plus thread stacks plus direct memory, so I set MaxRAMPercentage to around 70 to 75 percent and leave
  headroom, otherwise the pod gets OOM-killed even though the heap looks fine.
createdAt: 2026-12-13T00:00:00.000Z
---

| Area | Shared? | Contents | Error when full |
|---|---|---|---|
| Thread stack | per thread | frames: locals, operand stack, return address | `StackOverflowError` |
| Heap (young: Eden + Survivors, old) | shared | objects, arrays, string pool | `OutOfMemoryError: Java heap space` |
| Metaspace (native) | shared | class metadata, method bytecode | `OOM: Metaspace` (classloader leaks!) |
| Code cache | shared | JIT-compiled native code | JIT stops compiling |
| Direct / native | shared | `ByteBuffer.allocateDirect`, Netty, thread stacks | `OOM: Direct buffer memory` / container OOMKill |

## Escape analysis
The JIT may **scalar-replace** objects that never escape a method, so "all objects are on the heap" is the logical model, not always the physical one.

## Containers (the practical part)

```bash
JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError -XX:+HeapDumpOnOutOfMemoryError"
```

- JVM is container-aware since 10 (8u191).
- Pod memory = heap + metaspace + (threads × `-Xss`) + direct + code cache + GC overhead.
- Diagnose native growth with `-XX:NativeMemoryTracking=summary` + `jcmd <pid> VM.native_memory`.
