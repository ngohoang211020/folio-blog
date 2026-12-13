---
title: CPU is at 100% on one Java pod. Walk me through finding the cause.
topic: jvm
kind: concept
difficulty: medium
tags: [troubleshooting, profiling, threads, async-profiler, jfr, thread-dump, production]
order: 50
spokenAnswer: >-
  First I limit the blast radius. If only one pod is hot I take it out of the load balancer rather than killing it,
  because I want to keep the evidence, and if many pods are hot after a deploy I roll back first and debug second.
  Then I split the problem in two: is the CPU going to garbage collection or to application threads? GC logs or the
  GC pause and GC CPU metrics answer that in a minute. If the old generation is almost full and the JVM runs
  back-to-back collections, it is really a memory problem disguised as a CPU problem. If it is application threads, I
  find the hottest native threads with top dash H on the Java process, convert the thread id to hex, and match it to
  the nid field in a thread dump from jcmd Thread.print. I take three dumps a few seconds apart, because a stack that
  stays on the same frames across all three is the real hotspot. Better still, I run async-profiler for thirty seconds
  or start a JFR recording and look at a flame graph, which shows exactly where CPU time goes with very low overhead.
  The usual suspects are tight or infinite loops, catastrophic regex backtracking on user input, spinning on contended
  locks, heavy JSON serialization or logging, and retry storms. After fixing it I add a regression test, an alert on
  CPU and GC time, and I check whether a traffic pattern change triggered it.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Treat it like an incident: **mitigate, preserve evidence, classify, locate, fix, prevent**. The key fork is **GC vs application** CPU. For application CPU, **map OS threads to Java stacks** (top -H + thread dump) for a quick answer, and use a **sampling profiler** (async-profiler, JFR) for a reliable one. Most production CPU spikes come from a short list of causes, and knowing that list is what makes you fast.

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

Also check the **container**: with a CPU limit, the pod may be **throttled** (CFS quota) rather than truly saturated. `container_cpu_cfs_throttled_periods_total` rising means the limit is too low for bursts such as JIT compilation or GC, which looks like "100% CPU" but behaves like latency spikes.

## Step 1: GC or application?

```bash
jstat -gcutil <pid> 1000 10          # columns O (old %), FGC (full GC count), GCT (total GC time)
jcmd <pid> GC.heap_info
tail -f /logs/gc.log                  # back-to-back "Pause Full" or very frequent "Pause Young"
```

If old gen sits at 95%+ and full GCs run continuously, GC threads (`G1 Conc#`, `GC Thread#`) will top the CPU. The fix is on the memory side (leak analysis or heap sizing), not in hot code.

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

The `cpu=` field (JDK 11+) in the thread dump gives cumulative CPU per thread, so diffing two dumps shows which threads burned CPU in between, even without `top -H`. Since JDK 21, `jcmd <pid> Thread.dump_to_file -format=json` also covers virtual threads.

## Step 3: profile properly

Thread dumps are snapshots at safepoints, which biases them. A sampling profiler is more accurate.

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
| `top -H` + thread dump | near zero | always available, fast first answer | snapshots, safepoint bias |
| async-profiler | low | accurate CPU/alloc/lock/wall flame graphs, native frames | needs the binary and perf events permission in containers |
| JFR + JMC | low (~1%) | built into the JDK, continuous recording possible, rich events | UI-heavy analysis |
| APM continuous profiler (Pyroscope, Datadog, etc.) | low | history: compare before/after deploy | needs agent and infrastructure |

**Reading a flame graph**: the x-axis is the share of samples (not time order), the y-axis is stack depth. Look for **wide plateaus** at the top: that is where CPU is actually spent. A wide `Pattern$Loop` tower or a wide `ObjectMapper.writeValue` block names the culprit.

## Common causes and what they look like

| Symptom in profile / dump | Likely cause | Fix |
|---|---|---|
| `java.util.regex.Pattern$Loop`, `$Branch` deep stacks | catastrophic backtracking, e.g. `(a+)+$` on long input | rewrite regex (possessive/atomic groups), cap input length, timeouts |
| Same frames in a loop across all dumps | infinite loop (bad termination, concurrent `HashMap` mutation on old JDKs) | fix logic, use concurrent structures |
| `ObjectMapper`, `toString`, logging frames | serializing huge objects, debug logging in prod, string building in logs | log less, parameterized logging, DTO projections |
| `Unsafe.park` + `LockSupport` heavy, or `ObjectMonitor` spin | lock contention with spinning | shorten critical sections, sharding, lock-free structures |
| HTTP client / retry frames everywhere | retry storm against a failing dependency | exponential backoff with jitter, circuit breaker, retry budgets |
| `Thread.onSpinWait`, polling loops | busy-wait polling | blocking queues, scheduled polling |
| GC threads dominate | allocation storm or leak | allocation profiling, heap analysis |
| C2 `CompilerThread` dominate after deploy | JIT warm-up | warm-up, more CPU at start, CDS/AOT cache |
| `Collections.sort`, nested loops on large lists | O(n²) algorithm hit by bigger data | right data structure, pagination |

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

A single 40-character malicious input against the broken pattern can burn seconds of CPU; a few concurrent requests take down a pod. This is ReDoS, and it is a security issue as well as a performance one.

## Production story

On a Monday morning one of eight pods of a signup service hit 100% CPU and its latency exploded while the other pods were fine. We removed it from the Service by changing a label, so Kubernetes kept it alive but stopped routing to it. GC was normal. `top -H` showed four Tomcat threads at ~100% each; three dumps showed them all in `Pattern$Loop` under `EmailValidator`. The access log showed a bot submitting a long string of letters without an `@` repeatedly, and the load balancer's sticky sessions sent all of them to this one pod. The regex had a nested quantifier. Mitigation: rate limit at the gateway. Fix: possessive pattern plus a length check, a unit test with the malicious input and a timeout assertion, and a CPU-per-pod alert that compares against the fleet median, not just an absolute threshold.

## Mitigation menu while you investigate

- Roll back if correlated with a deploy.
- Scale out (if the cause is load, not a poison request).
- Rate-limit or block the offending client/input at the gateway.
- Feature-flag off the hot code path.
- Isolate the pod (relabel) instead of deleting it, to keep evidence.

## Common follow-ups

- **"How do you get thread dumps in Kubernetes?"** `kubectl exec <pod> -- jcmd 1 Thread.print`, or `kubectl debug` with an ephemeral JDK container sharing the process namespace when the image is a slim JRE without `jcmd`.
- **"Why three dumps?"** One snapshot can catch a thread at any random moment. The same stack across several dumps means it is really stuck or looping there.
- **"High CPU but low throughput?"** Spinning, contention, GC thrashing or CPU throttling; high CPU and high throughput may simply be load.
- **"Is it safe to profile in production?"** async-profiler and JFR are designed for it; overhead is typically a few percent. Avoid instrumenting profilers (they add per-method overhead).
- **"Virtual threads and CPU?"** CPU-bound work on virtual threads still uses carrier threads; pinning or CPU-heavy tasks can monopolize carriers. Thread dumps need the JSON format to show them.

## Pitfalls

- Restarting the pod first and losing all evidence.
- Looking only at the average CPU across pods; one hot pod hides in the mean.
- Taking a single thread dump and trusting it.
- Forgetting CPU throttling in containers.
- Blaming GC without checking GC logs, or blaming code when GC is thrashing.
- Fixing without a regression test that reproduces the bad input.
