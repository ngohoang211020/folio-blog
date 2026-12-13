---
title: CPU is at 100% on one Java pod. Walk me through finding the cause.
topic: jvm
kind: concept
difficulty: medium
tags: [troubleshooting, profiling, threads]
order: 50
spokenAnswer: >-
  First I check whether it's the application or the GC: GC logs or the GC time metric tell me quickly if the JVM is
  thrashing because the heap is nearly full. If it's application threads, I find the hottest threads with top dash H
  on the process, convert the thread id to hex, and match it against a thread dump from jcmd Thread.print, taking
  three dumps a few seconds apart to see which stacks stay hot. Better still, I use async-profiler or a JFR recording to
  get a flame graph with low overhead. Common causes are infinite loops, catastrophic regex backtracking, a hot lock
  being spun on, excessive logging or serialization, and retry storms. After the fix I add a regression test and a CPU
  alert, and I check if the deployment changed traffic patterns.
createdAt: 2026-12-13T00:00:00.000Z
---

```bash
# 1. GC or app?
jcmd <pid> GC.heap_info ; jstat -gcutil <pid> 1000 5

# 2. Hot threads
top -H -p <pid>                 # note TID with high %CPU
printf '%x\n' <tid>             # → nid=0x...
jcmd <pid> Thread.print > td1.txt   # repeat 3× ~5s apart, grep nid

# 3. Profile (low overhead, production-safe)
asprof -d 30 -e cpu -f /tmp/flame.html <pid>
jcmd <pid> JFR.start duration=60s filename=/tmp/rec.jfr
```

| Symptom in profile | Likely cause |
|---|---|
| `java.util.regex.Pattern$Loop` | catastrophic backtracking on user input |
| `HashMap.getNode` spinning (old JDK) | concurrent modification of HashMap |
| GC threads dominate | heap too small / leak / allocation storm |
| Jackson / logging frames | serializing huge objects, debug logging in prod |
| `Unsafe.park` + spin | lock contention; consider lock-free / sharding |

Mitigate first (scale out, roll back, rate-limit), diagnose second, then postmortem.
