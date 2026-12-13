---
title: Explain the Java Memory Model, happens-before and volatile.
topic: concurrency
kind: concept
difficulty: hard
tags: [jmm, volatile, visibility, happens-before, safe-publication]
order: 10
spokenAnswer: >-
  The Java Memory Model is the contract that says when a write made by one thread is guaranteed to be visible to a read
  in another thread. Without it, CPUs with store buffers and caches, and the JIT compiler with reordering and register
  hoisting, are all allowed to make another thread see stale or half-initialized values. The JMM defines happens-before
  edges: program order inside a thread, unlocking a monitor before a later lock of the same monitor, a volatile write
  before a later read of the same variable, Thread.start, Thread.join, and the final-field freeze at the end of a
  constructor. If two conflicting accesses are not ordered by happens-before you have a data race and almost no
  guarantees. Volatile gives visibility and ordering: the JIT cannot cache it in a register, and writes before a
  volatile store become visible to anyone who reads that volatile. It does not give atomicity, so count++ on a volatile
  is still broken; for that I use AtomicLong or a lock. Typical correct uses are a stop flag, a published immutable
  config snapshot, and double-checked locking where the instance field must be volatile.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

The **Java Memory Model (JMM, JSR-133, JLS §17.4)** answers one question: *if thread A writes `x` and thread B reads `x`, which values may B see?* The answer is: B is only guaranteed to see A's write if there is a **happens-before** path from the write to the read. Locks, `volatile`, `final`, thread start/join and `java.util.concurrent` classes are the tools that create those paths. Everything else is a **data race**.

## Why we need a memory model at all

Three layers are allowed to "lie" to other threads:

```mermaid
flowchart LR
    SRC[Java source] -->|javac: almost no reordering| BC[Bytecode]
    BC -->|JIT C2: reorder, hoist into registers, eliminate loads| MC[Machine code]
    MC -->|CPU: out-of-order execution, store buffers| CACHE[Per-core caches]
    CACHE -->|cache coherence MESI| RAM[Main memory]
```

1. **JIT compiler** — may hoist a field read out of a loop, keep a value in a register, reorder independent stores.
2. **CPU** — writes sit in a per-core *store buffer* before reaching cache; x86 is relatively strong (TSO: only store→load reordering is visible), ARM/POWER (Graviton, Apple M-series) are weak and reorder much more. Code that "works on my laptop" can break on ARM in production.
3. **Caches** — coherent (MESI), but the store buffer and invalidation queues sit *in front* of coherence.

The JMM abstracts all of this: you don't reason about caches, you reason about happens-before.

## The classic visibility bug

```java
class Worker {
    private boolean running = true;          // NOT volatile

    void stop() { running = false; }         // called from another thread

    void loop() {
        while (running) {                    // C2 may compile this into: if (running) while(true) {}
            doWork();
        }
    }
}
```

After JIT compilation the read of `running` can be hoisted out of the loop, and the worker spins forever. Marking the field `volatile` forbids that optimization and guarantees the reader eventually sees `false`.

## Happens-before rules you must know

| Rule | Edge |
|---|---|
| Program order | Each action in a thread happens-before every later action **in that same thread** |
| Monitor lock | `unlock(m)` happens-before every subsequent `lock(m)` |
| Volatile | A write to volatile `v` happens-before every subsequent read of `v` |
| Thread start | `t.start()` happens-before any action in `t` |
| Thread join | Every action in `t` happens-before `t.join()` returns |
| Final fields | End of constructor "freezes" finals; a thread that sees the reference (not leaked during construction) sees the final fields initialized |
| Transitivity | A hb B and B hb C ⇒ A hb C |
| j.u.c | e.g. `queue.put(x)` hb `queue.take()` returning x; `future.complete(v)` hb `get()`; `latch.countDown()` hb `await()` returning |

**Transitivity is what makes "piggybacking" work** — the most important practical consequence:

```java
class Publisher {
    private Config config;            // plain field
    private volatile boolean ready;   // the "guard"

    void publish() {
        config = loadConfig();        // (1) plain write
        ready = true;                 // (2) volatile write — release
    }

    void consume() {
        if (ready) {                  // (3) volatile read — acquire
            use(config);              // (4) guaranteed to see (1)
        }
    }
}
```

(1) hb (2) by program order, (2) hb (3) by the volatile rule, (3) hb (4) by program order ⇒ (1) hb (4).

## What `volatile` does and does NOT give you

| Gives | Does NOT give |
|---|---|
| Visibility: reads see the latest write | Atomicity of compound actions (`v++`, check-then-act) |
| Ordering: acts as release (write) / acquire (read) fence | Mutual exclusion |
| Atomic read/write of `long`/`double` (non-volatile 64-bit writes may tear on 32-bit JVMs) | Visibility of *contents* of a mutable object after later mutations |

```java
private volatile long counter;
void inc() { counter++; }   // read-modify-write: two threads can both read 5 and write 6
```

Use `AtomicLong.incrementAndGet()` (CAS) or `LongAdder` (striped, for hot counters) instead.

**Volatile reference ≠ volatile contents.** `volatile List<String> list` makes the *reference* swap visible; `list.add(...)` by another thread afterwards is still a race. Publish **immutable** objects through volatile references (copy-on-write), or use concurrent collections.

### Under the hood (HotSpot, x86)

- Volatile **read**: a plain load; x86 TSO already orders it. The JIT just must not cache it.
- Volatile **write**: a store followed by a `lock addl $0,(%rsp)` (StoreLoad barrier) — this drains the store buffer and is the expensive part (tens of cycles).
- On ARMv8: `ldar` / `stlr` (load-acquire / store-release) instructions.

Modern Java exposes finer modes via `VarHandle`: `getOpaque`, `getAcquire`/`setRelease`, `getVolatile`/`setVolatile`. Release/acquire is enough for most publication patterns and cheaper than full volatile on weak hardware — but use them only in library-level code.

## Safe publication

An object is **safely published** if the reference and its state become visible together. Ways to do it:

1. Initialize from a **static initializer** (class init is guarded by a lock).
2. Store the reference in a **volatile** field or `AtomicReference`.
3. Store it in a **final** field of a properly constructed object.
4. Store it in a field guarded by a **lock**.
5. Put it into a **thread-safe collection** (`ConcurrentHashMap`, `BlockingQueue`).

Immutable objects with all-`final` fields are safe *even if published via a race* — that's the special final-field guarantee, and why `String` is safe to share.

### Double-checked locking — the canonical JMM interview code

```java
public final class Registry {
    private static volatile Registry instance;   // volatile is mandatory

    public static Registry get() {
        Registry r = instance;                   // one volatile read on the fast path
        if (r == null) {
            synchronized (Registry.class) {
                r = instance;
                if (r == null) {
                    instance = r = new Registry();
                }
            }
        }
        return r;
    }
}
```

Without `volatile`, `instance = new Registry()` can be reordered as *allocate → publish reference → run constructor*, so another thread may see a non-null reference to a half-constructed object. In practice, prefer the **holder idiom** or an enum — the JVM's class-init lock gives you laziness and safety for free:

```java
public final class Registry {
    private Registry() {}
    private static final class Holder { static final Registry INSTANCE = new Registry(); }
    public static Registry get() { return Holder.INSTANCE; }
}
```

## Production patterns

```java
// 1. Hot-reloadable config: readers never lock, writers swap an immutable snapshot
@Component
class RateLimitConfigHolder {
    private volatile RateLimits current = RateLimits.defaults();   // immutable record

    @EventListener(RefreshScopeRefreshedEvent.class)
    void reload() { current = RateLimits.load(); }                 // atomic reference swap

    RateLimits get() { return current; }
}

// 2. Graceful stop flag for a consumer loop
private volatile boolean running = true;
public void shutdown() { running = false; consumer.wakeup(); }
```

## Data race ≠ race condition

- **Data race**: two threads access the same variable, at least one writes, no happens-before ordering. A JMM-level bug.
- **Race condition**: the *correctness* depends on timing (check-then-act), even if every access is synchronized. A logic-level bug. `ConcurrentHashMap` has no data races, but `if (!map.containsKey(k)) map.put(k, v)` is still a race condition — use `putIfAbsent`/`computeIfAbsent`.

## Common follow-ups

- **"Is `synchronized` slower than `volatile`?"** Uncontended `synchronized` is cheap (a CAS on the object header), but it also gives mutual exclusion; use `volatile` when you need only visibility of a single variable.
- **"Does `final` guarantee immutability?"** It guarantees the *reference* can't change and the initialization is visible; the referenced object can still be mutable. And the guarantee breaks if `this` escapes during construction (e.g. registering a listener in the constructor).
- **"What is `Thread.onSpinWait()`?"** A hint (`PAUSE` on x86) for busy-wait loops on a volatile flag; it reduces power and pipeline flushes.
- **"How do you test JMM bugs?"** `jcstress` (OpenJDK harness) runs millions of iterations on many cores and reports forbidden outcomes. Unit tests almost never catch them.

## Pitfalls

- Believing x86 behaviour is the spec — then deploying on ARM (Graviton) and seeing new bugs.
- `volatile` counters, or `volatile` on a mutable collection reference expecting thread-safety.
- Letting `this` escape from a constructor (starting a thread, publishing to a static map).
- Using `Thread.sleep` "to let the other thread see it" — sleep creates no happens-before edge.
