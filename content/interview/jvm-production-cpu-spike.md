---
title: CPU is at 100% on one Java pod. Walk me through finding the cause.
topic: jvm
kind: concept
difficulty: medium
tags: [troubleshooting, profiling, threads, async-profiler, jfr, thread-dump, production]
order: 50
spokenAnswer: >-
  First I limit the blast radius. If only one pod is hot, I take it out of the load balancer instead of killing it,
  because I want to keep the evidence. If many pods are hot after a deploy, I roll back first and debug second. Then I
  split the problem in two. Is the CPU going to garbage collection, or to application threads? GC logs, or the GC pause
  and GC CPU metrics, answer that in a minute. If the old generation is almost full and the JVM runs collections back
  to back, it is really a memory problem that looks like a CPU problem. If it is application threads, I find the
  hottest native threads with top dash H on the Java process. I convert the thread id to hex and match it to the nid
  field in a thread dump from jcmd Thread dot print. I take three dumps a few seconds apart. A stack that stays on the
  same frames in all three is the real hotspot. Even better, I run async-profiler for thirty seconds or start a JFR
  recording, and I look at a flame graph. It shows exactly where CPU time goes, with very low overhead. The usual
  causes are tight or infinite loops, catastrophic regex backtracking on user input, spinning on contended locks, heavy
  JSON serialization or logging, and retry storms. After the fix, I add a regression test and an alert on CPU and GC
  time. I also check whether a change in the traffic pattern triggered it.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Treat it like an incident: **mitigate, preserve evidence, classify, locate, fix, prevent**. The key fork is **GC vs application** CPU. For application CPU, **map OS threads to Java stacks** (top -H + thread dump) for a quick answer. Then use a **sampling profiler** (async-profiler, JFR) for a reliable one. Most production CPU spikes come from a short list of causes. If you know that list, you will be fast.

## The decision tree

```mermaid
flowchart TD
    A[Pod at 100% CPU] --> B{"One pod or all pods?"}
    B -- "all, after deploy" --> R[Roll back, then debug]
    B -- one --> D["Remove from LB, keep it alive"]
    R --> E
    D --> E{"GC threads or app threads?"}
    E -- GC --> G["Heap pressure: leak, undersized heap, allocation storm, see heap analysis"]
    E -- app --> H["top -H to find hot TIDs"]
    H --> I["Thread dumps x3, match nid"]
    I --> J["async-profiler / JFR flame graph"]
    J --> K{Pattern?}
    K --> K1[Loop / algorithmic blowup]
    K --> K2[Regex backtracking]
    K --> K3[Lock spinning / contention]
    K --> K4["Serialization / logging"]
    K --> K5[Retry storm / busy polling]
```

Also check the **container**. With a CPU limit, the pod may be **throttled** (CFS quota) and not truly saturated. If `container_cpu_cfs_throttled_periods_total` is rising, the limit is too low for bursts like JIT compilation or GC. It looks like "100% CPU", but it behaves like latency spikes.

## Step 1: GC or application?

```bash
jstat -gcutil <pid> 1000 10          # columns O (old %), FGC (full GC count), GCT (total GC time)
jcmd <pid> GC.heap_info
tail -f /logs/gc.log                  # back-to-back "Pause Full" or very frequent "Pause Young"
```

Say old gen sits at 95%+ and full GCs run all the time. Then GC threads (`G1 Conc#`, `GC Thread#`) will be at the top of the CPU list. The fix is on the memory side (leak analysis or heap sizing), not in hot code.

## Step 2: hot threads to Java stacks

```bash
# Inside the container (or via kubectl debug with a JDK image sharing the process namespace)
top -H -b -n 1 -p <pid> | head -20         # per-thread CPU; note the TID (e.g. 4127)
printf 'nid=0x%x\n' 4127                   # -> nid=0x101f

for i in 1 2 3; do jcmd <pid> Thread.print -l > /tmp/td-$i.txt; sleep 5; done
grep -A 30 'nid=0x101f' /tmp/td-*.txt
```

```text
"http-nio-8080-exec-17" #63 daemon prio=5 os_prio=0 cpu=48213.55ms elapsed=612.3s tid=0x... nid=0x101f runnable
   java.lang.Thread.State: RUNNABLE
	at java.util.regex.Pattern$Loop.match(Pattern.java:...)
	at java.util.regex.Pattern$GroupTail.match(Pattern.java:...)
	at java.util.regex.Pattern$Loop.match(Pattern.java:...)
	...
	at com.acme.signup.EmailValidator.isValid(EmailValidator.java:21)
```

The `cpu=` field (JDK 11+) in the thread dump gives the total CPU used by each thread. So if you diff two dumps, you see which threads burned CPU in between, even without `top -H`. Since JDK 21, `jcmd <pid> Thread.dump_to_file -format=json` also covers virtual threads.

## Step 3: profile properly

Thread dumps are snapshots taken at safepoints, and that biases them. A sampling profiler is more accurate.

```bash
# async-profiler 3.x: CPU flame graph for 30 s, no safepoint bias, includes native and kernel frames
asprof -d 30 -e cpu -f /tmp/cpu.html <pid>
# wall-clock mode to see what threads wait on, allocation mode for GC pressure
asprof -d 30 -e wall -t -f /tmp/wall.html <pid>
asprof -d 30 -e alloc -f /tmp/alloc.html <pid>

# JFR: built in, ~1-2% overhead with the default profile
jcmd <pid> JFR.start name=cpu settings=profile duration=60s filename=/tmp/cpu.jfr
# open in JDK Mission Control: Method Profiling, Hot Methods, Lock Instances, GC
```

| Tool | Overhead | Strength | Limitation |
|---|---|---|---|
| `top -H` + thread dump | near zero | always there, fast first answer | snapshots, safepoint bias |
| async-profiler | low | accurate CPU/alloc/lock/wall flame graphs, native frames | needs the binary and perf events permission in containers |
| JFR + JMC | low (~1%) | built into the JDK, can record all the time, rich events | analysis is heavy on the UI |
| APM continuous profiler (Pyroscope, Datadog, etc.) | low | history: compare before and after a deploy | needs an agent and infrastructure |

**Reading a flame graph**: the x-axis is the share of samples (not time order). The y-axis is stack depth. Look for **wide plateaus** at the top. That is where the CPU really goes. A wide `Pattern$Loop` tower or a wide `ObjectMapper.writeValue` block names the culprit.

## Common causes and what they look like

| Symptom in profile / dump | Likely cause | Fix |
|---|---|---|
| Deep `java.util.regex.Pattern$Loop`, `$Branch` stacks | catastrophic backtracking, e.g. `(a+)+$` on long input | rewrite the regex (possessive/atomic groups), cap input length, timeouts |
| The same frames in a loop across all dumps | infinite loop (bad exit condition, concurrent `HashMap` changes on old JDKs) | fix the logic, use concurrent structures |
| `ObjectMapper`, `toString`, logging frames | serializing huge objects, debug logging in prod, building strings for logs | log less, parameterized logging, DTO projections |
| Lots of `Unsafe.park` + `LockSupport`, or `ObjectMonitor` spin | lock contention with spinning | shorter critical sections, sharding, lock-free structures |
| HTTP client / retry frames everywhere | retry storm against a failing dependency | exponential backoff with jitter, circuit breaker, retry budgets |
| `Thread.onSpinWait`, polling loops | busy-wait polling | blocking queues, scheduled polling |
| GC threads dominate | allocation storm or leak | allocation profiling, heap analysis |
| C2 `CompilerThread` dominates after a deploy | JIT warm-up | warm-up, more CPU at start, CDS/AOT cache |
| `Collections.sort`, nested loops on large lists | an O(n²) algorithm hit by bigger data | the right data structure, pagination |

### Example: catastrophic regex

```java
// BROKEN: nested quantifiers backtrack exponentially on inputs like "aaaa...aaaa!"
private static final Pattern EMAIL = Pattern.compile("^([a-zA-Z0-9]+)*@example\\.com$");

// FIXED: no nested quantifier, length check first
private static final Pattern EMAIL_SAFE = Pattern.compile("^[a-zA-Z0-9]++@example\\.com$"); // possessive

boolean isValid(String input) {
    if (input == null || input.length() > 254) return false;   // bound the work per request
    return EMAIL_SAFE.matcher(input).matches();
}
```

One malicious 40-character input against the broken pattern can burn seconds of CPU. A few requests at the same time can take down a pod. This is called ReDoS. It is a security issue as well as a performance one.

## Production story

On a Monday morning, one of eight pods of a signup service hit 100% CPU. Its latency exploded, while the other pods were fine. We removed it from the Service by changing a label. So Kubernetes kept it alive but stopped sending traffic to it. GC was normal. `top -H` showed four Tomcat threads at ~100% each. Three dumps showed all of them in `Pattern$Loop` under `EmailValidator`. The access log showed a bot sending a long string of letters with no `@`, again and again. The load balancer's sticky sessions sent all of those requests to this one pod. The regex had a nested quantifier. Mitigation: a rate limit at the gateway. The fix had three parts. We used a possessive pattern plus a length check. We added a unit test with the malicious input and a timeout assertion. And we added a CPU-per-pod alert that compares each pod to the fleet median, not just to a fixed threshold.

## Mitigation menu while you investigate

- Roll back if the spike lines up with a deploy.
- Scale out (if the cause is load, not a poison request).
- Rate-limit or block the bad client or input at the gateway.
- Turn off the hot code path with a feature flag.
- Isolate the pod (relabel it) instead of deleting it, so you keep the evidence.

## Common follow-ups

- **"How do you get thread dumps in Kubernetes?"** Use `kubectl exec <pod> -- jcmd 1 Thread.print`. If the image is a slim JRE without `jcmd`, use `kubectl debug` with an ephemeral JDK container that shares the process namespace.
- **"Why three dumps?"** One snapshot can catch a thread at any random moment. If you see the same stack in several dumps, the thread is really stuck or looping there.
- **"High CPU but low throughput?"** That points to spinning, contention, GC thrashing, or CPU throttling. High CPU with high throughput may simply be load.
- **"Is it safe to profile in production?"** Yes. async-profiler and JFR are built for it, and the overhead is usually a few percent. Avoid instrumenting profilers, because they add overhead to every method.
- **"Virtual threads and CPU?"** CPU-bound work on virtual threads still uses carrier threads. Pinning or CPU-heavy tasks can take over the carriers. To see virtual threads in a dump, you need the JSON format.

## Pitfalls

- Restarting the pod first and losing all the evidence.
- Looking only at the average CPU across pods. One hot pod hides in the mean.
- Taking a single thread dump and trusting it.
- Forgetting about CPU throttling in containers.
- Blaming GC without checking the GC logs, or blaming code when GC is thrashing.
- Fixing it without a regression test that replays the bad input.
