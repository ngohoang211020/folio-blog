---
title: "Garbage Collection Tuning: G1GC vs Generational ZGC"
part: "Part I: JVM Foundations"
order: 2
excerpt: "Choosing between throughput-focused G1GC and sub-millisecond pause Generational ZGC in latency-sensitive APIs."
status: "published"
createdAt: "2026-11-16T10:00:00.000Z"
updatedAt: "2026-11-16T10:00:00.000Z"
---

Modern JVM garbage collectors no longer force you to choose between huge heaps and crisp P99 latencies, provided you match the collector to your workload profile.

## Collector Selection Flow

```mermaid
flowchart TD
    Start[Java 21+ Service] --> Latency{Strict P99 Pause < 2ms?}
    Latency -- Yes --> ZGC["Use Generational ZGC<br/>-XX:+UseZGC -XX:+ZGenerational"]
    Latency -- No --> Throughput{Balanced Throughput & Footprint?}
    Throughput -- Yes --> G1["Use G1GC (Default)<br/>-XX:MaxGCPauseMillis=100"]
    Throughput -- Small CLI / Batch --> Parallel[ParallelGC]
```

## Key GC Log Flags for Production

```bash
java \
  -XX:+UseZGC \
  -XX:+ZGenerational \
  -Xlog:gc*:file=/var/log/gc.log:time,uptime,level,tags:filecount=5,filesize=20M \
  -jar payment-api.jar
```

## G1GC vs Generational ZGC Summary

| Property | G1GC | Generational ZGC |
| :--- | :--- | :--- |
| Typical pause target | 50ms – 200ms | < 1ms |
| Heap size sweet spot | 4 GB – 64 GB | 8 GB – multi-TB |
| CPU overhead | Low | Slightly higher (load barriers) |
| Allocation spike safety | Evacuation failure possible | Concurrent relocation |

> [!TIP]
> Before tweaking low-level survivor ratios, measure allocation rate (`MB/sec`) with Java Flight Recorder (JFR). Reducing unnecessary temporary DTO allocations almost always beats GC flag micro-tuning.
