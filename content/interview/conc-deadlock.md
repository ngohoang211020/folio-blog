---
title: What causes a deadlock, how do you detect it, and how do you prevent it?
topic: concurrency
kind: concept
difficulty: medium
tags: [deadlock, locks, livelock, database]
order: 40
spokenAnswer: >-
  A deadlock happens when a set of threads each hold a resource and wait for a resource held by another thread in the
  set, so nobody can ever make progress. Formally you need all four Coffman conditions: mutual exclusion, hold and wait,
  no preemption and a circular wait. The textbook production case is a money transfer where thread one locks account A
  then B, and thread two locks B then A. To detect it in the JVM I take a thread dump with jcmd Thread.print; the JVM
  itself prints "Found one Java-level deadlock" with the exact lock cycle, and ThreadMXBean.findDeadlockedThreads lets a
  health check report it. To prevent it I break one condition, usually circular wait: acquire locks in a global order,
  for example by account id. Where ordering is impossible I use tryLock with a timeout and back off with jitter. I keep
  critical sections small and never call foreign code, I/O or another service while holding a lock. Databases deadlock
  too; the engine kills one transaction, so the application must retry it idempotently and should update rows in a
  consistent primary-key order.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A deadlock is a **cycle in the wait-for graph**: T1 waits for something T2 holds, T2 waits for something T1 holds. Nothing in the JVM will break that cycle for you — intrinsic locks and `ReentrantLock.lock()` wait forever. Your job as a senior engineer is to (1) design so the cycle cannot form, (2) make it observable when it does, and (3) make the system recover (timeouts, retries, restart) rather than hang silently.

## The four Coffman conditions

A deadlock is only possible when **all four** hold at once. Prevention means removing at least one.

| Condition | Meaning | How to break it in Java |
|---|---|---|
| Mutual exclusion | Resource can be held by one thread only | Lock-free / immutable data, `ConcurrentHashMap`, CAS, single-writer designs |
| Hold and wait | Holding one lock while waiting for another | Acquire all locks up-front, or never nest locks |
| No preemption | You cannot forcibly take a lock away | `tryLock(timeout)` — the thread *voluntarily* releases what it holds and retries |
| Circular wait | T1→T2→…→T1 | **Global lock ordering** (cheapest and most common fix) |

In practice, circular wait is the one you break almost every time, because the other three are usually inherent to the problem.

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

### Fix 1 — global lock ordering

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

If you have no natural key, the *Java Concurrency in Practice* trick is to order by `System.identityHashCode` and use a **tie-breaking lock** for the rare collision. Nowadays, prefer giving the object a real id.

### Fix 2 — `tryLock` with timeout and back-off (breaks "no preemption")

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

Trade-off: more code, possible **livelock** (threads keep backing off and retrying in sync) — jitter fixes that — and you must handle the "gave up" path explicitly.

### Fix 3 — remove the shared lock altogether

Often the best fix is architectural:

- **Single writer**: route all mutations for an account to one partition/thread (Kafka partition by `accountId`, actor model). No locks, no deadlock.
- **Let the database do it**: `UPDATE account SET balance = balance - ? WHERE id = ? AND balance >= ?` inside one transaction, rows updated in id order.
- **Immutable snapshots + CAS** (`AtomicReference<State>`) for small in-memory state.

## Hidden deadlocks people miss

1. **Lock + callback**: you hold a lock and call a listener/observer/`Consumer` supplied by someone else. That code may take another lock in the opposite order. Rule: *never call alien methods while holding a lock* — copy the listener list, release, then notify.
2. **Thread-pool starvation deadlock**: a task running in a fixed pool of N threads submits a subtask to the *same* pool and blocks on `future.get()`. When N such tasks run, all threads wait for subtasks that can never be scheduled. No lock is involved and jstack reports no "deadlock" — just N threads parked in `FutureTask.get`. Fix: separate pools per stage, or compose asynchronously (`thenCompose`) instead of blocking.
3. **Class initialization deadlock**: two classes whose static initializers reference each other, initialized from two threads at once.
4. **`synchronized` + virtual threads (before JDK 24)**: a virtual thread blocking inside `synchronized` pinned its carrier; with enough pinned carriers, the virtual thread that would release the lock could not be scheduled. JEP 491 (JDK 24) removed most `synchronized` pinning.
5. **Connection-pool deadlock**: a request holds one JDBC connection and, in the same flow, asks the pool for a second one (e.g. `REQUIRES_NEW`). Under load every connection is held by a request waiting for a second one. Looks like Hikari "Connection is not available, request timed out".
6. **Distributed deadlock**: service A holds a Redis lock and calls B, which tries to take a lock A's caller holds. No JVM can see the cycle; only lock TTLs and request timeouts save you.

## Detection

### In a running JVM

```bash
jcmd <pid> Thread.print -l > dump.txt     # -l includes ownable synchronizers (ReentrantLock)
# or: jstack -l <pid>,  or kill -3 <pid> (prints to stdout)
```

The JVM runs cycle detection over monitors and `AbstractOwnableSynchronizer`s and prints:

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

Take **2–3 dumps a few seconds apart**: a real deadlock shows identical stacks every time; contention shows threads moving.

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

Caveat: `findDeadlockedThreads` walks all threads, so run it on demand or every few minutes, not on every liveness probe. And don't wire it to the Kubernetes **liveness** probe blindly: a restart destroys the evidence. Dump first, then restart.

### Symptoms in production

- Throughput of one code path drops to zero while CPU is **low** (livelock and busy-spin show **high** CPU instead).
- Request latency equals your timeout; the Tomcat worker pool fills up; the health endpoint may still be green.
- In JFR: `jdk.JavaMonitorEnter` / `jdk.ThreadPark` events with very long durations.

## Database deadlocks

Relational databases detect cycles themselves (PostgreSQL after `deadlock_timeout`, default 1s; InnoDB immediately via its wait-for graph) and **abort one victim transaction**:

- PostgreSQL: `ERROR: deadlock detected` (SQLState `40P01`)
- MySQL: `Deadlock found when trying to get lock; try restarting transaction` (error 1213)

What to do:

1. **Retry the whole transaction**, not one statement, with a small randomized back-off. In Spring, put the retry *outside* the `@Transactional` boundary (Spring Retry on an outer bean, or a `TransactionTemplate` loop) so each attempt is a new transaction.
2. Make the operation **idempotent** so a retry after an ambiguous failure is safe.
3. **Touch rows in a consistent order** (`ORDER BY id` before `SELECT … FOR UPDATE`, sort ids in batch updates).
4. Keep transactions short; no HTTP calls inside them.
5. Have the right **indexes**: in InnoDB an `UPDATE … WHERE unindexed_col = ?` locks far more rows (and gaps) than you expect, which multiplies deadlock chances.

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

A nightly settlement job and the online payment API both updated the `wallet` and `ledger` tables — the job in `ledger → wallet` order, the API in `wallet → ledger` order. Under normal load the overlap was rare; on a promotion day InnoDB reported dozens of deadlocks per minute and the API returned 500s because nobody retried error 1213. The fix had three parts: (1) both paths update `wallet` first, (2) a retry wrapper (`@Retryable(retryFor = DeadlockLoserDataAccessException.class, maxAttempts = 3, backoff = @Backoff(delay = 20, random = true))`) around the use case, (3) an alert on the frequency of "LATEST DETECTED DEADLOCK" in `SHOW ENGINE INNODB STATUS`. Deadlocks dropped to near zero and the rare remaining ones became invisible to users.

## Deadlock vs livelock vs starvation

| | Thread state | CPU | Progress |
|---|---|---|---|
| Deadlock | BLOCKED/WAITING forever | ~0 | none |
| Livelock | RUNNABLE, keep reacting to each other | high | none |
| Starvation | Some threads never get the lock (unfair lock, priority) | varies | others progress |

## Common follow-ups

- **"Does `ReentrantLock` prevent deadlocks?"** No. It gives you the *tools* (`tryLock`, `lockInterruptibly`, timeouts) that `synchronized` lacks.
- **"Can a single thread deadlock itself?"** With a non-reentrant primitive, yes: a `Semaphore(1)` acquired twice, or a `StampedLock` write lock taken twice. `synchronized` and `ReentrantLock` are reentrant.
- **"Why not one big global lock?"** It removes deadlocks but kills throughput. Sometimes that is the right call for a small, rarely contended section.
- **"How do you test for deadlocks?"** Stress tests with many threads hitting opposite orders, `jcstress` for low-level code, and assert `findDeadlockedThreads() == null` at the end. ErrorProne `@GuardedBy` helps document lock ordering.

## Pitfalls checklist

- Ordering by `hashCode()` (can collide) instead of a stable id.
- Forgetting `unlock()` in `finally` → looks like a deadlock but is a leaked lock.
- Blocking `future.get()` inside the same bounded pool.
- Holding a lock during I/O, synchronous logging or a remote call.
- Restarting the pod automatically before capturing a thread dump.
