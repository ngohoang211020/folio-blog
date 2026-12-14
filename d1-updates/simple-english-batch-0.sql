-- Auto-generated D1 content update

UPDATE interview_questions SET title = 'What causes a deadlock, how do you detect it, and how do you prevent it?', spoken_answer = 'A deadlock happens when a group of threads each hold a resource and wait for a resource that another thread in the group holds. So nobody can ever make progress. Formally, you need all four Coffman conditions. They are mutual exclusion, hold and wait, no preemption, and a circular wait. The classic production case is a money transfer. Thread one locks account A and then B. Thread two locks B and then A. To detect it in the JVM, I take a thread dump with jcmd Thread dot print. The JVM itself prints "Found one Java-level deadlock" with the exact lock cycle. And ThreadMXBean find deadlocked threads lets a health check report it. To prevent it, I break one condition, usually the circular wait. I take locks in a global order, for example by account id. When ordering is not possible, I use tryLock with a timeout and back off with jitter. I keep critical sections small. And I never call foreign code, do I/O, or call another service while I hold a lock. Databases deadlock too. The engine kills one transaction. So the application must retry it in an idempotent way, and it should update rows in a consistent primary key order.', content = '## TL;DR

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

What if you have no natural key? The *Java Concurrency in Practice* trick is to order by `System.identityHashCode`. Then you use a **tie-breaking lock** for the rare case where two hashes collide. Today, it''s better to give the object a real id.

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
6. **Distributed deadlock**: service A holds a Redis lock and calls B. B tries to take a lock that A''s caller holds. No JVM can see this cycle. Only lock TTLs and request timeouts save you.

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

A caveat: `findDeadlockedThreads` walks through all threads. So run it on demand or every few minutes, not on every liveness probe. Also, don''t connect it blindly to the Kubernetes **liveness** probe. A restart destroys the evidence. Take a dump first, then restart.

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
' WHERE slug = 'conc-deadlock';
UPDATE interview_questions SET title = 'The Dual-Write Problem: a service commits to its DB, then crashes before publishing to Kafka. How do you fix it without 2PC?', spoken_answer = 'The root problem is two writes into two systems, the database and Kafka, with no shared transaction. If I commit and then crash before I publish, the event is lost. Downstream services never learn about the payment. If I publish first and the transaction then rolls back, I''ve announced something that never happened. Putting the Kafka send inside a Transactional method doesn''t help, because the send is not rolled back with the database. Two-phase commit would solve it on paper. But it''s slow, it blocks on the coordinator, and Kafka doesn''t take part in XA anyway. The standard answer is the transactional outbox. In the same local transaction, I write the business change and an event row into an outbox table. So either both exist or neither does. A separate relay then publishes those rows. The best relay is CDC. That means Debezium reads the Postgres write-ahead log with its outbox event router. It has low latency and adds no polling load. The simpler option is a poller that selects batches with FOR UPDATE SKIP LOCKED. Either way, the guarantee is at-least-once. So consumers have to be idempotent. Usually that means an inbox table of processed event ids, written in the same transaction as the side effect. And I key events by aggregate id, so ordering per entity holds.', content = '## TL;DR

Say one operation must change **state in a database** and also **tell the world through a broker**. That is a dual write. There is no shared transaction between the two. So any crash, timeout, or rollback between the two writes leaves them out of sync. You get lost events or phantom events. The fix is to turn two writes into **one local write**: the business row plus an outbox row, in the same transaction. Then you move publishing into an async relay that can retry. You give up the dream of exactly-once. In return, you get **at-least-once delivery plus idempotent consumers**. In distributed systems, that is the practical meaning of "effectively once".

## Why the naive approaches fail

| Approach | Failure mode |
|---|---|
| Commit DB, then send to Kafka | A crash, deploy, or broker outage between the two: **lost event** |
| Send to Kafka, then commit DB | A constraint violation or rollback after the send: **phantom event** |
| `kafkaTemplate.send()` inside `@Transactional` | The send is not part of the DB transaction, so you still get phantom or lost events |
| `@TransactionalEventListener(AFTER_COMMIT)` then send | Better ordering, but a crash after commit still loses the event |
| 2PC / XA | A blocking protocol, the coordinator is a single point of failure, and Kafka doesn''t support XA |
| Kafka transactions | Atomic only across Kafka partitions and consumer offsets, not your database |

```mermaid
sequenceDiagram
  participant S as Payment service
  participant DB as PostgreSQL
  participant K as Kafka
  S->>DB: INSERT payment, COMMIT
  Note over S: pod OOM-killed here
  S--xK: PaymentCompleted never sent
  Note over DB,K: DB says paid, nobody downstream knows
```

## The transactional outbox

```mermaid
flowchart LR
  API["POST /payments"] --> TX["Local transaction"]
  TX --> P[("payments")]
  TX --> O[("outbox")]
  O --> R["Relay: Debezium or poller"]
  R --> K[["Kafka: payment.events"]]
  K --> C["Consumer + inbox table"]
```

### Schema

```sql
CREATE TABLE outbox (
    id             UUID PRIMARY KEY,
    aggregatetype  TEXT        NOT NULL,   -- routes to topic, e.g. "payment"
    aggregateid    TEXT        NOT NULL,   -- Kafka key: preserves per-entity order
    type           TEXT        NOT NULL,   -- "PaymentCompleted"
    payload        JSONB       NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

These column names match what Debezium''s outbox event router expects by default. That saves you some configuration.

### Writing it (Spring Boot 3)

```java
@Service
@RequiredArgsConstructor
public class PaymentService {
    private final PaymentRepository payments;
    private final OutboxRepository outbox;
    private final ObjectMapper json;

    @Transactional
    public PaymentId pay(PayCommand cmd) {
        Payment p = payments.save(Payment.capture(cmd));
        outbox.save(new OutboxEvent(
                UUID.randomUUID(),
                "payment",
                p.id().toString(),
                "PaymentCompleted",
                json.valueToTree(new PaymentCompleted(p.id(), p.orderId(), p.amount()))));
        return p.id();   // both rows commit together, or neither does
    }
}
```

The request path never touches a Kafka client. So the API stays available even when Kafka is down. Events pile up in the outbox and drain when Kafka comes back.

## Relay options

### Option A: CDC with Debezium (preferred at scale)

CDC means change data capture. Debezium''s PostgreSQL connector reads the WAL through a logical replication slot (the `pgoutput` plugin). It sees the committed insert into `outbox`. Then the `EventRouter` single message transform turns that row into a Kafka record. The topic comes from `aggregatetype`, the key from `aggregateid`, and the value from `payload`.

```properties
connector.class=io.debezium.connector.postgresql.PostgresConnector
plugin.name=pgoutput
table.include.list=public.outbox
transforms=outbox
transforms.outbox.type=io.debezium.transforms.outbox.EventRouter
transforms.outbox.route.topic.replacement=${routedByValue}.events
```

What you get: latency in the tens of milliseconds, no polling queries, and strict commit order. What it costs to run: a Kafka Connect cluster, and you must watch the replication slot. If the connector stalls, Postgres keeps the WAL around, and that can fill the disk. Alert on slot lag (`pg_replication_slots` and `pg_wal_lsn_diff`). The rows only need to reach the WAL. So you can delete them right after insert, or partition the table by day and drop old partitions.

### Option B: polling publisher

```java
@Scheduled(fixedDelay = 200)
@Transactional
public void relay() {
    List<OutboxEvent> batch = outbox.lockBatch(100);  // see query below
    for (OutboxEvent e : batch) {
        kafka.send(e.topic(), e.aggregateId(), e.payload().toString()).join(); // wait for ack
    }
    outbox.deleteAll(batch);   // delete only after Kafka acked (acks=all)
}
```

```sql
SELECT * FROM outbox
ORDER BY created_at
LIMIT 100
FOR UPDATE SKIP LOCKED;
```

`SKIP LOCKED` lets several relay instances work in parallel without blocking each other. There are two caveats. First, if the relay sends and then crashes before deleting, the batch gets sent again. So expect duplicates. Second, with many pollers, strict ordering per aggregate only holds if one relay handles a given aggregate. For example, you can partition outbox rows by a hash of `aggregateid`. For the producer, set `acks=all` and `enable.idempotence=true` (the default since Kafka 3.0). This avoids broker-level duplicates from producer retries.

| Aspect | Debezium CDC | Polling publisher |
|---|---|---|
| Latency | ~tens of ms | The poll interval |
| DB load | Reads the WAL, so very small | Repeated queries, needs an index on `created_at` |
| Ordering | Commit order | Per relay; needs care with many relays |
| Infra | Kafka Connect, slot monitoring | Just the app |
| Good for | High volume, many services | Small teams, low volume |

## The consumer side: idempotency (inbox)

At-least-once means duplicates *will* happen. They come from relay retries, consumer rebalances before the offset commit, and redeliveries after crashes.

```java
@KafkaListener(topics = "payment.events", groupId = "shipping")
@Transactional
public void on(ConsumerRecord<String, String> rec) {
    UUID eventId = UUID.fromString(new String(rec.headers().lastHeader("id").value()));
    // INSERT ... ON CONFLICT DO NOTHING returns 0 rows if already processed
    if (inbox.tryInsert(eventId) == 0) return;
    shipments.createFor(parse(rec.value()));   // same DB transaction as the inbox insert
}
```

You have other options besides an inbox table. One is natural idempotency: upsert by business key, or "set status to SHIPPED" instead of "increment". Another is a version check that ignores older events.

## Production story

An order service published `OrderPlaced` right after the JPA commit. During a rolling upgrade of the Kafka brokers, sends failed for about 90 seconds. The code logged the error and moved on. About 1,200 orders were paid but never reached the warehouse. Finance found the gap two days later, in a nightly reconciliation. The team added an outbox with Debezium. They backfilled the missing events from the orders table. They also added an hourly reconciliation check that compares order counts with downstream shipment counts. Since then, a Kafka outage only delays fulfilment. It no longer drops orders silently.

## Common follow-ups

- **"Can Kafka transactions solve this?"** Only for read-process-write flows that stay inside Kafka (consume, produce, and commit offsets atomically). Once an external database is involved, you''re back to outbox and inbox.
- **"What about listen-to-yourself / event sourcing?"** You write only the event to Kafka. Then your own service consumes it to update the DB. That works. But your own reads become eventually consistent, and Kafka becomes the source of truth.
- **"Is there an outbox without a table?"** On Postgres, `pg_logical_emit_message` writes a message straight into the WAL inside the transaction. Debezium can capture it. It saves table maintenance, but it only works on Postgres.
- **"How big should the payload be?"** Carry what consumers need (event-carried state transfer). But avoid huge blobs. Kafka''s default max message size is about 1 MB.
- **"Ordering across aggregates?"** It is not guaranteed, and you rarely need it. Ordering per aggregate, through the key, is the realistic contract.

## Pitfalls

- Deleting outbox rows before Kafka acknowledges the send.
- Using the auto-increment id as the event id. Consumers need a stable, globally unique id.
- Forgetting the outbox in a second code path (a batch job, an admin endpoint) that changes the same data.
- Letting a replication slot stall unnoticed until the disk fills.
- Assuming "exactly-once" and writing consumers that are not idempotent (for example, `balance = balance + amount`).
- Ignoring schema evolution of `payload`. It is a public contract, like any API.
' WHERE slug = 'scn-dual-write-problem';
UPDATE posts SET title = 'Practical AI & LLM Engineering (Part 1): ML Foundations, Embeddings & Cosine Similarity', excerpt = 'Core ML ideas from the Google ML Crash Course: lowering loss, the bias-variance trade-off, dense vector embeddings, and cosine similarity search.', reading_time = 2, badges_json = '["Diagram","Math","Code"]', content = '> [!NOTE]
> **TL;DR:** Machine learning lowers a loss with gradient descent. At the same time, you balance **bias** (underfitting) against **variance** (overfitting). **Embeddings** turn meaning into dense vectors, and we compare them with **cosine similarity**.

## Supervised Learning & Bias-Variance

- **Loss & Gradient Descent**: A model makes an objective (the loss) as small as possible, like Cross-Entropy for classification or MSE for regression. It moves the weights a small step against the gradient ($\theta \leftarrow \theta - \eta \nabla L(\theta)$).
- **Overfitting vs Underfitting**: Say training accuracy is high but validation accuracy is poor. That is **high variance (overfitting)**. You fix it with more data, regularization, or dropout. Now say accuracy is poor on both. That is **high bias (underfitting)**. You fix it with more model capacity or better features.

```mermaid
flowchart LR
    Text["Text Chunk: ''Java Virtual Threads''"] --> Emb["Embedding Model"]
    Emb --> Vec["Dense Vector [0.14, -0.82, ...]"]
    Vec --> Sim["Cosine Similarity (A . B) / (||A|| ||B||)"]
```

## Semantic Embeddings & Cosine Similarity

Keyword TF-IDF matching only looks at shared words. Embedding models place phrases with similar meaning close together in $\mathbb{R}^d$ vector space. For example, "JVM lightweight thread" and "Project Loom" end up near each other, even with no words in common:

$$
\cos(\theta) = \frac{A \cdot B}{\|A\|\,\|B\|}
$$

```python
import numpy as np

def cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    return float(np.dot(a, b) / (np.linalg.norm(a) * np.linalg.norm(b)))
```

## Recommended Sources

- [Google Machine Learning Crash Course](https://developers.google.com/machine-learning/crash-course)
- [Hugging Face — Getting Started With Embeddings](https://huggingface.co/blog/getting-started-with-embeddings)
' WHERE slug = 'ai-part-1-ml-foundations-embeddings-gradient-descent';
UPDATE posts SET title = 'Designing a Distributed Rate Limiter with Redis Lua & Token Buckets', excerpt = 'How to protect multi-region APIs from traffic bursts and race conditions. We use atomic Redis Lua scripts, sliding windows, and fail-open circuit breakers.', reading_time = 3, badges_json = '["Diagram","Code"]', content = 'Rate limiting looks simple on one server. You keep an in-memory counter for each IP or API key. Then you reject requests above the limit. But now imagine traffic spread across dozens of API gateway pods behind a load balancer. Each pod has its own local counter, so the counts drift apart. And if you try a naive `GET` and then a `SET` in Redis, you get race conditions.

![Distributed API Gateway and Redis Topology](/api/media/images/system-architecture-sample.svg)

## Why Naive Read-Modify-Write Breaks Under Concurrency

Say two gateway pods read `remaining = 1` in the exact same millisecond. Both pods allow the request. Both decrement the value to `0`. So two requests got through when only one should have. During load spikes, one key can easily go 5 to 10 times over its quota.

```mermaid
sequenceDiagram
    autonumber
    participant C as Client
    participant GW as API Gateway
    participant R as Redis Cluster
    participant App as Upstream Service

    C->>GW: GET /v1/orders (API Key)
    GW->>R: EVALSHA token_bucket_sha key, capacity, rate, now
    alt Tokens Available >= 1
        R-->>GW: [allowed=1, remaining=14]
        GW->>App: Forward request
        App-->>GW: 200 OK
        GW-->>C: 200 OK + X-RateLimit-Remaining: 14
    else Bucket Empty
        R-->>GW: [allowed=0, retry_after_ms=420]
        GW-->>C: 429 Too Many Requests
    end
```

## Atomic Token Bucket in Redis Lua

Here''s the fix. Redis runs Lua scripts atomically, on a single thread. No other command can run in the middle of your script. We also compute the token refill inside Lua with `redis.call(''TIME'')`. This way, every gateway pod uses the same clock source. There is no clock skew between pods.

```lua
-- KEYS[1]: bucket key (e.g., rl:apikey:42)
-- ARGV[1]: max capacity
-- ARGV[2]: refill rate (tokens per second)
-- ARGV[3]: requested tokens (usually 1)
local key = KEYS[1]
local capacity = tonumber(ARGV[1])
local refill_rate = tonumber(ARGV[2])
local requested = tonumber(ARGV[3])

local time = redis.call("TIME")
local now_ms = tonumber(time[1]) * 1000 + math.floor(tonumber(time[2]) / 1000)

local bucket = redis.call("HMGET", key, "tokens", "last_refill")
local tokens = tonumber(bucket[1])
local last_refill = tonumber(bucket[2])

if tokens == nil then
  tokens = capacity
  last_refill = now_ms
else
  local elapsed_sec = math.max(0, (now_ms - last_refill) / 1000.0)
  tokens = math.min(capacity, tokens + elapsed_sec * refill_rate)
  last_refill = now_ms
end

local allowed = 0
if tokens >= requested then
  tokens = tokens - requested
  allowed = 1
end

redis.call("HMSET", key, "tokens", tokens, "last_refill", last_refill)
local ttl_sec = math.ceil(capacity / refill_rate) * 2
redis.call("EXPIRE", key, ttl_sec)

return { allowed, math.floor(tokens) }
```

## Fail-Open Decision Path in Production

> [!WARNING]
> Never let a Redis timeout become a global outage for every customer. A rate limiter is defensive infrastructure. When Redis latency goes over your budget (for example, `> 15ms`), fail open. That means you let the request through. Log an alert, and fall back to a generous local limiter on each pod.

```mermaid
flowchart TD
    Req[Incoming API Request] --> CheckL1{Blocked in Local Deny Cache?}
    CheckL1 -- Yes --> Reject429[Return 429 Immediately]
    CheckL1 -- No --> CallRedis[Call Redis EVALSHA timeout=15ms]
    CallRedis -- Allowed --> Allow[Forward to Upstream]
    CallRedis -- Denied --> CacheDeny[Cache Local Deny for 200ms] --> Reject429
    CallRedis -- Redis Timeout --> Fallback[Log Metric + Local Emergency Limiter] --> Allow
```

### Java Gateway Integration Sketch

```java
public record RateLimitDecision(boolean allowed, long remaining) {}

public RateLimitDecision checkQuota(String apiKey, int capacity, double refillPerSec) {
    try {
        List<Long> result = redisTemplate.execute(
            tokenBucketScript,
            List.of("rl:" + apiKey),
            String.valueOf(capacity),
            String.valueOf(refillPerSec),
            "1"
        );
        if (result == null || result.size() < 2) {
            return new RateLimitDecision(true, capacity);
        }
        return new RateLimitDecision(result.get(0) == 1L, result.get(1));
    } catch (Exception ex) {
        meterRegistry.counter("ratelimiter.redis.fallback").increment();
        return new RateLimitDecision(true, 1);
    }
}
```

> [!TIP]
> Return the standard `RateLimit-Limit`, `RateLimit-Remaining`, and `Retry-After` headers. Well-behaved SDK clients can then back off cleanly. They won''t keep hammering your edge.
' WHERE slug = 'designing-distributed-rate-limiter';
