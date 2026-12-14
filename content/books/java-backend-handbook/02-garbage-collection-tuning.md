---
title: "Garbage Collection Tuning: G1GC vs Generational ZGC"
part: "Part I: JVM Foundations"
order: 2
excerpt: "How to choose between G1GC, built for throughput, and Generational ZGC, with sub-millisecond pauses, for APIs where latency matters."
status: "published"
createdAt: "2026-11-16T10:00:00.000Z"
updatedAt: "2026-11-16T10:00:00.000Z"
---

In the past, you had to choose: a huge heap or low P99 latency. Modern JVM garbage collectors give you both. There is one condition, though. You must pick the collector that matches your workload.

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
| Usual pause target | 50ms – 200ms | < 1ms |
| Best heap size range | 4 GB – 64 GB | 8 GB – multi-TB |
| CPU overhead | Low | Slightly higher (load barriers) |
| Safety during allocation spikes | Evacuation failure can happen | Moves objects concurrently (concurrent relocation) |

> [!TIP]
> Don't start by changing low-level survivor ratios. First, measure your allocation rate (`MB/sec`) with Java Flight Recorder (JFR). Then cut the temporary DTOs you don't need. This almost always helps more than small tweaks to GC flags.
