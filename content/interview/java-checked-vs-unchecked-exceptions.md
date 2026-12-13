---
title: Checked vs unchecked exceptions — how do you design error handling in a service?
topic: core-java
kind: concept
difficulty: easy
tags: [exceptions, api-design]
order: 40
spokenAnswer: >-
  Checked exceptions extend Exception and must be declared or handled, unchecked ones extend RuntimeException.
  In service code I mostly use unchecked, domain-specific exceptions, like OrderNotFoundException, because checked
  exceptions leak through every layer and don't compose with lambdas and streams. I wrap low-level checked
  exceptions at the boundary, keeping the cause. Then a single global handler, ControllerAdvice in Spring, maps them
  to HTTP status codes and a consistent error body like Problem Details. I never swallow exceptions, I log once at
  the boundary rather than at every layer, and I use try-with-resources for anything closeable.
createdAt: 2026-12-13T00:00:00.000Z
---

## Hierarchy

`Throwable` → `Error` (don't catch: `OutOfMemoryError`, `StackOverflowError`) and `Exception` → checked; `RuntimeException` → unchecked.

## Service-layer guidelines

- Domain exceptions: `unchecked`, meaningful names, carry context (ids), keep the `cause`.
- Translate at boundaries (repository/HTTP client) — callers shouldn't see `SQLException`.
- **Log once**, at the edge, with correlation id. Log-and-rethrow everywhere = duplicate noise.
- `try-with-resources` for `AutoCloseable`; suppressed exceptions preserved.
- Don't use exceptions for control flow in hot paths (stack trace cost; can disable via constructor flags).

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
