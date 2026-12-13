---
title: "LeetCode 1115 — Print FooBar Alternately (concurrency)"
topic: coding
kind: coding
difficulty: medium
tags: [concurrency, semaphore, threads]
order: 110
leetcodeUrl: https://leetcode.com/problems/print-foobar-alternately/
complexity: O(n) · two semaphores
spokenAnswer: >-
  Two threads call foo and bar, and the output must alternate foo bar n times. The cleanest solution uses two semaphores:
  the foo semaphore starts with one permit and bar with zero. The foo thread acquires foo, prints, then releases bar. The
  bar thread acquires bar, prints, then releases foo. That forces strict alternation with no busy waiting. Alternatives are
  a lock with two conditions or synchronized with wait and notifyAll in a while loop, to protect against spurious wakeups.
  It's a small problem but shows that I understand happens-before, signaling, and why I'd use java util concurrent tools
  instead of hand-rolled volatile spinning.
createdAt: 2026-12-13T00:00:00.000Z
---

## Problem
Class `FooBar` has methods `foo(Runnable printFoo)` and `bar(Runnable printBar)`, each looping `n` times. Thread A calls `foo`, thread B calls `bar`. Ensure the output is `foobar` repeated `n` times.

```java
class FooBar {
    private final int n;
    private final Semaphore fooTurn = new Semaphore(1);
    private final Semaphore barTurn = new Semaphore(0);

    public FooBar(int n) { this.n = n; }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            fooTurn.acquire();
            printFoo.run();
            barTurn.release();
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

## Alternative: wait/notify
```java
private boolean fooTurn = true;
public synchronized void foo(Runnable p) throws InterruptedException {
    for (int i = 0; i < n; i++) {
        while (!fooTurn) wait();         // while, not if: spurious wakeups
        p.run(); fooTurn = false; notifyAll();
    }
}
```

**Related:** Print in Order (1114 — `CountDownLatch`), H2O (1117), Dining Philosophers (1226).
