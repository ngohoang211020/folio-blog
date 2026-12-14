---
title: What causes a deadlock, how do you detect it, and how do you prevent it?
topic: concurrency
kind: concept
difficulty: medium
tags: [deadlock, locks, livelock, database]
order: 40
spokenAnswer: >-
  A deadlock happens when a group of threads each hold a resource and wait for a resource that another thread in the
  group holds. So nobody can ever make progress. Formally, you need all four Coffman conditions. They are mutual
  exclusion, hold and wait, no preemption, and a circular wait. The classic production case is a money transfer. Thread
  one locks account A and then B. Thread two locks B and then A. To detect it in the JVM, I take a thread dump with jcmd
  Thread dot print. The JVM itself prints "Found one Java-level deadlock" with the exact lock cycle. And ThreadMXBean
  find deadlocked threads lets a health check report it. To prevent it, I break one condition, usually the circular
  wait. I take locks in a global order, for example by account id. When ordering is not possible, I use tryLock with a
  timeout and back off with jitter. I keep critical sections small. And I never call foreign code, do I/O, or call
  another service while I hold a lock. Databases deadlock too. The engine kills one transaction. So the application must
  retry it in an idempotent way, and it should update rows in a consistent primary key order.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A deadlock is a **cycle in the wait-for graph**. T1 waits for something T2 holds. T2 waits for something T1 holds. Nothing in the JVM will break that cycle for you. Intrinsic locks and `ReentrantLock.lock()` just wait forever. So as a senior engineer, your job has three parts. (1) Design so the cycle cannot form. (2) Make it visible when it does form. (3) Make the system recover (timeouts, retries, restart) instead of hanging silently.

## The four Coffman conditions

A deadlock can only happen when **all four** conditions are true at the same time. To prevent it, you remove at least one.

| Condition | Meaning | How to break it in Java |
|---|---|---|
| Mutual exclusion | Only one thread can hold the resource | Lock-free or immutable data, `ConcurrentHashMap`, CAS, single-writer designs |
| Hold and wait | You hold one lock while you wait for another | Take all locks up front, or never nest locks |
| No preemption | You cannot take a lock away by force | `tryLock(timeout)`: the thread *chooses* to release what it holds, then retries |
| Circular wait | T1→T2→…→T1 | **Global lock ordering** (the cheapest and most common fix) |

In practice, you break circular wait almost every time. The other three are usually part of the problem itself.

## The classic bug: transfers in opposite directions

```java
// BROKEN: transfer(a, b) and transfer(b, a) running concurrently can deadlock
void transfer(Account from, Account to, long amount) {
    synchronized (from) {
        synchronized (to) {
            from.debit(amount);
            to.credit(amount);
        }
    }
}
```

```mermaid
sequenceDiagram
    participant T1 as Thread 1: transfer(A,B)
    participant A as lock(A)
    participant B as lock(B)
    participant T2 as Thread 2: transfer(B,A)
    T1->>A: acquire ✔
    T2->>B: acquire ✔
    T1->>B: wait… (held by T2)
    T2->>A: wait… (held by T1)
    Note over T1,T2: Circular wait → both block forever
```

### Fix 1: global lock ordering

```java
void transfer(Account from, Account to, long amount) {
    // Order by a stable, unique key — never by identityHashCode alone (collisions!)
    Account first  = from.id() < to.id() ? from : to;
    Account second = first == from ? to : from;
    synchronized (first) {
        synchronized (second) {
            from.debit(amount);
            to.credit(amount);
        }
    }
}
```

What if you have no natural key? The *Java Concurrency in Practice* trick is to order by `System.identityHashCode`. Then you use a **tie-breaking lock** for the rare case where two hashes collide. Today, it's better to give the object a real id.

### Fix 2: `tryLock` with timeout and back-off (breaks "no preemption")

```java
boolean transfer(Account from, Account to, long amount, Duration budget) throws InterruptedException {
    long deadline = System.nanoTime() + budget.toNanos();
    while (System.nanoTime() < deadline) {
        if (from.lock().tryLock(10, TimeUnit.MILLISECONDS)) {
            try {
                if (to.lock().tryLock(10, TimeUnit.MILLISECONDS)) {
                    try {
                        from.debit(amount);
                        to.credit(amount);
                        return true;
                    } finally { to.lock().unlock(); }
                }
            } finally { from.lock().unlock(); }
        }
        // random jitter prevents livelock (both threads retrying in lockstep)
        Thread.sleep(ThreadLocalRandom.current().nextInt(1, 20));
    }
    return false; // caller decides: fail fast, retry later, alert
}
```

The trade-off: you write more code. You can also get a **livelock**, where threads keep backing off and retrying in sync. Jitter fixes that. And you must handle the "gave up" path yourself.

### Fix 3: remove the shared lock altogether

Often the best fix is in the architecture:

- **Single writer**: send all changes for one account to one partition or thread (a Kafka partition by `accountId`, or the actor model). No locks means no deadlock.
- **Let the database do it**: run `UPDATE account SET balance = balance - ? WHERE id = ? AND balance >= ?` inside one transaction, and update rows in id order.
- **Immutable snapshots + CAS** (`AtomicReference<State>`) work well for small in-memory state.

## Hidden deadlocks people miss

1. **Lock + callback**: you hold a lock and call a listener, observer, or `Consumer` that someone else wrote. That code may take another lock in the opposite order. The rule: *never call alien methods while you hold a lock*. Copy the listener list, release the lock, then notify.
2. **Thread-pool starvation deadlock**: a task runs in a fixed pool of N threads. It submits a subtask to the *same* pool and blocks on `future.get()`. When N such tasks run, every thread waits for a subtask that can never be scheduled. No lock is involved, and jstack reports no "deadlock". You just see N threads parked in `FutureTask.get`. Fix: use separate pools per stage, or compose the work asynchronously (`thenCompose`) instead of blocking.
3. **Class initialization deadlock**: two classes have static initializers that reference each other. Two threads start initializing them at the same time.
4. **`synchronized` + virtual threads (before JDK 24)**: a virtual thread that blocked inside `synchronized` pinned its carrier thread. With enough pinned carriers, the virtual thread that would release the lock could not get scheduled. JEP 491 (JDK 24) removed most `synchronized` pinning.
5. **Connection-pool deadlock**: a request holds one JDBC connection. In the same flow, it asks the pool for a second one (for example, `REQUIRES_NEW`). Under load, every connection is held by a request that waits for a second one. In Hikari, it looks like "Connection is not available, request timed out".
6. **Distributed deadlock**: service A holds a Redis lock and calls B. B tries to take a lock that A's caller holds. No JVM can see this cycle. Only lock TTLs and request timeouts save you.

## Detection

### In a running JVM

```bash
jcmd <pid> Thread.print -l > dump.txt     # -l includes ownable synchronizers (ReentrantLock)
# or: jstack -l <pid>,  or kill -3 <pid> (prints to stdout)
```

The JVM looks for cycles across monitors and `AbstractOwnableSynchronizer`s. Then it prints:

```text
Found one Java-level deadlock:
=============================
"transfer-2":
  waiting to lock monitor 0x00007f... (object 0x0000000712, a com.bank.Account),
  which is held by "transfer-1"
"transfer-1":
  waiting to lock monitor 0x00007f... (object 0x0000000718, a com.bank.Account),
  which is held by "transfer-2"
```

Take **2 to 3 dumps, a few seconds apart**. A real deadlock shows the same stacks every time. Plain contention shows threads moving.

### Programmatically (health check / alert)

```java
@Component
class DeadlockHealthIndicator implements HealthIndicator {
    private final ThreadMXBean mx = ManagementFactory.getThreadMXBean();

    @Override
    public Health health() {
        long[] ids = mx.findDeadlockedThreads(); // monitors + j.u.c locks
        if (ids == null) return Health.up().build();
        var details = Arrays.stream(mx.getThreadInfo(ids, true, true))
                .map(ti -> ti.getThreadName() + " blocked on " + ti.getLockName()
                        + " owned by " + ti.getLockOwnerName())
                .toList();
        return Health.down().withDetail("deadlocks", details).build();
    }
}
```

A caveat: `findDeadlockedThreads` walks through all threads. So run it on demand or every few minutes, not on every liveness probe. Also, don't connect it blindly to the Kubernetes **liveness** probe. A restart destroys the evidence. Take a dump first, then restart.

### Symptoms in production

- Throughput of one code path drops to zero while CPU stays **low**. (Livelock and busy-spin show **high** CPU instead.)
- Request latency equals your timeout. The Tomcat worker pool fills up. The health endpoint may still be green.
- In JFR, you see `jdk.JavaMonitorEnter` or `jdk.ThreadPark` events with very long durations.

## Database deadlocks

Relational databases find cycles on their own. PostgreSQL checks after `deadlock_timeout` (default 1s). InnoDB checks right away with its wait-for graph. Then the database **aborts one victim transaction**:

- PostgreSQL: `ERROR: deadlock detected` (SQLState `40P01`)
- MySQL: `Deadlock found when trying to get lock; try restarting transaction` (error 1213)

What to do:

1. **Retry the whole transaction**, not just one statement, with a small random back-off. In Spring, put the retry *outside* the `@Transactional` boundary (Spring Retry on an outer bean, or a `TransactionTemplate` loop). That way, each attempt is a new transaction.
2. Make the operation **idempotent**, so a retry after an unclear failure is safe.
3. **Touch rows in a consistent order** (`ORDER BY id` before `SELECT … FOR UPDATE`, and sort ids in batch updates).
4. Keep transactions short. Make no HTTP calls inside them.
5. Have the right **indexes**. In InnoDB, an `UPDATE … WHERE unindexed_col = ?` locks far more rows (and gaps) than you expect. That multiplies the chance of a deadlock.

```java
// Sort before locking so concurrent batch jobs agree on the order
List<Long> ids = request.accountIds().stream().sorted().toList();
List<Account> accounts = em.createQuery(
        "select a from Account a where a.id in :ids order by a.id", Account.class)
    .setParameter("ids", ids)
    .setLockMode(LockModeType.PESSIMISTIC_WRITE)
    .getResultList();
```

## Production story (typical)

A nightly settlement job and the online payment API both updated the `wallet` and `ledger` tables. The job used `ledger → wallet` order. The API used `wallet → ledger` order. Under normal load, the overlap was rare. But on a promotion day, InnoDB reported dozens of deadlocks per minute. The API returned 500s, because nobody retried error 1213. The fix had three parts. (1) Both paths now update `wallet` first. (2) A retry wrapper (`@Retryable(retryFor = DeadlockLoserDataAccessException.class, maxAttempts = 3, backoff = @Backoff(delay = 20, random = true))`) went around the use case. (3) An alert fired on how often "LATEST DETECTED DEADLOCK" showed up in `SHOW ENGINE INNODB STATUS`. Deadlocks dropped to near zero. Users never saw the rare ones that were left.

## Deadlock vs livelock vs starvation

| | Thread state | CPU | Progress |
|---|---|---|---|
| Deadlock | BLOCKED/WAITING forever | ~0 | none |
| Livelock | RUNNABLE, threads keep reacting to each other | high | none |
| Starvation | Some threads never get the lock (unfair lock, priority) | varies | others make progress |

## Common follow-ups

- **"Does `ReentrantLock` prevent deadlocks?"** No. It gives you the *tools* that `synchronized` lacks: `tryLock`, `lockInterruptibly`, and timeouts.
- **"Can a single thread deadlock itself?"** Yes, with a non-reentrant primitive. For example, a `Semaphore(1)` acquired twice, or a `StampedLock` write lock taken twice. `synchronized` and `ReentrantLock` are reentrant, so they are safe here.
- **"Why not one big global lock?"** It removes deadlocks, but it kills throughput. Sometimes that is the right call for a small section with little contention.
- **"How do you test for deadlocks?"** Run stress tests with many threads locking in opposite orders. Use `jcstress` for low-level code. At the end, assert `findDeadlockedThreads() == null`. ErrorProne `@GuardedBy` helps you document lock ordering.

## Pitfalls checklist

- Ordering by `hashCode()` (it can collide) instead of a stable id.
- Forgetting `unlock()` in `finally`. It looks like a deadlock, but it is really a leaked lock.
- Blocking on `future.get()` inside the same bounded pool.
- Holding a lock during I/O, synchronous logging, or a remote call.
- Restarting the pod automatically before you capture a thread dump.
