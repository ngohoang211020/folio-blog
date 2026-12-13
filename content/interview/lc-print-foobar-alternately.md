---
title: "LeetCode 1115 — Print FooBar Alternately (concurrency)"
topic: coding
kind: coding
difficulty: medium
tags: [concurrency, semaphore, threads, wait-notify, condition, happens-before]
order: 110
leetcodeUrl: https://leetcode.com/problems/print-foobar-alternately/
complexity: O(n) · two semaphores
spokenAnswer: >-
  Two threads share one object. One loops n times calling foo, the other loops n times calling bar, and the combined
  output has to be foo bar foo bar, n pairs, no matter how the scheduler interleaves them. So this is really a turn
  taking problem, a baton passed back and forth. My go to solution is two semaphores. The foo semaphore starts with one
  permit, the bar semaphore with zero. The foo thread acquires foo, prints, then releases bar. The bar thread acquires
  bar, prints, then releases foo. Because exactly one permit is in circulation between them, strict alternation is
  guaranteed, and neither thread burns CPU while it waits. Semaphore release and acquire also give me a happens before
  edge, so anything written before the release is visible after the acquire. If the interviewer wants a lock based
  version, I'd use synchronized with a boolean flag, waiting in a while loop because of spurious wakeups, and notifyAll.
  Or a ReentrantLock with two conditions so I only wake the thread that can actually proceed. What I'd avoid is spinning
  on a volatile flag, which works but wastes a core, and using an if instead of a while around wait, which is a classic
  bug. Same skills apply in production when sequencing work between threads, though I'd usually reach for a higher level
  construct like a queue or CompletableFuture.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

This is a **baton-passing** problem: exactly one thread may print at a time, and the turn must alternate. Model the baton as a single permit shared by two `Semaphore`s (`foo` starts with 1, `bar` with 0). Each thread acquires its own semaphore, prints, and releases the other's. Alternatives: `synchronized` + `wait/notifyAll` with a `while` loop, `ReentrantLock` + two `Condition`s, or (worst) busy-spinning on a `volatile` flag. The interviewer is really testing happens-before, signaling, and spurious-wakeup awareness.

## Problem in my own words

A class `FooBar` is constructed with a count `n`. It has two methods: `foo(Runnable printFoo)` and `bar(Runnable printBar)`, each running a loop of `n` iterations that calls its runnable. Thread A calls `foo`, thread B calls `bar`, started in any order. Add synchronization so that the output is `"foobar"` repeated `n` times. You may not change the print calls themselves.

## Approaches compared

| Approach | Blocking? | Wakes only the right thread? | Complexity of code | Verdict |
|---|---|---|---|---|
| Busy-spin on `volatile boolean` | No, burns CPU | n/a | Tiny | Works, wasteful; acceptable only with `Thread.onSpinWait()` for very short waits |
| `synchronized` + `wait`/`notifyAll` | Yes | No (wakes all waiters) | Medium | Classic, must use `while` |
| `ReentrantLock` + 2 `Condition`s | Yes | Yes | Medium | Precise signaling |
| **Two `Semaphore`s** | Yes | Yes | Smallest | Cleanest answer |
| `SynchronousQueue` / `Exchanger` handoff | Yes | Yes | Medium | Elegant, less obvious |
| `CyclicBarrier` | Yes | Yes | Tricky | Overkill |

## Intuition

Picture a single token. Whoever holds it prints and then hands it to the other thread. Semaphores model this directly: a permit *is* the token, `acquire()` waits for it, `release()` hands it over. Starting `foo` with one permit encodes "foo goes first".

```mermaid
sequenceDiagram
    participant A as Thread A (foo)
    participant SF as fooSem
    participant SB as barSem
    participant B as Thread B (bar)
    Note over SF: permits = 1
    Note over SB: permits = 0
    B->>SB: acquire() blocks
    A->>SF: acquire() ok
    A->>A: print foo
    A->>SB: release()
    SB-->>B: wakes, permit taken
    A->>SF: acquire() blocks
    B->>B: print bar
    B->>SF: release()
    SF-->>A: wakes, permit taken
    A->>A: print foo
```

## Java solution: two semaphores

```java
import java.util.concurrent.Semaphore;

class FooBar {
    private final int n;
    // The "baton": exactly one permit circulates between these two semaphores.
    private final Semaphore fooTurn = new Semaphore(1); // foo goes first
    private final Semaphore barTurn = new Semaphore(0);

    public FooBar(int n) { this.n = n; }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            fooTurn.acquire();     // wait for my turn
            printFoo.run();
            barTurn.release();     // hand the baton to bar
        }
    }

    public void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            barTurn.acquire();
            printBar.run();
            fooTurn.release();
        }
    }
}
```

**Memory visibility:** the `java.util.concurrent` docs guarantee that actions before `release()` happen-before actions after a successful `acquire()` in another thread. So if `printFoo` wrote to shared state, `bar` sees it. That's the same guarantee `volatile` write/read or monitor exit/enter provides.

## Alternative: `synchronized` + `wait`/`notifyAll`

```java
class FooBarMonitor {
    private final int n;
    private boolean fooTurn = true;           // guarded by "this"

    FooBarMonitor(int n) { this.n = n; }

    public synchronized void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            while (!fooTurn) wait();          // WHILE: spurious wakeups + re-check after notify
            printFoo.run();
            fooTurn = false;
            notifyAll();                      // wake bar
        }
    }

    public synchronized void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            while (fooTurn) wait();
            printBar.run();
            fooTurn = true;
            notifyAll();
        }
    }
}
```

Holding the monitor across the whole loop is fine because `wait()` releases it. With only two threads `notify()` would also work, but `notifyAll()` is the safe default: `notify()` can wake the wrong waiter when more threads share the monitor, producing a lost wakeup.

## Alternative: `ReentrantLock` with two conditions

```java
import java.util.concurrent.locks.*;

class FooBarLock {
    private final int n;
    private final Lock lock = new ReentrantLock();
    private final Condition fooCanRun = lock.newCondition();
    private final Condition barCanRun = lock.newCondition();
    private boolean fooTurn = true;

    FooBarLock(int n) { this.n = n; }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            lock.lock();
            try {
                while (!fooTurn) fooCanRun.await();
                printFoo.run();
                fooTurn = false;
                barCanRun.signal();           // targeted wakeup
            } finally {
                lock.unlock();
            }
        }
    }

    public void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            lock.lock();
            try {
                while (fooTurn) barCanRun.await();
                printBar.run();
                fooTurn = true;
                fooCanRun.signal();
            } finally {
                lock.unlock();
            }
        }
    }
}
```

## Dry run (n = 2)

| Step | fooTurn permits | barTurn permits | Event | Output |
|---|---|---|---|---|
| 0 | 1 | 0 | B tries `barTurn.acquire()`, blocks | |
| 1 | 0 | 0 | A acquires fooTurn | |
| 2 | 0 | 1 | A prints, releases barTurn | foo |
| 3 | 0 | 0 | B acquires barTurn; A blocks on fooTurn | |
| 4 | 1 | 0 | B prints, releases fooTurn | foobar |
| 5 | 0 | 1 | A acquires, prints, releases barTurn | foobarfoo |
| 6 | 1 | 0 | B acquires, prints, releases fooTurn | foobarfoobar |

Both loops finish after 2 iterations. One leftover permit on `fooTurn` is harmless.

## Complexity

- **Time:** O(n) prints plus O(n) synchronization operations. Each handoff involves a context switch, typically single-digit microseconds, which dominates the actual print.
- **Space:** O(1).

## Edge cases and correctness checks

- **Thread start order:** bar may start first; it simply blocks. The initial permit placement, not start order, decides who goes first.
- **Interruption:** `acquire()` and `wait()` throw `InterruptedException`. The LeetCode signature propagates it; in real code, restore the interrupt flag or let it propagate, never swallow it.
- **Spurious wakeups:** permitted by the JLS for `wait()` and by the `Condition` contract, hence the `while` loops.
- **Exceptions inside the runnable:** with semaphores, if `printFoo` throws, the baton is never released and bar hangs forever. A `try/finally` around the release prevents a deadlock, at the cost of printing out of order. Decide which failure mode you prefer.

## Variants and follow-ups

| Problem | Primitive that fits |
|---|---|
| Print in Order (LC 1114) | Two `CountDownLatch(1)` or semaphores |
| Print Zero Even Odd (LC 1116) | Three semaphores |
| Building H2O (LC 1117) | Semaphores plus a `CyclicBarrier(3)` |
| Fizz Buzz Multithreaded (LC 1195) | Lock + condition per role, or semaphores |
| The Dining Philosophers (LC 1226) | Lock ordering or a semaphore limiting diners to 4 |

## Common follow-ups

- **"Why not just a volatile flag and a spin loop?"** It works and the volatile gives visibility, but each waiting thread burns a full core. With virtual threads (Java 21) spinning is even worse: a spinning virtual thread never yields its carrier.
- **"Would virtual threads change your answer?"** Semaphores and `ReentrantLock` park virtual threads cleanly. `synchronized` pinned the carrier thread before JDK 24 (JEP 491 removed most pinning), so on Java 21 I would prefer the `j.u.c` versions.
- **"How would you generalize to k threads in round-robin?"** An array of k semaphores, thread i acquires `sem[i]` and releases `sem[(i + 1) % k]`.
- **"What does happens-before mean here?"** It guarantees ordering and visibility: writes before `release()` are visible after `acquire()`, so no extra `volatile` is needed for state passed between turns.

## How to talk through it in the interview

1. Rephrase as turn-taking and say "single baton".
2. Write the semaphore version first; it's 10 lines.
3. Explain the initial permits and the happens-before guarantee.
4. Offer the monitor version and stress `while` vs `if`.
5. Mention interruption handling and what happens if the runnable throws.

## Pitfalls

- `if (!fooTurn) wait();` instead of `while`, broken by spurious or stale wakeups.
- Calling `wait()`/`notify()` without holding the monitor, which throws `IllegalMonitorStateException`.
- Starting both semaphores at 1, which lets two foos print before a bar.
- Releasing in a `finally` without thinking through what an exception does to the sequence.
- Busy-waiting with `Thread.sleep()` polling, which is slow and still racy without proper visibility.
