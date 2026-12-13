-- Auto-generated Interview Prep seed (idempotent)

INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-disagreement', 'Describe a time you disagreed with a technical decision. What did you do?', 'behavioral', 'concept', 'medium', '["star","conflict","influence"]', 'Our architect proposed splitting a module into five microservices for the next quarter. I thought it was premature: the team was six people, we lacked tracing, and most features touched all five areas. Instead of arguing in the meeting, I wrote a short design doc comparing the options, with data: how many features in the last quarter crossed module boundaries, our deployment frequency, and the operational cost. I proposed a modular monolith with enforced boundaries first, and extracting the one module that actually needed independent scaling. We discussed it openly, the architect agreed with a compromise, and we extracted one service. Six months later that service scaled independently during peak, and the rest stayed easy to change. The lesson for me: disagree with data, offer an alternative, and commit once a decision is made.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Key behaviors to show
- **Assume good intent**; understand the other side''s goals first.
- Disagree with **data and trade-offs**, not opinions (design doc, ADR, prototype, benchmark).
- Offer an **alternative**, not just criticism.
- **Disagree and commit** once a decision is made — and help it succeed.
- Reflect on what you learned.

## Red flags to avoid
"I was right and they were wrong" · escalating to management first · going around the decision.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-mentoring', 'How do you mentor junior engineers and raise the bar of a team?', 'behavioral', 'concept', 'easy', '["leadership","mentoring","code-review"]', 'I adapt to the person: I start by understanding their goals and gaps, then give them stretch tasks with a safety net rather than easy tickets. In code reviews I explain the why, separate must-fix from nits, and sometimes pair instead of writing long comments. For example, I mentored a junior engineer who struggled with concurrency bugs; we paired on a real incident, then she wrote a short internal guide on our thread pool setup, and three months later she owned the async processing module. At team level I raise the bar with lightweight practices: design docs for bigger changes, architecture decision records, a definition of done that includes metrics and alerts, and blameless postmortems. I measure success by the team needing me less.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Concrete practices
- 1:1s with goals; stretch assignments with clear support.
- Code review: explain *why*, label comments (`nit:`, `must:`), approve with suggestions; pair on complex PRs.
- Design docs / ADRs for non-trivial changes → teaches trade-off thinking.
- Rotate on-call with shadowing; postmortems as learning.
- Internal tech talks, "lunch & learn", documentation ownership.

## Prepare one story
Person + starting point → what you did → measurable growth (they own a module, lead a feature, got promoted).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-production-incident', 'Tell me about a major production incident you handled.', 'behavioral', 'concept', 'medium', '["star","incident","ownership"]', 'Situation: during a flash sale, our checkout error rate jumped to thirty percent. Task: I was the on-call lead and had to restore service and find the root cause. Action: I first mitigated, not debugged: we saw the database connection pool was exhausted, so I scaled the service down a bit to cut connections, turned on a feature flag to disable a non-critical recommendation call, and the error rate dropped within ten minutes. Then I found the root cause: a new release called the payment provider inside a database transaction, so slow provider responses held connections. Result: we moved the call outside the transaction, added a pool saturation alert and a lint rule, and I ran a blameless postmortem. We had no repeat during the next two sales events.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## STAR template
- **S**ituation — context, impact (users, revenue, error rate).
- **T**ask — your responsibility.
- **A**ction — what *you* did: mitigate → communicate → diagnose → fix.
- **R**esult — numbers + what changed afterwards (alerts, tests, process).

## What interviewers look for
- **Mitigation before root cause** (rollback, feature flag, scale, rate-limit).
- Clear communication (status updates, incident commander role).
- Data-driven diagnosis (metrics, traces, logs).
- **Blameless postmortem** and systemic follow-ups, not "I worked harder".

> [!NOTE]
> Prepare 2 stories: one technical (performance/outage) and one involving coordination across teams.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-tell-me-about-yourself', 'Tell me about yourself (Senior Backend Engineer version).', 'behavioral', 'concept', 'easy', '["intro","storytelling"]', 'I''m a backend engineer with about X years of experience, mostly in Java and Spring Boot, building high-traffic services in domains like e-commerce and payments. In my current role I own the order and checkout services, which handle around N thousand requests per second at peak. Recently I led the migration of our checkout from a monolith to event-driven services with Kafka and the outbox pattern, which cut p99 latency by forty percent and removed our biggest source of incidents. Beyond coding, I do design reviews, mentor two mid-level engineers, and drive our on-call and reliability practices. I''m looking for a role where I can work on larger-scale distributed systems and have more influence on architecture, which is why this position interested me.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '> [!TIP]
> Replace the placeholders (X years, N rps, %) with **your own real numbers**. Keep it to 60–90 seconds.

## Structure: Present → Past highlight → Future
1. **Present**: role, stack, domain, scope (traffic, team size).
2. **Highlight**: one impactful project with a measurable result.
3. **Beyond code**: mentoring, design reviews, on-call, process improvements.
4. **Why this role**: connect to the company''s problems.

## Avoid
- Reciting the CV chronologically.
- Listing technologies without impact.
- Negativity about current employer.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-completablefuture', 'How do you compose async calls with CompletableFuture and handle timeouts and errors?', 'concurrency', 'concept', 'medium', '["completablefuture","async"]', 'CompletableFuture lets me run tasks asynchronously and compose them: thenApply to transform, thenCompose to chain another async call, thenCombine or allOf to run things in parallel and join results. For errors I use exceptionally or handle to provide a fallback, and orTimeout or completeOnTimeout, from Java 9, to bound latency. The common mistakes are using the default common pool for blocking IO, so I always pass my own executor; calling join in the middle of a chain, which blocks; and forgetting that exceptions get wrapped in CompletionException. On Java 21, for a lot of fan-out cases I''d now just use virtual threads with plain blocking code, which is easier to read and debug.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
Executor io = Executors.newVirtualThreadPerTaskExecutor();

CompletableFuture<User>  user   = supplyAsync(() -> users.get(id), io);
CompletableFuture<List<Order>> orders = supplyAsync(() -> ordersClient.list(id), io)
        .completeOnTimeout(List.of(), 300, MILLISECONDS)      // degrade gracefully
        .exceptionally(ex -> { log.warn("orders failed", ex); return List.of(); });

Profile p = user.thenCombine(orders, Profile::new)
                .orTimeout(1, SECONDS)
                .join();
```

| Method | Use |
|---|---|
| `thenApply` | sync transform |
| `thenCompose` | flatMap to another future |
| `thenCombine` / `allOf` / `anyOf` | parallel join |
| `exceptionally` / `handle` / `whenComplete` | errors, fallback, logging |
| `orTimeout` / `completeOnTimeout` | latency bounds |

**Pitfalls:** default `ForkJoinPool.commonPool()` for IO; `*Async` variants without executor; swallowed exceptions when nobody calls `join`/`get`; cancellation does not interrupt the running task.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-concurrenthashmap', 'How is ConcurrentHashMap thread-safe, and how do you do atomic updates with it?', 'concurrency', 'concept', 'medium', '["concurrenthashmap","collections","atomic"]', 'Since Java 8, ConcurrentHashMap uses CAS to insert into an empty bin and synchronizes only on the first node of a non-empty bin, so writers to different bins don''t block each other, and reads are lock-free using volatile reads. Resizing is done cooperatively by multiple threads. Size is tracked with striped counters like LongAdder. The trap is doing check-then-act: if not containsKey then put is a race. Instead I use atomic methods like computeIfAbsent, merge, and compute. For example, counting words is map dot merge word, one, Integer sum. One caveat: the function in computeIfAbsent must be short and must not modify the same map, or it can deadlock or throw.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Internals (Java 8+)
- Empty bin → **CAS** insert. Non-empty → `synchronized (firstNode)`.
- Reads: no locks (volatile `Node.val`/`next`).
- Treeification like `HashMap`; cooperative resize with `ForwardingNode`.
- No `null` keys/values (ambiguity of `get` returning null).

## Atomic compound ops

```java
ConcurrentHashMap<String, LongAdder> hits = new ConcurrentHashMap<>();
hits.computeIfAbsent(path, k -> new LongAdder()).increment();

counts.merge(word, 1, Integer::sum);

// ❌ race
if (!map.containsKey(k)) map.put(k, v);
// ✅
map.putIfAbsent(k, v);
```

- `computeIfAbsent` function: keep it fast, no recursion into the same map (can throw `IllegalStateException: Recursive update`).
- Iterators are **weakly consistent** — no `ConcurrentModificationException`.
- `size()` is an estimate under concurrency; `mappingCount()` for long.

**Compare:** `Collections.synchronizedMap` (one lock, compound ops still need external sync) vs `ConcurrentSkipListMap` (sorted, concurrent).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-deadlock', 'What causes a deadlock, how do you detect it, and how do you prevent it?', 'concurrency', 'concept', 'medium', '["deadlock","locks"]', 'A deadlock needs four conditions: mutual exclusion, hold and wait, no preemption, and a circular wait. The classic case is two threads locking two accounts in opposite order during a transfer. To detect it, a thread dump with jcmd Thread.print or jstack prints found one Java-level deadlock with the lock cycle, and ThreadMXBean can detect it programmatically. To prevent it, I break circular wait by always acquiring locks in a global order, for example by account id, use tryLock with a timeout so threads back off, keep critical sections small and never call external code while holding a lock. The same idea applies in databases: update rows in a consistent order and keep transactions short.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Coffman conditions
Mutual exclusion · Hold-and-wait · No preemption · **Circular wait** (easiest to break).

```java
void transfer(Account a, Account b, long amount) {
    Account first  = a.id() < b.id() ? a : b;   // global lock ordering
    Account second = first == a ? b : a;
    synchronized (first) {
        synchronized (second) {
            a.debit(amount);
            b.credit(amount);
        }
    }
}
```

## Alternatives
- `lock.tryLock(50, MILLISECONDS)` + back-off with jitter.
- Avoid nested locks; use immutable data / message passing / single-writer.

## Detection
- `jcmd <pid> Thread.print` → *"Found one Java-level deadlock"*.
- `ThreadMXBean.findDeadlockedThreads()` in a health check.
- **DB deadlocks**: engine detects and aborts one tx → retry with idempotency; order updates by PK.

Related: **livelock** (threads keep reacting, no progress) and **starvation** (unfair locks, priority).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-java-memory-model-volatile', 'Explain the Java Memory Model, happens-before and volatile.', 'concurrency', 'concept', 'hard', '["jmm","volatile","visibility"]', 'The Java Memory Model defines when a write by one thread is guaranteed to be visible to another. Without synchronization, the compiler and CPU can reorder operations and cache values, so a thread might never see an update. Happens-before is the rule set that gives guarantees: unlocking a monitor happens-before a later lock of the same monitor, a volatile write happens-before every later read of that variable, thread start and join, and final fields after construction. Volatile gives visibility and ordering but not atomicity, so count plus plus on a volatile is still a race; for that I use AtomicInteger or LongAdder. A classic use of volatile is a stop flag, or the instance field in double-checked locking.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Three problems
- **Visibility** — another thread may never see your write (register/cache).
- **Ordering** — reordering by compiler/CPU.
- **Atomicity** — read-modify-write races.

## Happens-before edges
- Program order within a thread.
- Monitor unlock → subsequent lock of the same monitor.
- `volatile` write → subsequent read of the same variable.
- `Thread.start()` → actions in the started thread; thread actions → `join()` returns.
- Final-field freeze at end of constructor (if `this` doesn''t escape).
- `java.util.concurrent` handoffs (e.g. `BlockingQueue.put` → `take`, `Future.get`).

```java
class Singleton {
    private static volatile Singleton instance;      // volatile prevents seeing a half-built object
    static Singleton get() {
        var local = instance;
        if (local == null) {
            synchronized (Singleton.class) {
                local = instance;
                if (local == null) instance = local = new Singleton();
            }
        }
        return local;
    }
}
// Simpler: holder idiom or enum singleton.
```

| Need | Tool |
|---|---|
| Visibility of a flag | `volatile boolean` |
| Atomic counter (high contention) | `LongAdder` |
| CAS on a reference | `AtomicReference.compareAndSet` |
| Compound invariants | `synchronized` / `ReentrantLock` |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-thread-pool-sizing', 'How do you size and configure a ThreadPoolExecutor? What happens when it''s saturated?', 'concurrency', 'concept', 'medium', '["executor","thread-pool","backpressure"]', 'For CPU-bound work I size the pool around the number of cores. For IO-bound work the rough formula is cores times one plus wait time over compute time, but I validate with load tests. The important part is how ThreadPoolExecutor behaves: it creates threads up to the core size, then queues tasks, and only when the queue is full does it grow to max size, and after that it applies the rejection policy. So with an unbounded LinkedBlockingQueue, max pool size is never used and the queue can grow until out of memory. In production I use a bounded queue, named threads, a deliberate rejection policy such as CallerRunsPolicy for backpressure or failing fast, and I expose metrics for active threads and queue depth. For blocking IO on Java 21, virtual threads often remove the sizing problem entirely.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Execution order (common trap)
1. `poolSize < core` → new thread.
2. else → **enqueue**.
3. queue full and `poolSize < max` → new thread.
4. else → `RejectedExecutionHandler`.

> With `Executors.newFixedThreadPool` the queue is an **unbounded** `LinkedBlockingQueue` → hidden OOM risk.

```java
var pool = new ThreadPoolExecutor(
    16, 32, 60, TimeUnit.SECONDS,
    new ArrayBlockingQueue<>(500),
    Thread.ofPlatform().name("payment-io-", 0).factory(),
    new ThreadPoolExecutor.CallerRunsPolicy());   // natural backpressure
```

## Sizing
- CPU-bound: `N_cpu` (or `N_cpu + 1`).
- IO-bound: `N_cpu × U × (1 + W/C)` → then load test.
- Separate pools per dependency (**bulkhead**) so a slow downstream doesn''t exhaust everything.

## Rejection policies
`AbortPolicy` (throw, default) · `CallerRunsPolicy` (throttle producer) · `DiscardPolicy` / `DiscardOldestPolicy` (lossy — only for best-effort work).

**Shutdown:** `shutdown()` → `awaitTermination` → `shutdownNow()`; tie it to Spring lifecycle for graceful shutdown.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-virtual-threads', 'What are virtual threads (Java 21) and when should you NOT use them?', 'concurrency', 'concept', 'medium', '["loom","virtual-threads","java21"]', 'Virtual threads are lightweight threads managed by the JVM, mounted on a small pool of carrier platform threads. When a virtual thread blocks on IO, it unmounts and the carrier runs something else, so I can have a million concurrent blocking tasks with simple thread-per-request code instead of reactive programming. They help IO-bound workloads, not CPU-bound ones. Things to watch: before Java 24, blocking inside a synchronized block pins the carrier, so I used ReentrantLock in hot paths; I don''t pool virtual threads, I create one per task; ThreadLocal-heavy code can use a lot of memory; and the real limit moves downstream, so I still need connection pool limits or a semaphore to protect the database. In Spring Boot 3.2 plus it''s one property: spring.threads.virtual.enabled equals true.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Model
- `Thread.ofVirtual().start(r)` / `Executors.newVirtualThreadPerTaskExecutor()`.
- Carriers = `ForkJoinPool` sized to cores. Blocking JDK calls (sockets, `Lock`, `sleep`, `BlockingQueue`) → **unmount**.

## Good fit
Thread-per-request servers, fan-out HTTP/DB calls, replacing `CompletableFuture` chains with plain blocking code.

## Caveats

| Caveat | Mitigation |
|---|---|
| **Pinning**: `synchronized` + blocking (JDK 21–23), native frames | `ReentrantLock`; JDK 24 (JEP 491) fixes `synchronized` pinning; detect via `-Djdk.tracePinnedThreads` / JFR `VirtualThreadPinned` |
| CPU-bound work | no benefit — use platform pool |
| Don''t pool them | create per task; limit concurrency with `Semaphore` |
| Downstream overload (DB pool of 20 vs 10k virtual threads) | bound with semaphores / pool sizes, timeouts |
| Heavy `ThreadLocal` caches | prefer `ScopedValue` (preview → final) |

```java
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    var user  = exec.submit(() -> userClient.get(id));
    var order = exec.submit(() -> orderClient.list(id));
    return new Profile(user.get(), order.get());
}
```

**Follow-up:** Structured concurrency (`StructuredTaskScope`) for cancellation and error propagation across subtasks.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-indexing-btree', 'How do B-tree indexes work, and how do you design composite indexes?', 'database', 'concept', 'medium', '["indexes","sql","performance"]', 'A B-plus tree index keeps keys sorted in a balanced tree with leaf pages linked together, so equality lookups and range scans are O of log n page reads. For composite indexes the column order matters because of the leftmost prefix rule: an index on customer id and created at helps queries filtering on customer id, or customer id plus a range on created at, but not created at alone. My rule of thumb is equality columns first, then the range or sort column. A covering index that includes all selected columns avoids going back to the table. Indexes cost write performance and storage, and they''re useless if I wrap the column in a function or have an implicit type cast. I always verify with EXPLAIN ANALYZE instead of guessing.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## B+tree essentials
- Balanced, high fan-out (hundreds of keys/page) → 3–4 levels for millions of rows.
- Leaves linked → efficient range scans and `ORDER BY`.
- InnoDB: clustered by PK (secondary index stores PK → double lookup). Postgres: heap + separate indexes (index-only scans with visibility map).

## Composite index design

```sql
-- Query
SELECT id, total FROM orders
WHERE customer_id = ? AND status = ''PAID'' AND created_at >= ?
ORDER BY created_at DESC LIMIT 20;

-- Index: equality → equality → range/sort, covering extra column
CREATE INDEX idx_orders_cust_status_created
  ON orders (customer_id, status, created_at DESC) INCLUDE (total);   -- INCLUDE: Postgres
```

## Why an index isn''t used
- Function on column: `WHERE lower(email) = ?` → use expression index.
- Implicit cast (`varchar` vs number), leading wildcard `LIKE ''%abc''`.
- Low selectivity (planner prefers seq scan), stale statistics → `ANALYZE`.
- `OR` across different columns → union or separate indexes.

**Costs:** slower writes, more WAL/redo, bloat. Remove unused indexes (`pg_stat_user_indexes.idx_scan = 0`).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-isolation-levels', 'Explain transaction isolation levels and the anomalies each prevents.', 'database', 'concept', 'hard', '["transactions","isolation","mvcc"]', 'There are four standard levels. Read uncommitted allows dirty reads. Read committed, the Postgres default, prevents dirty reads but allows non-repeatable reads, where the same row changes between two reads. Repeatable read, the MySQL InnoDB default, gives a stable snapshot, and in practice with MVCC also prevents most phantoms, but still allows write skew, for example two doctors both going off call because each saw the other on call. Serializable prevents all of these, in Postgres with serializable snapshot isolation which aborts conflicting transactions, so the app must retry. The anomaly I see most in real systems is lost update from read-modify-write, which I fix with an atomic update statement, SELECT FOR UPDATE, or optimistic locking with a version column.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Level | Dirty read | Non-repeatable read | Phantom | Write skew |
|---|---|---|---|---|
| Read Uncommitted | ✗ possible | possible | possible | possible |
| Read Committed (PG default) | ✓ prevented | possible | possible | possible |
| Repeatable Read (MySQL default) | ✓ | ✓ | ✓* (MVCC snapshot; InnoDB gap locks for locking reads) | possible |
| Serializable | ✓ | ✓ | ✓ | ✓ |

## Lost update — the practical one

```sql
-- ❌ read in app, write back → lost update under concurrency
-- ✅ atomic
UPDATE account SET balance = balance - :amt WHERE id = :id AND balance >= :amt;
-- ✅ pessimistic
SELECT * FROM account WHERE id = :id FOR UPDATE;
```

```java
@Entity class Account { @Version long version; }   // ✅ optimistic → OptimisticLockException → retry
```

## MVCC
Readers don''t block writers: each tx sees a snapshot (Postgres: xmin/xmax tuples + VACUUM; InnoDB: undo logs). Serializable in Postgres = SSI → `could not serialize access` → **retry with backoff**.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-optimistic-pessimistic-locking', 'Optimistic vs pessimistic locking — when do you use each? (e.g. preventing overselling)', 'database', 'concept', 'medium', '["locking","concurrency","inventory"]', 'Optimistic locking assumes conflicts are rare: I read a row with its version, and the update includes where version equals the old version. If zero rows are updated, someone else changed it, so I retry or return a conflict. It has no locks held, so it scales well for low contention, and JPA supports it with the Version annotation. Pessimistic locking uses SELECT FOR UPDATE to lock the row for the rest of the transaction, which is better when contention is high and retries would be wasteful, but it reduces throughput and risks deadlocks. For inventory, the simplest robust approach is a conditional atomic update: update stock set quantity equals quantity minus one where id equals x and quantity greater than zero, and check the affected row count. For extreme hot items like flash sales, I''d move the counter to Redis with an atomic decrement or a Lua script, and reconcile with the database asynchronously.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Optimistic | Pessimistic |
|---|---|---|
| Mechanism | `version` column, check on write | `SELECT … FOR UPDATE` |
| Contention | low | high |
| Failure mode | retries / 409 Conflict | waiting, deadlocks, lock timeouts |
| Holds locks | no | for tx duration |

```sql
-- Overselling guard: atomic conditional update
UPDATE inventory SET qty = qty - :n
WHERE sku = :sku AND qty >= :n;      -- affected rows = 0 → out of stock
```

```java
@Entity class Product { @Version private long version; }

@Retryable(retryFor = ObjectOptimisticLockingFailureException.class, maxAttempts = 3,
           backoff = @Backoff(delay = 50, multiplier = 2, random = true))
@Transactional
public void reserve(String sku, int n) { ... }
```

**Flash sale scale:** Redis `DECRBY` / Lua script as gate → async order creation via queue → DB as source of truth with reconciliation.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-sharding-replication', 'How do you scale a relational database — replication, partitioning, sharding?', 'database', 'concept', 'hard', '["scaling","sharding","replication"]', 'I go step by step. First, fix queries and indexes and add caching, which solves most problems. Then read replicas to scale reads, accepting replication lag, so reads that must see your own writes go to the primary. Then vertical scaling and table partitioning, for example by month for time-series data, which makes queries and archiving cheaper. Sharding is the last resort because it''s expensive: I choose a shard key that matches the main access pattern and spreads load, like tenant id or user id, use consistent hashing or a directory to map keys to shards, and accept that cross-shard joins and transactions become hard. Alternatives are distributed SQL like CockroachDB or Vitess, which handle the sharding for you.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Ladder (do in order)
1. Query/index tuning, connection pooling (HikariCP / PgBouncer).
2. Cache (Redis) for hot reads.
3. **Read replicas** (async) — handle lag: read-your-writes via primary or LSN tracking.
4. **Partitioning** (same server): range by date, list by region → partition pruning, cheap `DROP PARTITION`.
5. Vertical split: move bounded contexts to separate DBs.
6. **Sharding** (horizontal, many servers).

## Shard key choice

| Strategy | Pros | Cons |
|---|---|---|
| Hash(user_id) | even distribution | range queries scatter |
| Range (date/id) | range scans | hotspots on latest range |
| Directory/lookup | flexible rebalancing | extra hop, SPOF |
| Tenant-based | isolation, data locality | big tenants → hotspots |

## Consequences
- Cross-shard queries → scatter-gather or a separate read model (CQRS / search index).
- Cross-shard transactions → saga instead of 2PC.
- Globally unique IDs: Snowflake/ULID instead of auto-increment.
- Resharding: consistent hashing / virtual shards to limit data movement.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-slow-query-tuning', 'An endpoint became slow because of a query. How do you diagnose and fix it?', 'database', 'concept', 'medium', '["explain","tuning","postgres"]', 'I first find the actual query, via APM traces or pg stat statements sorted by total time, so I focus on what costs the most overall, not just the slowest single call. Then I run EXPLAIN ANALYZE with BUFFERS on realistic parameters and look for sequential scans on big tables, big gaps between estimated and actual rows, which point to stale statistics, sorts spilling to disk, and nested loops over many rows. Fixes in order of preference: add or adjust an index, rewrite the query, for example keyset pagination instead of large offsets, select fewer columns, update statistics, and only then change config like work mem. I also check the application side: N plus one patterns, missing connection pool limits, and lock waits. After the fix I compare before and after and add a regression check.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```sql
-- 1. Find top offenders
SELECT query, calls, total_exec_time, mean_exec_time, rows
FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 10;

-- 2. Inspect plan with real execution
EXPLAIN (ANALYZE, BUFFERS) SELECT ...;
```

## What to look for

| Plan smell | Action |
|---|---|
| `Seq Scan` on large table with selective filter | index |
| `rows=10` estimated vs `rows=500000` actual | `ANALYZE`, extended statistics |
| `Sort Method: external merge Disk` | index for ORDER BY, or `work_mem` |
| Nested Loop with huge outer side | join order/indexes, hash join |
| High `Buffers: shared read` | cold cache / too much data read |

## Classic rewrite — keyset pagination

```sql
-- ❌ OFFSET 100000 scans and discards 100k rows
SELECT * FROM events ORDER BY id LIMIT 50 OFFSET 100000;
-- ✅
SELECT * FROM events WHERE id > :lastSeenId ORDER BY id LIMIT 50;
```

Also check: lock waits (`pg_locks`, `pg_stat_activity`), pool exhaustion (Hikari `pending` threads), autovacuum lag/bloat.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-sql-vs-nosql', 'SQL vs NoSQL — how do you pick a database for a new service?', 'database', 'concept', 'medium', '["nosql","data-modeling","cap"]', 'I start from the access patterns and consistency requirements, not from the technology. If the data is relational, needs transactions across entities and ad hoc queries, like orders and payments, I use Postgres; it''s my default and handles JSON too. Key-value stores like Redis or DynamoDB fit simple lookups by key at very high scale with predictable latency, but you design the table around queries upfront. Document stores fit aggregates that are read and written together. Wide column stores like Cassandra fit huge write volumes and time-series data with partition-key queries. Search engines like Elasticsearch are for full text and analytics, usually as a secondary read model. I also weigh team experience and operational cost: a well-run Postgres beats a badly-run exotic database.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Need | Good choice |
|---|---|
| Transactions, joins, constraints, ad hoc queries | PostgreSQL / MySQL |
| Key lookups at massive scale, single-digit ms | DynamoDB, Redis |
| Aggregates read/written together, flexible schema | MongoDB |
| Heavy writes, time-series, partition-key access | Cassandra / ScyllaDB |
| Full-text search, faceting | Elasticsearch / OpenSearch |
| Graph traversals | Neo4j |
| Analytics | ClickHouse, BigQuery |

## CAP / PACELC
Under a partition choose **C** or **A**; otherwise trade **Latency** vs **Consistency** (PACELC). Dynamo-style stores: tunable consistency (`R + W > N` for strong reads).

**Senior signal:** polyglot persistence has an ops cost (backups, upgrades, on-call). Justify each new store; keep a single source of truth and feed others via CDC (Debezium).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-checked-vs-unchecked-exceptions', 'Checked vs unchecked exceptions — how do you design error handling in a service?', 'core-java', 'concept', 'easy', '["exceptions","api-design"]', 'Checked exceptions extend Exception and must be declared or handled, unchecked ones extend RuntimeException. In service code I mostly use unchecked, domain-specific exceptions, like OrderNotFoundException, because checked exceptions leak through every layer and don''t compose with lambdas and streams. I wrap low-level checked exceptions at the boundary, keeping the cause. Then a single global handler, ControllerAdvice in Spring, maps them to HTTP status codes and a consistent error body like Problem Details. I never swallow exceptions, I log once at the boundary rather than at every layer, and I use try-with-resources for anything closeable.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Hierarchy

`Throwable` → `Error` (don''t catch: `OutOfMemoryError`, `StackOverflowError`) and `Exception` → checked; `RuntimeException` → unchecked.

## Service-layer guidelines

- Domain exceptions: `unchecked`, meaningful names, carry context (ids), keep the `cause`.
- Translate at boundaries (repository/HTTP client) — callers shouldn''t see `SQLException`.
- **Log once**, at the edge, with correlation id. Log-and-rethrow everywhere = duplicate noise.
- `try-with-resources` for `AutoCloseable`; suppressed exceptions preserved.
- Don''t use exceptions for control flow in hot paths (stack trace cost; can disable via constructor flags).

```java
@RestControllerAdvice
class ApiErrors {
    @ExceptionHandler(OrderNotFoundException.class)
    ProblemDetail notFound(OrderNotFoundException e) {
        var pd = ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, e.getMessage());
        pd.setProperty("orderId", e.orderId());
        return pd;
    }
}
```

**Follow-up:** What happens to `@Transactional` on a checked exception? (By default Spring rolls back only on unchecked exceptions and `Error`; use `rollbackFor`.)
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-equals-hashcode', 'What is the equals/hashCode contract and what breaks if you violate it?', 'core-java', 'concept', 'easy', '["object","collections"]', 'If two objects are equal according to equals, they must return the same hashCode. The reverse is not required, unequal objects may collide. equals must be reflexive, symmetric, transitive, consistent, and return false for null. If I override equals but not hashCode, hash-based collections break: I can put an object in a HashSet and then contains returns false for an equal instance because it looks in a different bucket. In practice I use records or generate both methods from the same immutable fields, and for JPA entities I base equality on a business key or the id with care, never on mutable fields.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## The contract

1. `a.equals(b)` ⇒ `a.hashCode() == b.hashCode()`.
2. `equals` is reflexive, symmetric, transitive, consistent; `x.equals(null) == false`.
3. Same hash does **not** imply equal (collisions are fine).

## What breaks

```java
class Point { int x, y; /* equals overridden, hashCode NOT */ }

Set<Point> set = new HashSet<>();
set.add(new Point(1, 2));
set.contains(new Point(1, 2)); // false — different identity hash → different bucket
```

- Symmetry violations with inheritance (`ColorPoint extends Point`) → prefer composition, or `getClass()` checks.
- Mutable fields in `hashCode` → object "disappears" from a `HashSet` after mutation.

## Modern approach

```java
record Point(int x, int y) {} // equals/hashCode/toString generated from components
```

**JPA entities:** don''t use generated `@Id` alone when entities may be compared before persist; use a natural/business key or a UUID assigned at construction, and keep `hashCode` stable (e.g. `getClass().hashCode()`).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-hashmap-internals', 'How does HashMap work internally, and what changed in Java 8?', 'core-java', 'concept', 'medium', '["collections","hashmap","hashing"]', 'HashMap is an array of buckets. When I put a key, it calls hashCode, spreads the high bits into the low bits, and masks with table size minus one to pick a bucket. Collisions are chained in a linked list, and since Java 8 a bucket turns into a red-black tree once it has more than eight entries and the table has at least sixty-four buckets, so worst-case lookup goes from O of n to O of log n. When size passes capacity times load factor, 0.75 by default, the table doubles and entries are split between the old index and old index plus old capacity. The contract that matters in practice: equal objects must have equal hash codes, keys should be immutable, and HashMap is not thread-safe, so for concurrent access I use ConcurrentHashMap.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Structure

- `Node<K,V>[] table` — capacity is always a power of two (default 16).
- Index = `(n - 1) & hash`, where `hash = h ^ (h >>> 16)` (spreads high bits so small tables still use them).
- Each bucket: linked list of `Node`s → **treeified** into a red-black tree (`TreeNode`) when the bucket has **> 8** nodes *and* `table.length >= 64` (otherwise it resizes instead). Untreeify at ≤ 6.

## put() flow

1. Lazily allocate the table on first put.
2. Compute index; empty bucket → insert.
3. Otherwise walk the chain: same `hash` **and** `equals` → replace value.
4. Append; treeify if threshold reached.
5. `++size > threshold` (`capacity * loadFactor`) → `resize()` (double). Because capacity is a power of two, each entry either stays at `i` or moves to `i + oldCap` — no rehash needed.

## Gotchas interviewers probe

| Topic | Answer |
|---|---|
| Mutable keys | Changing a field used in `hashCode` after insertion → entry becomes unreachable. |
| `null` | One `null` key allowed (bucket 0); `ConcurrentHashMap` allows none. |
| Iteration order | Not guaranteed; use `LinkedHashMap` (insertion/access order — LRU via `removeEldestEntry`). |
| Concurrency | Concurrent puts can lose updates; pre-Java 8 resize could create a cycle (infinite loop). |
| Initial capacity | Pre-size with `HashMap.newHashMap(expected)` (Java 19+) to avoid resizes. |

```java
// LRU cache in a few lines
class Lru<K, V> extends LinkedHashMap<K, V> {
    private final int max;
    Lru(int max) { super(16, 0.75f, true); this.max = max; }
    @Override protected boolean removeEldestEntry(Map.Entry<K, V> e) { return size() > max; }
}
```

**Follow-ups:** Why power-of-two capacity? How does `ConcurrentHashMap` differ (CAS on empty bin, `synchronized` on bin head, no segment locks since Java 8)?
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-immutability-records', 'How do you design an immutable class, and where do records fit?', 'core-java', 'concept', 'medium', '["immutability","records","design"]', 'An immutable class has final fields set once in the constructor, no setters, is final or has a private constructor so subclasses can''t add mutability, and makes defensive copies of mutable inputs and outputs like lists or dates. Immutability gives me thread safety for free, safe sharing and caching, and good hash keys. Records, since Java 16, give me a concise transparent data carrier with final fields, a canonical constructor, and generated equals, hashCode and toString. They are shallowly immutable, so I still copy collections in a compact constructor with List.copyOf. I use records for DTOs, value objects and events, but not for JPA entities, which need a no-arg constructor and mutable state.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Checklist

- `final` class (or private constructor + factories).
- All fields `private final`.
- No setters / mutators; "withers" return new instances.
- Defensive copies of mutable inputs **and** getters (`List.copyOf`, `new Date(d.getTime())`).
- Don''t leak `this` from the constructor.

## Records

```java
public record Money(BigDecimal amount, Currency currency) {
    public Money {                       // compact canonical constructor
        Objects.requireNonNull(amount);
        if (amount.scale() > currency.getDefaultFractionDigits())
            throw new IllegalArgumentException("bad scale");
    }
    public Money plus(Money o) { return new Money(amount.add(o.amount), currency); }
}

public record Order(String id, List<Line> lines) {
    public Order { lines = List.copyOf(lines); } // shallow → copy collections
}
```

| Good fit | Poor fit |
|---|---|
| DTOs, API responses, Kafka events, value objects, composite map keys | JPA entities (proxies, no-arg ctor, mutable), types needing inheritance |

**Follow-up:** Why are immutable objects thread-safe? (Final field semantics in the JMM guarantee visibility of fields after construction without synchronization.)
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-streams-pitfalls', 'When would you avoid Java Streams or parallel streams?', 'core-java', 'concept', 'medium', '["streams","performance","functional"]', 'Streams are great for readable, declarative transformations, but I avoid them in very hot loops where boxing and lambda overhead matter, when I need checked exceptions or early exits with complex state, and when a simple for loop is clearer. Parallel streams I use rarely: they run on the shared common ForkJoinPool, so one blocking task can starve the whole application, and they only pay off for large, CPU-bound, easily splittable data like arrays, with no shared mutable state. For IO-bound work I prefer an explicit executor or virtual threads. Also streams are lazy and single-use, and side effects inside map or peek are a code smell.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Where streams shine
Filtering/mapping/grouping collections: `collect(groupingBy(..., counting()))`, `toMap` with merge function, `flatMap` over nested data.

## Pitfalls

| Pitfall | Fix |
|---|---|
| Boxing in numeric pipelines | `IntStream`, `mapToLong`, `sum()` |
| `toMap` throws on duplicate keys | Provide a merge function |
| Side effects in `map`/`peek` | Keep pipelines pure; use `forEach` at the end only |
| Reusing a stream | Streams are single-use → `IllegalStateException` |
| Parallel + blocking IO | Uses `ForkJoinPool.commonPool()` (cores − 1) → starves other code |
| Parallel on `LinkedList` / `Stream.iterate` | Poor splitting → slower than sequential |
| Ordered ops (`limit`, `findFirst`) in parallel | Expensive; use `unordered()` / `findAny` |

```java
// IO fan-out: don''t use parallelStream — use virtual threads (Java 21)
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    List<Future<Price>> fs = ids.stream().map(id -> exec.submit(() -> client.price(id))).toList();
    for (var f : fs) prices.add(f.get());
}
```

**Rule of thumb:** measure with JMH before claiming a parallel stream is faster.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-string-immutability-pool', 'Why is String immutable, and what are the String pool and compact strings?', 'core-java', 'concept', 'easy', '["string","memory"]', 'String is immutable for security, thread safety and caching. Strings are used as class names, file paths, URLs and map keys, so if they could change after a check, you''d get security bugs and broken hash maps. Immutability also lets the JVM cache the hash code and share instances in the string pool, which lives on the heap since Java 7. Literals are interned automatically, new String always creates a new object. Since Java 9, compact strings store Latin-1 text in a byte array with one byte per char, which roughly halves memory for most text. For building strings in loops I use StringBuilder, though simple concatenation is optimized with invokedynamic since Java 9.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '- **Immutability benefits:** safe as `HashMap` keys (hash cached), thread-safe sharing, security (class loading, paths), pooling.
- **String pool:** literals and `intern()` results; on the heap since Java 7 (GC-able). `"a" == "a"` is true; `new String("a") == "a"` is false → always use `equals`.
- **Compact strings (Java 9, JEP 254):** `byte[] value` + `coder` (LATIN1/UTF16).
- **Concatenation:** `javac` emits `invokedynamic` → `StringConcatFactory` (Java 9+); still use `StringBuilder` inside loops.
- **G1 string deduplication** (`-XX:+UseStringDeduplication`) dedups backing arrays of long-lived strings.
- Passwords: prefer `char[]` so they can be zeroed (strings linger in the heap until GC).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-garbage-collectors', 'Compare G1, ZGC and Parallel GC. How do you choose and tune a collector?', 'jvm', 'concept', 'hard', '["gc","g1","zgc","tuning"]', 'Parallel GC maximizes throughput with stop-the-world collections, good for batch jobs where pauses don''t matter. G1, the default since Java 9, splits the heap into regions, collects the regions with the most garbage first and targets a pause goal, 200 milliseconds by default, a good balance for most services. ZGC, generational since Java 21, does almost everything concurrently with colored pointers and load barriers, giving sub-millisecond pauses even on huge heaps, at the cost of some CPU and throughput. My approach: start with G1 and a sensible heap size, turn on GC logging, measure p99 latency and allocation rate, and switch to ZGC only if pause times are a real SLO problem. Most GC issues are actually allocation or leak problems, so I fix the code before tuning flags.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Generational hypothesis
Most objects die young → cheap young collections (copying Eden → Survivor → promote to Old after tenuring threshold).

| Collector | Pauses | Best for | Notes |
|---|---|---|---|
| Serial | STW, single thread | tiny heaps, CLI | default in very small containers (<2 CPU / <1.8 GB) |
| Parallel | STW, multi-thread | batch, throughput | |
| **G1** (default) | short STW + concurrent marking | most services, 4–32 GB | `-XX:MaxGCPauseMillis=200`, humongous objects ≥ ½ region |
| **ZGC** (gen. in 21+) | < 1 ms | latency-sensitive, large heaps | colored pointers + load barriers; more CPU |
| Shenandoah | < 10 ms | similar to ZGC | concurrent compaction via forwarding pointers |

## Tuning workflow
1. Enable logs: `-Xlog:gc*:file=gc.log:time,uptime,level,tags`.
2. Look at: allocation rate, promotion rate, pause p99, time in GC %, old-gen after full GC (leak?).
3. Fix code first: reduce allocation (pooling buffers, avoiding boxing, streaming large payloads).
4. Size heap (`-Xms = -Xmx` in prod for predictability).
5. Only then flags: pause target, `G1HeapRegionSize` for humongous allocations, or switch collector.

```bash
-XX:+UseZGC -XX:+ZGenerational   # Java 21 (generational is default from 23)
```

**Follow-ups:** What is a safepoint? What triggers a Full GC in G1 (evacuation failure, humongous allocation failure, metaspace)?
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-jit-classloading', 'How does the JIT compiler work, and why do Java services need warm-up?', 'jvm', 'concept', 'medium', '["jit","performance","startup"]', 'The JVM starts by interpreting bytecode, profiles which methods are hot, and compiles them with tiered compilation: C1 for quick compilation with profiling, then C2 for heavily optimized code using inlining, escape analysis and speculative optimizations based on observed types. If an assumption breaks, it deoptimizes back to the interpreter. That''s why a freshly started service has worse latency for the first minutes. To deal with it I use readiness probes plus warm-up traffic, and for fast startup options like Class Data Sharing, CRaC checkpoints, or GraalVM native image, which trades peak throughput and some dynamic features for millisecond startup. Spring Boot 3 supports both AOT and native.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Tiered compilation
`Interpreter (level 0)` → `C1 with profiling (3)` → `C2 optimized (4)`.
Key C2 optimizations: **inlining** (the mother of all optimizations), escape analysis / scalar replacement, loop unrolling, lock elision, devirtualization of monomorphic call sites.

## Warm-up strategies

| Technique | Trade-off |
|---|---|
| Readiness probe + synthetic warm-up requests | simple; slower rollout |
| AppCDS / CDS archives (`-XX:SharedArchiveFile`) | faster class loading, small gain |
| Project Leyden AOT cache (JDK 24+) | caches loaded/linked classes & profiles |
| CRaC (checkpoint/restore) | near-instant start; must handle open sockets/secrets |
| GraalVM native image | ms startup, low RSS; closed-world, reflection config, lower peak perf |

## Class loading (bonus)
Bootstrap → Platform → Application loaders, **parent delegation**. Phases: load → link (verify, prepare, resolve) → initialize (`<clinit>`, thread-safe → basis of the *holder idiom* singleton).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-memory-leak-diagnosis', 'A service''s heap keeps growing until OOM in production. How do you investigate?', 'jvm', 'concept', 'hard', '["troubleshooting","heap-dump","production"]', 'First I confirm it''s a real leak and not just a heap that''s too small: I look at old generation usage after each full or mixed GC in GC logs or metrics. If the floor keeps rising, it''s a leak. I make sure the JVM writes a heap dump on OutOfMemoryError, or I take one with jcmd GC.heap_dump on a pod I''ve pulled out of the load balancer, then open it in Eclipse MAT and look at the dominator tree and the leak suspects report to find which objects retain most memory and their GC root path. Typical culprits are unbounded caches or maps, ThreadLocals in thread pools, listeners never removed, and classloader leaks on redeploy. If the heap is fine but the pod still gets killed, it''s native memory, so I use Native Memory Tracking. Then I fix, add a bounded cache or eviction, and add an alert on old-gen after GC.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Step by step

1. **Confirm**: old-gen occupancy *after* GC trending up (Micrometer `jvm_memory_used_bytes{area="heap"}`, GC logs). Saw-tooth with stable floor = not a leak.
2. **Capture evidence** safely:
   ```bash
   -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps
   jcmd <pid> GC.class_histogram | head -30      # cheap, quick look
   jcmd <pid> GC.heap_dump /dumps/app.hprof       # STW! drain traffic first
   ```
3. **Analyze** in Eclipse MAT: *Leak Suspects*, *Dominator Tree*, *Path to GC Roots (exclude weak refs)*. Compare two histograms taken minutes apart.
4. **Common causes**

| Cause | Fix |
|---|---|
| Unbounded `static Map` cache | Caffeine with `maximumSize` / TTL |
| `ThreadLocal` in pooled threads | `remove()` in `finally` |
| Listeners/callbacks not deregistered | Weak refs or explicit lifecycle |
| Huge result sets loaded in memory | Pagination / streaming (`Stream<T>` with fetch size) |
| Classloader leak (hot redeploy) | Stop threads/drivers on shutdown |
| Native: direct buffers, Netty, glibc arenas | NMT, `MALLOC_ARENA_MAX=2`, jemalloc |

5. **Prevent**: alert on heap-after-GC > 80 %, load test with soak runs, JFR continuous recording (`-XX:StartFlightRecording`) for allocation profiling.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-memory-model-areas', 'Describe the JVM memory areas. What lives on the heap vs the stack vs metaspace?', 'jvm', 'concept', 'medium', '["jvm","memory","heap"]', 'Each thread has its own stack with frames holding local primitives and references, plus a program counter. The heap is shared and holds all objects and arrays, and it''s what the garbage collector manages, usually split into young and old generations. Metaspace, since Java 8, holds class metadata in native memory instead of the old PermGen, so it''s bounded by MaxMetaspaceSize rather than heap. There''s also the code cache for JIT-compiled code, and direct buffers and thread stacks in native memory. In containers this matters: total memory is heap plus metaspace plus thread stacks plus direct memory, so I set MaxRAMPercentage to around 70 to 75 percent and leave headroom, otherwise the pod gets OOM-killed even though the heap looks fine.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Area | Shared? | Contents | Error when full |
|---|---|---|---|
| Thread stack | per thread | frames: locals, operand stack, return address | `StackOverflowError` |
| Heap (young: Eden + Survivors, old) | shared | objects, arrays, string pool | `OutOfMemoryError: Java heap space` |
| Metaspace (native) | shared | class metadata, method bytecode | `OOM: Metaspace` (classloader leaks!) |
| Code cache | shared | JIT-compiled native code | JIT stops compiling |
| Direct / native | shared | `ByteBuffer.allocateDirect`, Netty, thread stacks | `OOM: Direct buffer memory` / container OOMKill |

## Escape analysis
The JIT may **scalar-replace** objects that never escape a method, so "all objects are on the heap" is the logical model, not always the physical one.

## Containers (the practical part)

```bash
JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError -XX:+HeapDumpOnOutOfMemoryError"
```

- JVM is container-aware since 10 (8u191).
- Pod memory = heap + metaspace + (threads × `-Xss`) + direct + code cache + GC overhead.
- Diagnose native growth with `-XX:NativeMemoryTracking=summary` + `jcmd <pid> VM.native_memory`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-production-cpu-spike', 'CPU is at 100% on one Java pod. Walk me through finding the cause.', 'jvm', 'concept', 'medium', '["troubleshooting","profiling","threads"]', 'First I check whether it''s the application or the GC: GC logs or the GC time metric tell me quickly if the JVM is thrashing because the heap is nearly full. If it''s application threads, I find the hottest threads with top dash H on the process, convert the thread id to hex, and match it against a thread dump from jcmd Thread.print, taking three dumps a few seconds apart to see which stacks stay hot. Better still, I use async-profiler or a JFR recording to get a flame graph with low overhead. Common causes are infinite loops, catastrophic regex backtracking, a hot lock being spun on, excessive logging or serialization, and retry storms. After the fix I add a regression test and a CPU alert, and I check if the deployment changed traffic patterns.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```bash
# 1. GC or app?
jcmd <pid> GC.heap_info ; jstat -gcutil <pid> 1000 5

# 2. Hot threads
top -H -p <pid>                 # note TID with high %CPU
printf ''%x\n'' <tid>             # → nid=0x...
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
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-coin-change', 'LeetCode 322 — Coin Change (dynamic programming)', 'coding', 'coding', 'medium', '["dynamic-programming"]', 'Greedy doesn''t work for arbitrary coin systems, so I use dynamic programming. Let dp of a be the minimum number of coins to make amount a. dp of zero is zero, and for every amount from one to the target, dp of a is one plus the minimum of dp of a minus coin, over all coins that fit. I initialize everything to amount plus one as infinity, and at the end if dp of amount is still larger than amount, it''s impossible, so return minus one. It''s O of amount times number of coins time and O of amount space. I''d explain the recurrence first, maybe show the top-down memoized version, then convert to the bottom-up table.', 'https://leetcode.com/problems/coin-change/', 'O(amount × coins) time · O(amount) space', 90, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given coin denominations and an `amount`, return the fewest coins needed to make that amount, or `-1` if impossible (unlimited coins of each kind).

## Recurrence
`dp[0] = 0`, `dp[a] = 1 + min(dp[a - c])` for each coin `c ≤ a`.

```java
class Solution {
    public int coinChange(int[] coins, int amount) {
        int[] dp = new int[amount + 1];
        Arrays.fill(dp, amount + 1);          // "infinity"
        dp[0] = 0;
        for (int a = 1; a <= amount; a++) {
            for (int c : coins) {
                if (c <= a) dp[a] = Math.min(dp[a], dp[a - c] + 1);
            }
        }
        return dp[amount] > amount ? -1 : dp[amount];
    }
}
```

**Complexity:** O(amount × |coins|) time, O(amount) space.

**DP interview recipe:** define state → recurrence → base case → order of evaluation → space optimization. Related: Coin Change II (518, count ways — loop coins outer), Longest Increasing Subsequence (300).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-course-schedule', 'LeetCode 207 — Course Schedule (cycle detection / topological sort)', 'coding', 'coding', 'medium', '["graph","topological-sort","bfs"]', 'Courses and prerequisites form a directed graph, and I can finish all courses only if the graph has no cycle. I use Kahn''s algorithm: build an adjacency list and an in-degree count for each course, put all courses with in-degree zero in a queue, and repeatedly take one, count it as taken, and decrement the in-degree of its neighbors, adding any that drop to zero. If at the end I''ve taken all courses, there''s no cycle. It''s O of V plus E. The same algorithm gives a valid order, which is Course Schedule Two, and it''s exactly how build tools or workflow engines resolve task dependencies, or how you''d detect circular dependencies between Spring beans or microservices.', 'https://leetcode.com/problems/course-schedule/', 'O(V + E) time and space', 70, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
There are `numCourses` courses labeled `0..n-1` and pairs `[a, b]` meaning you must take `b` before `a`. Return whether you can finish all courses.

```java
class Solution {
    public boolean canFinish(int numCourses, int[][] prerequisites) {
        List<List<Integer>> graph = new ArrayList<>();
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        int[] indegree = new int[numCourses];
        for (int[] p : prerequisites) {
            graph.get(p[1]).add(p[0]);
            indegree[p[0]]++;
        }

        ArrayDeque<Integer> queue = new ArrayDeque<>();
        for (int i = 0; i < numCourses; i++) if (indegree[i] == 0) queue.add(i);

        int taken = 0;
        while (!queue.isEmpty()) {
            int course = queue.poll();
            taken++;
            for (int next : graph.get(course)) {
                if (--indegree[next] == 0) queue.add(next);
            }
        }
        return taken == numCourses;
    }
}
```

**Complexity:** O(V + E).

**Alternative:** DFS with 3 colors (white/gray/black) — a gray→gray edge is a cycle.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-kth-largest', 'LeetCode 215 — Kth Largest Element in an Array', 'coding', 'coding', 'medium', '["heap","quickselect"]', 'Sorting works in O of n log n, but I can do better. With a min-heap of size k, I push each number and pop when the size exceeds k; at the end the heap top is the kth largest, O of n log k time and O of k space, and it works for streams. Quickselect is O of n on average: partition around a random pivot like in quicksort, but only recurse into the side that contains the target index. Random pivots avoid the O of n squared worst case on sorted input. I''d mention both, and usually code the heap first because it''s short and hard to get wrong, then quickselect if they ask for linear time.', 'https://leetcode.com/problems/kth-largest-element-in-an-array/', 'O(n log k) heap · O(n) average quickselect', 80, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Return the `k`-th largest element of an unsorted array (k-th in sorted order, not distinct).

### Min-heap of size k
```java
class Solution {
    public int findKthLargest(int[] nums, int k) {
        PriorityQueue<Integer> heap = new PriorityQueue<>();
        for (int n : nums) {
            heap.offer(n);
            if (heap.size() > k) heap.poll();
        }
        return heap.peek();
    }
}
```

### Quickselect (average O(n))
```java
class Solution {
    private final Random rnd = new Random();

    public int findKthLargest(int[] nums, int k) {
        int target = nums.length - k, lo = 0, hi = nums.length - 1;
        while (true) {
            int p = partition(nums, lo, hi, lo + rnd.nextInt(hi - lo + 1));
            if (p == target) return nums[p];
            if (p < target) lo = p + 1; else hi = p - 1;
        }
    }

    private int partition(int[] a, int lo, int hi, int pivotIdx) {
        int pivot = a[pivotIdx];
        swap(a, pivotIdx, hi);
        int store = lo;
        for (int i = lo; i < hi; i++) if (a[i] < pivot) swap(a, i, store++);
        swap(a, store, hi);
        return store;
    }

    private void swap(int[] a, int i, int j) { int t = a[i]; a[i] = a[j]; a[j] = t; }
}
```

**Follow-up:** kth largest in a stream (703) → keep the size-k heap as state; p99 latency in monitoring → histograms/t-digest instead of exact selection.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-longest-substring', 'LeetCode 3 — Longest Substring Without Repeating Characters', 'coding', 'coding', 'medium', '["sliding-window","hash-map","string"]', 'This is a sliding window problem. I keep a left pointer and move a right pointer across the string, with a map from character to its last seen index. When the character at right was already seen inside the current window, I jump left to one past its last index, never moving left backwards. At each step the window from left to right has no repeats, so I update the max length. Each character is processed once, so it''s O of n time, and space is bounded by the alphabet size. For ASCII I can use an int array of size 128 instead of a map, which is faster.', 'https://leetcode.com/problems/longest-substring-without-repeating-characters/', 'O(n) time · O(min(n, alphabet)) space', 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given a string `s`, return the length of the longest substring that contains no repeated characters.

## Approach
Sliding window `[left, right]`; store last index of each char; on repeat, `left = max(left, last[c] + 1)`.

```java
class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] last = new int[128];
        Arrays.fill(last, -1);
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            if (last[c] >= left) left = last[c] + 1;
            last[c] = right;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

**Complexity:** O(n) time, O(1) space for a fixed alphabet (use `HashMap<Character,Integer>` for Unicode).

**Pattern:** variable-size sliding window — also used for "minimum window substring", "longest substring with at most K distinct characters".
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-lru-cache', 'LeetCode 146 — LRU Cache', 'coding', 'coding', 'medium', '["design","hash-map","linked-list"]', 'I need O of one get and put, so I combine a hash map from key to node with a doubly linked list ordered by recency. The head side is most recently used and the tail is least recently used, with sentinel head and tail nodes to avoid null checks. On get, if the key exists I move its node to the front and return the value. On put, if the key exists I update and move it to the front; otherwise I create a node, add it to the front and the map, and if size exceeds capacity I remove the node before the tail sentinel and delete it from the map. In real Java code I''d just extend LinkedHashMap with access order true and override removeEldestEntry, and for concurrency use Caffeine.', 'https://leetcode.com/problems/lru-cache/', 'O(1) per get/put · O(capacity) space', 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Design a cache with fixed `capacity` supporting `get(key)` (return value or −1) and `put(key, value)`; when full, evict the least recently used key. Both operations O(1).

## Approach
`HashMap<Integer, Node>` + doubly linked list with sentinels (most recent after `head`).

```java
class LRUCache {
    private static final class Node {
        int key, val; Node prev, next;
        Node(int k, int v) { key = k; val = v; }
    }
    private final int capacity;
    private final Map<Integer, Node> map = new HashMap<>();
    private final Node head = new Node(0, 0), tail = new Node(0, 0);

    public LRUCache(int capacity) {
        this.capacity = capacity;
        head.next = tail; tail.prev = head;
    }

    public int get(int key) {
        Node n = map.get(key);
        if (n == null) return -1;
        unlink(n); addFront(n);
        return n.val;
    }

    public void put(int key, int value) {
        Node n = map.get(key);
        if (n != null) { n.val = value; unlink(n); addFront(n); return; }
        n = new Node(key, value);
        map.put(key, n); addFront(n);
        if (map.size() > capacity) {
            Node lru = tail.prev;
            unlink(lru); map.remove(lru.key);
        }
    }

    private void unlink(Node n) { n.prev.next = n.next; n.next.prev = n.prev; }
    private void addFront(Node n) {
        n.next = head.next; n.prev = head;
        head.next.prev = n; head.next = n;
    }
}
```

**Complexity:** O(1) per op.

**Follow-ups:** thread-safety (lock striping, or Caffeine — uses W-TinyLFU, better hit rate than LRU); TTL expiry; LFU cache (LeetCode 460).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-merge-intervals', 'LeetCode 56 — Merge Intervals', 'coding', 'coding', 'medium', '["sorting","intervals"]', 'I sort the intervals by start time. Then I go through them keeping the last merged interval. If the current interval starts before or at the end of the last one, they overlap, so I extend the end to the max of both ends. Otherwise I start a new merged interval. Sorting dominates, so it''s O of n log n time, and the output takes O of n space. The edge cases are touching intervals, like one to three and three to five, which should merge, and an interval fully contained inside another, which the max handles.', 'https://leetcode.com/problems/merge-intervals/', 'O(n log n) time · O(n) space', 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an array of intervals `[start, end]`, merge all overlapping intervals and return the non-overlapping result.

```java
class Solution {
    public int[][] merge(int[][] intervals) {
        Arrays.sort(intervals, Comparator.comparingInt(a -> a[0]));
        List<int[]> out = new ArrayList<>();
        for (int[] cur : intervals) {
            if (out.isEmpty() || out.get(out.size() - 1)[1] < cur[0]) {
                out.add(cur);
            } else {
                int[] last = out.get(out.size() - 1);
                last[1] = Math.max(last[1], cur[1]);
            }
        }
        return out.toArray(new int[0][]);
    }
}
```

**Complexity:** O(n log n) time, O(n) output.

**Real-world link:** merging booking time slots, maintenance windows. **Follow-ups:** insert interval (57), meeting rooms II (253 — min-heap of end times).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-merge-k-sorted-lists', 'LeetCode 23 — Merge k Sorted Lists', 'coding', 'coding', 'hard', '["heap","linked-list","divide-and-conquer"]', 'I use a min-heap holding the current head of each list. I push all non-null heads, then repeatedly pop the smallest node, append it to the result, and push its next node if it exists. The heap never has more than k nodes, so each of the N total nodes costs log k, giving O of N log k. A dummy head node makes building the result list clean. An alternative is divide and conquer, merging lists in pairs like merge sort, with the same complexity and no extra heap. This is exactly the k-way merge used in external sorting and in LSM-tree compaction, which is a nice link to databases.', 'https://leetcode.com/problems/merge-k-sorted-lists/', 'O(N log k) time · O(k) space', 100, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Merge `k` sorted linked lists into one sorted list.

```java
class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        PriorityQueue<ListNode> heap = new PriorityQueue<>(Comparator.comparingInt(n -> n.val));
        for (ListNode head : lists) if (head != null) heap.offer(head);

        ListNode dummy = new ListNode(0), tail = dummy;
        while (!heap.isEmpty()) {
            ListNode node = heap.poll();
            tail.next = node;
            tail = node;
            if (node.next != null) heap.offer(node.next);
        }
        return dummy.next;
    }
}
```

**Complexity:** O(N log k), N = total nodes; heap O(k).

**Real-world:** k-way merge in external sort, merging sorted SSTables (LSM compaction), merging paginated results from shards (scatter-gather).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-number-of-islands', 'LeetCode 200 — Number of Islands', 'coding', 'coding', 'medium', '["graph","bfs","dfs","union-find"]', 'I treat the grid as a graph where land cells connect to adjacent land cells. I scan every cell, and when I find a land cell that isn''t visited, I increment the island count and flood-fill the whole island with BFS or DFS, marking cells as visited, either by changing them to water or with a visited array if I can''t mutate input. Every cell is visited a constant number of times, so it''s O of rows times columns. I prefer BFS with an explicit queue in Java because recursive DFS can overflow the stack on a large grid. Union-Find is an alternative, especially for the follow-up where land is added dynamically.', 'https://leetcode.com/problems/number-of-islands/', 'O(rows × cols) time and space', 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given a 2D grid of `''1''` (land) and `''0''` (water), count islands (groups of land connected horizontally/vertically).

```java
class Solution {
    private static final int[][] DIRS = {{1,0},{-1,0},{0,1},{0,-1}};

    public int numIslands(char[][] grid) {
        int rows = grid.length, cols = grid[0].length, count = 0;
        ArrayDeque<int[]> queue = new ArrayDeque<>();
        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] != ''1'') continue;
                count++;
                grid[r][c] = ''0'';
                queue.add(new int[]{r, c});
                while (!queue.isEmpty()) {
                    int[] cur = queue.poll();
                    for (int[] d : DIRS) {
                        int nr = cur[0] + d[0], nc = cur[1] + d[1];
                        if (nr >= 0 && nr < rows && nc >= 0 && nc < cols && grid[nr][nc] == ''1'') {
                            grid[nr][nc] = ''0'';
                            queue.add(new int[]{nr, nc});
                        }
                    }
                }
            }
        }
        return count;
    }
}
```

**Complexity:** O(R·C) time, O(min(R,C)) queue worst case for BFS.

**Follow-ups:** Number of Islands II (305) → Union-Find with path compression; max area of island (695).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-print-foobar-alternately', 'LeetCode 1115 — Print FooBar Alternately (concurrency)', 'coding', 'coding', 'medium', '["concurrency","semaphore","threads"]', 'Two threads call foo and bar, and the output must alternate foo bar n times. The cleanest solution uses two semaphores: the foo semaphore starts with one permit and bar with zero. The foo thread acquires foo, prints, then releases bar. The bar thread acquires bar, prints, then releases foo. That forces strict alternation with no busy waiting. Alternatives are a lock with two conditions or synchronized with wait and notifyAll in a while loop, to protect against spurious wakeups. It''s a small problem but shows that I understand happens-before, signaling, and why I''d use java util concurrent tools instead of hand-rolled volatile spinning.', 'https://leetcode.com/problems/print-foobar-alternately/', 'O(n) · two semaphores', 110, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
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
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-top-k-frequent', 'LeetCode 347 — Top K Frequent Elements', 'coding', 'coding', 'medium', '["heap","hash-map","bucket-sort"]', 'First I count frequencies with a hash map. Then there are two options. A min-heap of size k ordered by frequency: for each entry I push it and pop when the heap grows beyond k, so the heap keeps the k most frequent, O of n log k. Or bucket sort: frequencies are at most n, so I make an array of lists indexed by frequency, and walk it from the highest bucket down collecting k elements, which is O of n. In an interview I''d mention both and implement the heap since it also generalizes to streaming data. For a huge stream at scale, like trending hashtags, I''d use an approximate structure such as Count-Min Sketch with a heap.', 'https://leetcode.com/problems/top-k-frequent-elements/', 'O(n log k) with heap · O(n) with buckets', 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an integer array `nums` and `k`, return the `k` most frequent elements (any order).

```java
class Solution {
    public int[] topKFrequent(int[] nums, int k) {
        Map<Integer, Integer> freq = new HashMap<>();
        for (int n : nums) freq.merge(n, 1, Integer::sum);

        PriorityQueue<Map.Entry<Integer, Integer>> heap =
            new PriorityQueue<>(Map.Entry.comparingByValue());   // min-heap by count
        for (var e : freq.entrySet()) {
            heap.offer(e);
            if (heap.size() > k) heap.poll();
        }
        int[] res = new int[k];
        for (int i = k - 1; i >= 0; i--) res[i] = heap.poll().getKey();
        return res;
    }
}
```

### Bucket sort variant — O(n)
```java
List<Integer>[] buckets = new List[nums.length + 1];
freq.forEach((num, c) -> {
    if (buckets[c] == null) buckets[c] = new ArrayList<>();
    buckets[c].add(num);
});
// iterate buckets from high to low until k collected
```

**System-design tie-in:** "top K trending" at scale → Count-Min Sketch + heap per time window, merged in a stream processor.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-two-sum', 'LeetCode 1 — Two Sum', 'coding', 'coding', 'easy', '["hash-map","array"]', 'Brute force checks every pair, which is O of n squared. Better: walk the array once with a hash map from value to index. For each number, compute the complement, target minus the number. If the complement is already in the map, I''ve found the pair and return both indices. Otherwise I put the current number and index into the map. That''s one pass, O of n time and O of n space. I insert after checking so I don''t use the same element twice. If the array were sorted, I''d use two pointers instead for O of one extra space.', 'https://leetcode.com/problems/two-sum/', 'O(n) time · O(n) space', 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an integer array `nums` and an integer `target`, return the indices of the two numbers that add up to `target`. Exactly one solution exists; an element can''t be used twice.

## Approach
One pass with `HashMap<value, index>`: for each `x`, look up `target - x` before inserting `x`.

```java
class Solution {
    public int[] twoSum(int[] nums, int target) {
        Map<Integer, Integer> seen = new HashMap<>();
        for (int i = 0; i < nums.length; i++) {
            Integer j = seen.get(target - nums[i]);
            if (j != null) return new int[]{j, i};
            seen.put(nums[i], i);
        }
        throw new IllegalArgumentException("no solution");
    }
}
```

**Complexity:** O(n) time, O(n) space.

**Follow-ups:** sorted input → two pointers O(1) space; return all unique pairs (3Sum style) → sort + skip duplicates; stream of numbers → keep the map as state.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-valid-parentheses', 'LeetCode 20 — Valid Parentheses', 'coding', 'coding', 'easy', '["stack","string"]', 'I use a stack. For each opening bracket, I push the closing bracket I expect. For each closing bracket, the stack must not be empty and its top must equal this character, otherwise the string is invalid. At the end the stack must be empty. Pushing the expected closer avoids a separate mapping lookup. In Java I use ArrayDeque rather than the legacy Stack class, which is synchronized and extends Vector. It''s O of n time and space, and an early exit when the length is odd is a small optimization.', 'https://leetcode.com/problems/valid-parentheses/', 'O(n) time · O(n) space', 5, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given a string containing only `()[]{}`, decide if brackets are closed in the correct order and type.

```java
class Solution {
    public boolean isValid(String s) {
        if ((s.length() & 1) == 1) return false;
        Deque<Character> stack = new ArrayDeque<>();
        for (char c : s.toCharArray()) {
            switch (c) {
                case ''('' -> stack.push('')'');
                case ''['' -> stack.push('']'');
                case ''{'' -> stack.push(''}'');
                default -> {
                    if (stack.isEmpty() || stack.pop() != c) return false;
                }
            }
        }
        return stack.isEmpty();
    }
}
```

**Java note:** prefer `ArrayDeque` over `java.util.Stack` (synchronized, legacy `Vector`).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-kafka-delivery-semantics', 'Explain Kafka delivery semantics, consumer groups and how you avoid duplicate processing.', 'microservices', 'concept', 'hard', '["kafka","messaging","idempotency"]', 'A topic is split into partitions; ordering is guaranteed only within a partition, so I choose the key, like order id, to keep related events ordered. In a consumer group each partition is assigned to one consumer, so parallelism is bounded by the partition count. Delivery is at least once by default: if a consumer processes a message and crashes before committing the offset, it gets reprocessed. At most once happens if you commit before processing. Exactly once exists within Kafka using idempotent producers and transactions for read-process-write between topics, but once you touch an external database it''s back to at least once, so consumers must be idempotent, using a processed-events table or upserts. On the producer I set acks all, idempotence enabled, and handle poison messages with a retry topic and a dead letter topic so one bad message doesn''t block the partition.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Core concepts
- **Partition** = unit of ordering and parallelism. Key → partition (murmur2 hash).
- **Consumer group**: each partition → exactly one consumer in the group. Consumers > partitions → idle.
- **Offsets** committed per partition; rebalancing on join/leave (cooperative sticky assignor reduces stop-the-world).

## Semantics

| Mode | How | Risk |
|---|---|---|
| At most once | commit before processing | data loss |
| **At least once** (default practice) | process then commit | duplicates → idempotent consumer |
| Exactly once (Kafka→Kafka) | `enable.idempotence=true` + transactions + `read_committed` | only inside Kafka |

## Producer settings
```properties
acks=all
enable.idempotence=true
max.in.flight.requests.per.connection=5
min.insync.replicas=2   # topic/broker, with replication.factor=3
```

## Consumer practices
- Idempotency: `INSERT … ON CONFLICT DO NOTHING` on event id, or natural upserts.
- Poison pills: Spring Kafka `DefaultErrorHandler` + `DeadLetterPublishingRecoverer`, non-blocking retry topics.
- Lag monitoring (Burrow / consumer lag metrics), scale by partitions.
- Long processing → tune `max.poll.interval.ms` / `max.poll.records` to avoid rebalance loops.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-observability', 'How do you make a distributed system observable? Logs, metrics, traces in practice.', 'microservices', 'concept', 'medium', '["observability","opentelemetry","sre"]', 'I use the three signals together. Metrics for alerting and dashboards, especially the RED metrics, rate, errors and duration percentiles per endpoint, plus saturation like pool usage and consumer lag, exposed with Micrometer to Prometheus. Distributed traces with OpenTelemetry, propagating the trace context over HTTP and Kafka headers, so I can see where latency comes from across services. Structured JSON logs that include the trace id, so I can jump from a trace to its logs. Alerts are based on SLOs and error budgets, burn-rate alerts on user-facing symptoms, not on CPU, to avoid alert fatigue. Every alert links to a runbook. And I watch cardinality: user ids in metric labels will blow up Prometheus.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Signal | Tooling | Use |
|---|---|---|
| Metrics | Micrometer → Prometheus/Grafana | RED/USE dashboards, SLO alerts |
| Traces | OpenTelemetry (agent or Micrometer Tracing) → Tempo/Jaeger | cross-service latency, dependencies |
| Logs | JSON (Logback encoder) → Loki/ELK | details, with `traceId`/`spanId` in MDC |
| Profiles | JFR / Pyroscope | CPU & allocation hot spots |

## SLO-based alerting
- SLI: % requests < 300 ms and non-5xx. SLO: 99.9 % / 30 days → error budget 43 min.
- Multi-window burn-rate alerts (e.g. 14.4× over 1h & 5m) → page; slow burns → ticket.

## Practices
- Propagate context through async boundaries (Kafka headers, `@Async` executors, virtual threads).
- Avoid high-cardinality labels (user id, raw URL) in metrics → use exemplars to link to traces.
- Spring Boot 3: `management.tracing.sampling.probability`, `/actuator/prometheus`, `@Observed`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-outbox-pattern', 'What problem does the Transactional Outbox pattern solve, and how do you implement it?', 'microservices', 'concept', 'medium', '["outbox","kafka","consistency","cdc"]', 'It solves the dual-write problem: a service needs to update its database and publish an event, and if I do both separately, one can succeed while the other fails, so other services miss the event or see an event for a change that was rolled back. With the outbox, I write the business change and an outbox row in the same local transaction. A separate relay then publishes outbox rows to Kafka, either a poller, or better, change data capture with Debezium reading the database log. Delivery is at least once, so consumers must be idempotent, for example by storing processed event ids. I also keep events ordered per aggregate by using the aggregate id as the Kafka partition key, and clean up old outbox rows.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## The dual-write problem
```java
orderRepo.save(order);          // commits
kafka.send("orders", event);    // fails → nobody knows the order exists
```

## Outbox

```sql
CREATE TABLE outbox (
  id UUID PRIMARY KEY,
  aggregate_type TEXT, aggregate_id TEXT,
  type TEXT, payload JSONB,
  created_at TIMESTAMPTZ DEFAULT now()
);
```

```java
@Transactional
public void place(Order o) {
    orders.save(o);
    outbox.save(OutboxEvent.of("Order", o.id(), "OrderPlaced", toJson(o)));  // same tx
}
```

| Relay option | Pros | Cons |
|---|---|---|
| Polling publisher (`SELECT … FOR UPDATE SKIP LOCKED`) | simple | latency, DB load |
| **CDC (Debezium outbox event router)** | low latency, no polling | infra (Kafka Connect) |

## Consumer side (Inbox / idempotent consumer)
- `processed_events(event_id PK)` inserted in the same tx as the side effect → duplicates ignored.
- Partition key = aggregate id → per-aggregate ordering.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-resilience-patterns', 'How do you keep a microservice resilient when a downstream dependency is slow or failing?', 'microservices', 'concept', 'medium', '["resilience4j","circuit-breaker","timeouts"]', 'The first rule is timeouts on every remote call, both connect and read, because a slow dependency is worse than a dead one: it ties up threads and cascades. Then retries, but only for idempotent operations, with exponential backoff and jitter and a small max, plus a retry budget so we don''t amplify an outage. A circuit breaker opens after a failure rate threshold and fails fast, then lets a few test calls through in half-open state. Bulkheads, separate thread pools or semaphores per dependency, contain the damage. And fallbacks: cached data, default values, or graceful degradation of that feature. In Spring I use Resilience4j for this, and I monitor breaker state and latency percentiles, and test it with fault injection or chaos experiments.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Pattern | Purpose | Typical config |
|---|---|---|
| **Timeout** | bound waiting | connect 1s, read = p99 of dependency × ~1.5 |
| **Retry** | transient failures | 2–3 attempts, exp. backoff + jitter, idempotent only |
| **Circuit breaker** | fail fast, give downstream room | 50% failure over 20 calls → open 30s |
| **Bulkhead** | isolate resources | semaphore / pool per dependency |
| **Rate limiter** | protect downstream | per-client quotas |
| **Fallback** | degrade gracefully | cache, default, queue for later |

```java
@CircuitBreaker(name = "pricing", fallbackMethod = "cachedPrice")
@Retry(name = "pricing")
@TimeLimiter(name = "pricing")
public CompletableFuture<Price> price(String sku) { ... }

private CompletableFuture<Price> cachedPrice(String sku, Throwable t) {
    return CompletableFuture.completedFuture(priceCache.getOrDefault(sku, Price.unavailable()));
}
```

**Retry storm math:** 3 layers × 3 retries = 27× load on the failing service → retry at one layer only, use retry budgets.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-saga-pattern', 'Orchestration vs choreography sagas — how do you choose?', 'microservices', 'concept', 'hard', '["saga","distributed-transactions"]', 'A saga is a sequence of local transactions with compensating actions instead of a distributed two-phase commit. In choreography, each service listens to events and reacts, so there''s no central coordinator, which is loosely coupled and works well for simple flows with few steps. But as the flow grows it becomes hard to see and debug, with cyclic event dependencies. In orchestration, a central orchestrator, often a state machine or a workflow engine like Temporal or Camunda, tells each service what to do and handles timeouts and compensations. I use orchestration for core, multi-step business flows like checkout or onboarding where visibility matters, and choreography for side effects like notifications or analytics. Either way, steps must be idempotent and compensations must be designed up front, including semantic ones like issuing a refund rather than deleting a record.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Choreography | Orchestration |
|---|---|---|
| Control | distributed, event-driven | central orchestrator |
| Coupling | services know events | orchestrator knows services |
| Visibility | low (need tracing) | high (state per instance) |
| Complexity growth | explodes with steps | linear |
| Tools | Kafka events | Temporal, Camunda, AWS Step Functions, custom state machine |

## Design rules
- Every step **idempotent**; every forward step has a **compensation** (semantic undo: refund, release, cancel).
- Pivot transaction: after it, only forward recovery (retry until success).
- Timeouts per step; saga state persisted.
- Isolation is lacking → countermeasures: semantic locks (`PENDING` status), commutative updates, re-reading values.

```java
// Temporal-style orchestration (sketch)
public void checkout(Order o) {
    var saga = new Saga(new Saga.Options.Builder().build());
    try {
        inventory.reserve(o);    saga.addCompensation(inventory::release, o);
        payment.authorize(o);    saga.addCompensation(payment::voidAuth, o);
        orders.confirm(o);
    } catch (ActivityFailure e) {
        saga.compensate();
        throw e;
    }
}
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-service-boundaries', 'How do you decide service boundaries? When is a monolith the better choice?', 'microservices', 'concept', 'medium', '["ddd","architecture","modular-monolith"]', 'I draw boundaries around business capabilities and bounded contexts from domain-driven design, where a team can own the data and change it independently. Signals of a good boundary: high cohesion inside, few synchronous calls across, and its own database. Signs of a bad split are chatty calls, shared databases, and features that always need coordinated deploys across services, which is a distributed monolith. For a new product or a small team I''d start with a modular monolith: clear modules with enforced boundaries, for example with Spring Modulith or ArchUnit, one deployable, simple transactions. Then extract a service when there''s a real reason: independent scaling, a different release cadence, team autonomy, or fault isolation. Microservices trade code complexity for operational complexity, so the organization needs the platform maturity to support them.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Heuristics for boundaries
- Bounded contexts (ubiquitous language changes → boundary), business capabilities.
- **Data ownership**: one service owns writes; others get events / read models.
- Conway''s law: align with team structure (team topologies).
- Minimize synchronous chains; prefer async events across contexts.

## Distributed monolith smells
Shared DB schema · lock-step deployments · long synchronous call chains · shared domain libraries with business logic.

## Modular monolith first

| Modular monolith | Microservices |
|---|---|
| one deploy, local transactions | independent deploy/scale |
| cheap refactoring across modules | strong isolation, polyglot |
| needs discipline (ArchUnit, Spring Modulith) | needs platform: CI/CD, observability, service mesh, on-call |

**Strangler fig** to migrate: route traffic via gateway, extract one capability at a time, sync data with CDC until cut-over.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-caching-strategy', 'How do you design a caching layer? Discuss strategies, invalidation and failure modes.', 'system-design', 'concept', 'medium', '["caching","redis","consistency"]', 'The default pattern is cache-aside: read from Redis, on a miss read the database and populate the cache with a TTL. On writes I update the database and then delete the cache key rather than updating it, which avoids races that leave stale values. Write-through and write-behind exist, but write-behind risks data loss. The hard parts are failure modes. Cache stampede, when a hot key expires and thousands of requests hit the database at once: I use request coalescing or a lock per key, and early probabilistic refresh. Cache penetration, requests for keys that don''t exist: cache the null result briefly or use a bloom filter. Avalanche, many keys expiring together: add jitter to TTLs. And I always decide explicitly how stale data is allowed to be, since a cache trades consistency for latency.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Patterns

| Pattern | Read | Write | Note |
|---|---|---|---|
| **Cache-aside** | app checks cache → DB on miss | write DB → **delete** key | default |
| Read-through | cache loads from DB | — | library-managed |
| Write-through | — | write cache + DB synchronously | consistent, slower writes |
| Write-behind | — | write cache, flush async | fast, risk of loss |

## Failure modes

| Problem | Mitigation |
|---|---|
| **Stampede** (hot key expires) | single-flight / per-key lock, stale-while-revalidate, probabilistic early expiry |
| **Penetration** (non-existent keys) | cache negative results short TTL, bloom filter |
| **Avalanche** (mass expiry / Redis down) | TTL jitter, multi-level cache (Caffeine L1 + Redis L2), circuit breaker |
| Hot key | local L1 cache, key replication |
| Inconsistency | delete-after-write, CDC-driven invalidation (Debezium), versioned keys |

```java
@Cacheable(cacheNames = "product", key = "#id", sync = true)  // sync=true → single-flight per key
public ProductView get(long id) { ... }
```

**Senior signal:** state the staleness budget per data type (prices: seconds; catalog: minutes) and measure hit ratio.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-design-ecommerce-checkout', 'Design the checkout flow of an e-commerce platform (order, payment, inventory).', 'system-design', 'concept', 'hard', '["saga","payments","idempotency","consistency"]', 'Checkout spans order, inventory and payment services, so I can''t use one database transaction. I''d use a saga. The order service creates the order in pending state, then inventory reserves stock with a time-limited reservation, then payment authorizes the card through the payment provider. If everything succeeds, the order is confirmed and payment is captured later at shipping. If a step fails, compensating actions run, like releasing the reservation or voiding the authorization. Every call carries an idempotency key, because clients and the payment provider retry. Events are published with the transactional outbox so state changes and messages can''t diverge. I''d use orchestration for checkout because the flow is business-critical and easier to observe in one place, and a reconciliation job compares our payment records with the provider''s daily.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
sequenceDiagram
  participant C as Client
  participant O as Order (orchestrator)
  participant I as Inventory
  participant P as Payment
  C->>O: POST /checkout (Idempotency-Key)
  O->>O: create order PENDING (+ outbox)
  O->>I: reserve items (TTL 15 min)
  I-->>O: reserved
  O->>P: authorize amount
  alt authorized
    P-->>O: ok
    O->>O: CONFIRMED
  else declined / timeout
    P-->>O: fail
    O->>I: release reservation (compensate)
    O->>O: CANCELLED
  end
```

## Key points
- **Idempotency-Key** header persisted with response → safe client retries; pass idempotency keys to PSP.
- **Outbox** + CDC/poller → exactly-once *effect* with at-least-once delivery; consumers dedupe.
- **Inventory**: reservation with expiry; atomic conditional decrement; oversell guard.
- **Payment**: authorize → capture; handle "unknown" outcome (timeout) by querying PSP status, never blindly retry a charge.
- **Orchestration vs choreography**: orchestration for core checkout (visibility, timeouts), choreography for side effects (email, loyalty).
- **Reconciliation** job vs PSP settlement reports.
- Observability: trace id across services; state machine per order.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-notification-system', 'Design a notification system (email, SMS, push) that sends millions of messages per day.', 'system-design', 'concept', 'medium', '["queues","kafka","idempotency"]', 'Producers like the order service call a notification API or publish an event. The notification service validates the request, checks user preferences and opt-outs, renders a template, and puts a message on a per-channel queue, for example Kafka topics for email, SMS and push. Channel workers consume and call third-party providers like SES, Twilio or FCM, with retries and exponential backoff, a dead letter queue for permanent failures, and circuit breakers per provider with failover to a backup provider. Each notification has an idempotency key so retries don''t send duplicates, and we store status for tracking and delivery receipts. Rate limiting per user prevents spamming, and priority queues keep OTP codes fast even when a marketing campaign is flooding the system.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart LR
  S[Services] -->|event / API| N[Notification service]
  N --> P[(Preferences & templates)]
  N --> Q1[[email topic]] & Q2[[sms topic]] & Q3[[push topic]]
  Q1 --> W1[Email workers] --> SES
  Q2 --> W2[SMS workers] --> Twilio
  Q3 --> W3[Push workers] --> FCM/APNs
  W1 & W2 & W3 --> L[(Delivery log)]
  W1 & W2 & W3 -. failures .-> DLQ[[DLQ]]
```

## Key decisions
- **Priority separation**: transactional (OTP, receipts) vs marketing on different topics/consumer groups.
- **Idempotency**: `notificationId` dedupe store (Redis `SET NX` with TTL) → at-least-once delivery without duplicates.
- **Retries**: exponential backoff + jitter; retry topics; DLQ + replay tooling.
- **Provider resilience**: circuit breaker per provider, failover, provider rate limits.
- **User experience**: preferences, quiet hours, per-user rate limits, unsubscribe compliance.
- **Scale**: stateless workers scale with partitions; template rendering cached.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-rate-limiter', 'Design a distributed rate limiter for an API gateway.', 'system-design', 'concept', 'hard', '["rate-limiting","redis","gateway"]', 'I''d first agree on what to limit: per user, per API key or per IP, and per endpoint, with limits like a hundred requests per minute. For the algorithm I usually pick token bucket, because it allows short bursts while enforcing an average rate, or sliding window counter for smoother limits. For a distributed setup with many gateway instances, the state lives in Redis, and I update it atomically with a Lua script so read and write happen in one step. Keys have a TTL so memory stays bounded. When over the limit I return 429 with Retry-After and rate limit headers. For resilience, if Redis is down I fail open with a local in-memory limiter, so the limiter never takes the whole API down. For very high traffic I can do local pre-aggregation and sync to Redis periodically, trading a bit of accuracy for latency.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Algorithms

| Algorithm | Pros | Cons |
|---|---|---|
| Fixed window counter | simple | 2× burst at window edges |
| Sliding window log | exact | memory per request |
| **Sliding window counter** | smooth, O(1) memory | approximate |
| **Token bucket** | allows bursts, simple | 2 values per key |
| Leaky bucket | smooth output | adds queueing latency |

## Token bucket in Redis (atomic Lua)

```lua
-- KEYS[1]=bucket, ARGV: capacity, refill_per_sec, now_ms
local b = redis.call(''HMGET'', KEYS[1], ''tokens'', ''ts'')
local cap, rate, now = tonumber(ARGV[1]), tonumber(ARGV[2]), tonumber(ARGV[3])
local tokens = tonumber(b[1]) or cap
local ts = tonumber(b[2]) or now
tokens = math.min(cap, tokens + (now - ts) / 1000 * rate)
local allowed = tokens >= 1
if allowed then tokens = tokens - 1 end
redis.call(''HSET'', KEYS[1], ''tokens'', tokens, ''ts'', now)
redis.call(''PEXPIRE'', KEYS[1], math.ceil(cap / rate * 1000))
return allowed and 1 or 0
```

## Design points
- Placement: API gateway / sidecar; key = `tenant:{id}:{route}`.
- Response: `429` + `Retry-After`, `RateLimit-Limit/Remaining/Reset` headers.
- Redis Cluster: hash tags to keep a key on one shard; ~1 ms hop.
- Failure: **fail open** with local limiter (Bucket4j / Resilience4j) + alert.
- Multi-region: per-region limits or async global sync (accept small overshoot).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-url-shortener', 'Design a URL shortener (like bit.ly) handling 100M new URLs per month.', 'system-design', 'concept', 'medium', '["system-design","hashing","caching"]', 'I''d clarify requirements first: create short links, redirect with low latency, optional custom aliases and expiry, and analytics. A hundred million writes a month is about forty writes a second, and reads are maybe a hundred times more, so around four thousand redirects per second, read-heavy. For the key, I''d generate a unique sixty-four-bit ID, from a range allocator or a Snowflake-style generator, and base62 encode it, which gives seven characters and avoids collision checks. Storage is a simple key-value lookup, so DynamoDB, Cassandra, or a sharded Postgres works. Redirects go through a CDN and a Redis cache since popular links are hot. I''d return 302 if we need analytics, and publish click events to Kafka asynchronously so the redirect path stays fast.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## 1. Requirements & estimates
- Functional: shorten, redirect, custom alias, expiry, click analytics.
- Writes: 100M/month ≈ **40/s** (peak ×10). Reads 100:1 ≈ **4k/s**.
- Storage: 100M × 12 months × 5 yrs × ~500 B ≈ **3 TB**.
- Key space: base62, 7 chars = 62⁷ ≈ 3.5 trillion.

## 2. Key generation

| Option | Notes |
|---|---|
| Hash(URL) + truncate | collisions → check & retry; same URL → same code |
| **Counter/ID + base62** | no collisions; use range allocation per node (ZooKeeper/DB sequence blocks) or Snowflake |
| Pre-generated key service | fast; must avoid double hand-out |

## 3. Architecture

```mermaid
flowchart LR
  C[Client] --> CDN --> LB[Load balancer] --> API[Shortener service]
  API --> R[(Redis cache)]
  API --> DB[(KV store: code → url)]
  API -- click events --> K[[Kafka]] --> A[Analytics consumers] --> OLAP[(ClickHouse)]
```

- Redirect: cache-aside in Redis (LRU), CDN for hottest links.
- **301 vs 302**: 301 is cached by browsers (less load, lose analytics); 302 keeps analytics.
- Abuse: rate limit creation, malware URL scanning.
- Expiry: TTL attribute in store + lazy check on read.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-bean-lifecycle-scopes', 'Describe the Spring bean lifecycle and scopes. How do you inject a prototype into a singleton?', 'spring', 'concept', 'medium', '["ioc","beans","lifecycle"]', 'Spring reads bean definitions, instantiates the bean, injects dependencies, calls aware callbacks, then BeanPostProcessors run before and after initialization, and that''s where proxies for transactions and AOP are created. Then init methods like PostConstruct run, and on shutdown PreDestroy. Scopes: singleton is the default, one per context; prototype is a new instance per lookup; and web scopes like request and session. If I inject a prototype into a singleton directly, I get only one instance at creation time. To get a fresh one each time I inject an ObjectProvider and call getObject, or use a lookup method or a scoped proxy. I prefer constructor injection: it makes dependencies explicit, final, and easy to test, and circular dependencies fail fast, which is a design smell anyway.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Lifecycle
1. Bean definition (component scan / `@Bean` / auto-configuration conditions)
2. Instantiate (constructor injection)
3. Populate properties (field/setter injection)
4. `*Aware` callbacks
5. `BeanPostProcessor.postProcessBeforeInitialization`
6. `@PostConstruct` → `InitializingBean.afterPropertiesSet` → `initMethod`
7. `BeanPostProcessor.postProcessAfterInitialization` ← **AOP proxies created here**
8. Ready … `@PreDestroy` → `DisposableBean` → `destroyMethod`

## Scopes
`singleton` (default) · `prototype` · `request` · `session` · `application` · `websocket`.

```java
@Service
class ReportService {
    private final ObjectProvider<ReportBuilder> builders;   // ReportBuilder is @Scope("prototype")
    ReportService(ObjectProvider<ReportBuilder> builders) { this.builders = builders; }
    Report build() { return builders.getObject().withDefaults().build(); }
}
```

- Singletons must be **stateless** or thread-safe.
- Spring does not call destroy callbacks for prototypes.
- Circular deps with constructor injection fail (Boot 2.6+ forbids them by default) → refactor.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-boot-autoconfiguration', 'How does Spring Boot auto-configuration work? How would you write a custom starter?', 'spring', 'concept', 'medium', '["spring-boot","autoconfiguration","starter"]', 'At SpringBootApplication includes EnableAutoConfiguration, which loads the classes listed in the AutoConfiguration dot imports file of every jar on the classpath. Each auto-configuration class is guarded by conditions, like ConditionalOnClass, ConditionalOnMissingBean and ConditionalOnProperty, so it only creates beans when the library is present and I haven''t defined my own. That''s why defining my own DataSource bean makes Boot back off. To debug I run with dash dash debug to get the conditions evaluation report, or use the actuator conditions endpoint. A custom starter is an autoconfigure module with a configuration class, typed ConfigurationProperties, conditions and the imports file, plus a starter module that just pulls dependencies. We used this to standardize logging, tracing and HTTP client settings across forty services.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Mechanism
- `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` (Boot 2.7+/3; replaces `spring.factories`).
- Conditions: `@ConditionalOnClass`, `@ConditionalOnMissingBean`, `@ConditionalOnProperty`, `@ConditionalOnWebApplication`…
- Ordering: `@AutoConfiguration(after = DataSourceAutoConfiguration.class)`.
- Debug: `--debug` → *CONDITIONS EVALUATION REPORT*; `/actuator/conditions`.

## Custom starter

```java
@AutoConfiguration
@ConditionalOnClass(RestClient.class)
@EnableConfigurationProperties(AcmeHttpProperties.class)
public class AcmeHttpAutoConfiguration {
    @Bean
    @ConditionalOnMissingBean
    RestClient acmeRestClient(AcmeHttpProperties props, RestClient.Builder b) {
        return b.baseUrl(props.baseUrl())
                .requestInterceptor(new CorrelationIdInterceptor())
                .build();
    }
}

@ConfigurationProperties("acme.http")
public record AcmeHttpProperties(String baseUrl, Duration timeout) {}
```

```
# src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports
com.acme.http.AcmeHttpAutoConfiguration
```

Test with `ApplicationContextRunner` (fast, no full context).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-jpa-n-plus-one', 'What is the N+1 query problem in JPA/Hibernate and how do you fix it?', 'spring', 'concept', 'medium', '["jpa","hibernate","performance"]', 'N plus one happens when I load a list of N entities with one query, then touching a lazy association on each one triggers another query per entity. Like loading a hundred orders and then a hundred queries for their customers. I detect it with SQL logging or Hibernate statistics in tests, or with an APM tool counting queries per request. Fixes: a fetch join in JPQL, an EntityGraph on the repository method, or batch fetching with default batch fetch size so Hibernate loads associations in IN clauses. For read-heavy endpoints I often skip entities and use DTO projections that select exactly the columns I need. I keep associations lazy by default, because eager to-one mappings cause hidden N plus ones too, and I''m careful with fetch joins on collections plus pagination, since Hibernate paginates in memory.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
// ❌ 1 + N
List<Order> orders = orderRepo.findAll();
orders.forEach(o -> o.getCustomer().getName());  // lazy load per order

// ✅ fetch join
@Query("select o from Order o join fetch o.customer where o.status = :s")
List<Order> findWithCustomer(@Param("s") Status s);

// ✅ entity graph
@EntityGraph(attributePaths = {"customer", "lines"})
List<Order> findByStatus(Status s);

// ✅ DTO projection (best for read APIs)
@Query("select new com.acme.OrderView(o.id, c.name, o.total) from Order o join o.customer c")
List<OrderView> findViews();
```

```yaml
spring.jpa.properties.hibernate.default_batch_fetch_size: 50   # IN (...) batches
```

## Gotchas
- `join fetch` on a **collection** + `Pageable` → `HHH90003004: firstResult/maxResults specified with collection fetch; applying in memory`. Paginate IDs first, then fetch.
- Two bag (`List`) collections fetched together → `MultipleBagFetchException` → use `Set` or separate queries.
- `FetchType.EAGER` on `@ManyToOne` (default!) → set `LAZY` explicitly.
- Detect in tests: assert query count (e.g. datasource-proxy, Hypersistence utils).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-security-jwt', 'How would you secure a Spring Boot REST API with OAuth2 / JWT?', 'spring', 'concept', 'medium', '["security","jwt","oauth2"]', 'I''d make the service an OAuth2 resource server. Users authenticate with an identity provider like Keycloak or Auth0, which issues a signed JWT access token. Spring Security validates the signature using the provider''s JWKS endpoint, checks expiry, issuer and audience, and maps scopes or roles to authorities. Authorization is enforced with request matchers in the SecurityFilterChain and method security like PreAuthorize for business rules such as owning a resource. I keep access tokens short-lived, use refresh tokens on the client side only, never put sensitive data in the JWT since it''s only signed, not encrypted, and for service-to-service calls I use client credentials or mTLS. Revocation is the weakness of JWTs, so short expiry plus a denylist for critical cases.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://auth.example.com/realms/shop   # discovers JWKS
          audiences: orders-api
```

```java
@Bean
SecurityFilterChain api(HttpSecurity http) throws Exception {
    return http
        .csrf(AbstractHttpConfigurer::disable)            // stateless API, no cookies
        .sessionManagement(s -> s.sessionCreationPolicy(STATELESS))
        .authorizeHttpRequests(a -> a
            .requestMatchers("/actuator/health/**").permitAll()
            .requestMatchers(HttpMethod.POST, "/orders").hasAuthority("SCOPE_orders:write")
            .anyRequest().authenticated())
        .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))
        .build();
}

@PreAuthorize("@orderAccess.isOwner(#id, authentication)")
public Order get(UUID id) { ... }
```

| Concern | Practice |
|---|---|
| Token lifetime | access 5–15 min, refresh rotation |
| Algorithms | RS256/ES256 (asymmetric), reject `none` |
| Revocation | short TTL + denylist (`jti`) in Redis for critical flows |
| Service-to-service | client credentials grant or mTLS (service mesh) |
| Common OWASP | IDOR (check ownership!), mass assignment, rate limiting |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-transactional-pitfalls', 'How does @Transactional work, and what are its most common pitfalls?', 'spring', 'concept', 'hard', '["transactions","aop","proxy"]', 'At Transactional is implemented with an AOP proxy: when a call goes through the proxy, Spring opens a transaction through the transaction manager, binds the connection to the thread, and commits or rolls back when the method returns. The pitfalls follow from that. Self-invocation, calling a transactional method from another method in the same class, bypasses the proxy, so no transaction. It only works on public methods by default. It rolls back only on unchecked exceptions unless I set rollbackFor. Propagation REQUIRED joins the existing transaction, while REQUIRES_NEW suspends it and uses a second connection, which can exhaust the pool. And long transactions that call remote APIs hold DB connections and locks, so I keep HTTP calls outside the transaction and use the outbox pattern for events.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Mechanism
Proxy (JDK dynamic or CGLIB) → `TransactionInterceptor` → `PlatformTransactionManager.getTransaction()` → connection bound to `ThreadLocal` → method → commit/rollback.

## Pitfalls

| Pitfall | Why | Fix |
|---|---|---|
| `this.save()` inside same bean | bypasses proxy | move to another bean / self-inject |
| `private`/`final` methods | can''t be proxied | public method on Spring bean |
| Checked exception → commit | default rollback = `RuntimeException` + `Error` | `@Transactional(rollbackFor = Exception.class)` |
| Catch & swallow inside | tx marked rollback-only → `UnexpectedRollbackException` | rethrow or handle at boundary |
| `REQUIRES_NEW` in a loop | second connection per call → pool exhaustion | batch or redesign |
| Remote calls inside tx | holds connection & row locks | call outside; outbox for events |
| `@Async` / new thread | tx is thread-bound | open tx inside the async method |
| `readOnly = true` misunderstood | hint only (flush mode, replica routing) | |

```java
@Transactional
public void placeOrder(Cmd cmd) {
    orderRepo.save(order);
    outboxRepo.save(OrderPlaced.from(order)); // same tx → reliable publish later
}
```

**Isolation:** default = DB default (Postgres READ COMMITTED, MySQL REPEATABLE READ).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-webflux-vs-mvc', 'Spring MVC vs WebFlux — when would you choose reactive?', 'spring', 'concept', 'medium', '["webflux","reactive","mvc"]', 'Spring MVC is thread-per-request on a servlet container: simple, easy to debug, works with JDBC and JPA. WebFlux is non-blocking on Netty with a few event-loop threads and Reactor types, Mono and Flux. It shines when you have very high concurrency with lots of waiting on IO, streaming like server-sent events, or a gateway that fans out to many services, and when the whole stack is non-blocking, including R2DBC or reactive clients. The cost is complexity: harder debugging, stack traces, context propagation, and one blocking call on the event loop hurts everyone. Since Java 21, virtual threads with Spring MVC give most of the scalability benefits with simple blocking code, so today I''d default to MVC plus virtual threads and pick WebFlux for streaming or gateway-style workloads.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Spring MVC | Spring WebFlux |
|---|---|---|
| Model | thread-per-request (blocking) | event loop (non-blocking) |
| Server | Tomcat/Jetty/Undertow | Netty (or servlet 3.1+) |
| Data access | JDBC/JPA | R2DBC, reactive Mongo/Redis |
| Debuggability | simple stack traces | needs `checkpoint()`, Hooks, BlockHound |
| Backpressure | n/a | built-in (Reactive Streams) |
| Best for | CRUD services, most business apps | gateways, streaming/SSE, massive fan-out |

## With Java 21
`spring.threads.virtual.enabled=true` → MVC handles thousands of concurrent blocking requests cheaply. Remaining reasons for WebFlux: streaming, backpressure, already-reactive ecosystem (Spring Cloud Gateway).

```java
// never do this on the event loop
Mono.fromCallable(() -> jdbcTemplate.query(...))
    .subscribeOn(Schedulers.boundedElastic());   // if you must wrap blocking code
```
');
