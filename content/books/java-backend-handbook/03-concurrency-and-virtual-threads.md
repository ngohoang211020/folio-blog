---
title: "Structured Concurrency & Backpressure in Production Services"
part: "Part II: High-Throughput Concurrency"
order: 3
excerpt: "How to combine bounded semaphores, timeouts, and structured task scopes, so a slow downstream service cannot use up all your upstream connections."
status: "published"
createdAt: "2026-11-18T11:00:00.000Z"
updatedAt: "2026-11-18T11:00:00.000Z"
---

With virtual threads, you can start a million concurrent tasks at very low cost. This brings a new risk. You need explicit **backpressure**, a way to slow down or reject work when downstream is full. Without it, your API can flood a PostgreSQL connection pool or an external payment gateway in milliseconds.

## Bounded Concurrency with Semaphores

```java
import java.util.concurrent.Semaphore;
import java.util.function.Supplier;

public class BulkheadExecutor {
    private final Semaphore permits;

    public BulkheadExecutor(int maxConcurrent) {
        this.permits = new Semaphore(maxConcurrent);
    }

    public <T> T execute(Supplier<T> task) throws InterruptedException {
        permits.acquire();
        try {
            return task.get();
        } finally {
            permits.release();
        }
    }
}
```

## Timeout Propagation Flow

```mermaid
sequenceDiagram
    participant Client
    participant API as Backend API (Deadline 500ms)
    participant Bulkhead as Semaphore (max=32)
    participant DB as Postgres Pool

    Client->>API: Request (timeout=500ms)
    API->>Bulkhead: tryAcquire(100ms)
    alt Permit Acquired
        Bulkhead->>DB: Query with remaining deadline (400ms)
        DB-->>API: Rows
        API-->>Client: 200 OK
    else Saturated
        Bulkhead-->>API: Rejected
        API-->>Client: 503 Service Unavailable (Load Shedding)
    end
```

> [!WARNING]
> Always set strict timeouts on every hop (`connectTimeout`, `readTimeout`, JDBC `statement_timeout`). Waits with no limit let a small slowdown spread until threads and sockets run out.
