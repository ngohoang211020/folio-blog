---
title: "Structured Concurrency & Backpressure in Production Services"
part: "Part II: High-Throughput Concurrency"
order: 3
excerpt: "Combining bounded semaphores, timeouts, and structured task scopes so downstream slowness cannot exhaust upstream connections."
status: "published"
createdAt: "2026-11-18T11:00:00.000Z"
updatedAt: "2026-11-18T11:00:00.000Z"
---

Virtual threads make spawning a million concurrent tasks cheap, which exposes a new risk: without explicit **backpressure**, an API can overwhelm PostgreSQL connection pools or external payment gateways in milliseconds.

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
> Always enforce strict per-hop timeouts (`connectTimeout`, `readTimeout`, JDBC `statement_timeout`). Unbounded waits turn minor slowdowns into cascading thread and socket exhaustion.
