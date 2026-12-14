---
title: Checked vs unchecked exceptions — how do you design error handling in a service?
topic: core-java
kind: concept
difficulty: easy
tags: [exceptions, api-design, error-handling, spring-boot, problem-details, transactions]
order: 40
spokenAnswer: >-
  Checked exceptions extend Exception, and the compiler forces you to catch or declare them. Unchecked ones extend
  RuntimeException, and the compiler does not care. Errors like OutOfMemoryError are a third branch, and I never try to
  handle them. In service code I mostly use unchecked, domain-specific exceptions, such as OrderNotFoundException or
  InsufficientFundsException. Checked exceptions leak through every layer, and they don't work well with lambdas,
  streams or CompletableFuture. At the boundaries, like a JDBC repository or an HTTP client, I translate low-level
  exceptions into my own types. And I always keep the original cause. Then one global handler, a RestControllerAdvice in
  Spring Boot 3, maps each exception to an HTTP status and a consistent Problem Details body. So clients get the same
  error shape everywhere. I log once, at that edge, with a correlation id. I don't log and rethrow at every layer. I use
  try with resources for anything closeable, and I never swallow exceptions. I also remember that Spring's
  Transactional only rolls back on unchecked exceptions by default. So a checked exception needs rollbackFor. Finally,
  I separate expected business failures from unexpected technical failures. Business failures are 4xx and not worth an
  alert. Technical failures are 5xx and should page someone if they spike.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A checked exception is a compile-time contract: "the caller must deal with this." An unchecked exception is a runtime signal: "something is wrong, let it bubble up to whoever can decide." In a modern Spring Boot service, the senior answer is this. **Use unchecked domain exceptions, translate at boundaries, keep causes, handle errors in one central place, log once, and classify failures** (client error vs server error vs retryable). The interesting part of this question is not the syntax. It is the *error-handling architecture*.

## The hierarchy

```mermaid
flowchart TD
    T[Throwable] --> E[Error]
    T --> X[Exception]
    E --> OOM[OutOfMemoryError]
    E --> SOE[StackOverflowError]
    X --> C["Checked: IOException, SQLException, InterruptedException"]
    X --> R[RuntimeException]
    R --> U["Unchecked: IllegalArgumentException, NullPointerException, domain exceptions"]
```

| Branch | Compiler enforces? | Typical meaning | Should you catch it? |
|---|---|---|---|
| `Error` | No | The JVM is in trouble (OOM, stack overflow, linkage) | Almost never. Fail fast (`-XX:+ExitOnOutOfMemoryError`) |
| Checked `Exception` | Yes: catch or `throws` | An expected external condition you can recover from (file missing, network) | At the layer that can act on it, otherwise wrap it |
| `RuntimeException` | No | A programming error or a broken domain rule | In one central place, at the edge |

The original idea of checked exceptions made sense: force callers to think about failures they can recover from. But in practice, most callers can't recover. So they add `throws` clauses all the way up the stack. Or worse, they write `catch (Exception e) {}`. That is why Spring, JPA/Hibernate, Kotlin, C#, and most modern libraries chose unchecked exceptions.

## Why checked exceptions hurt in modern Java

1. **They don't work with functional APIs.** `Function<T,R>` can't throw checked exceptions. So `paths.stream().map(Files::readString)` does not compile. You end up writing wrappers everywhere.
2. **They leak implementation details.** If `OrderRepository.find()` throws `SQLException`, every caller is tied to JDBC. Switch to a REST backend, and the signature changes across the whole codebase.
3. **They encourage swallowing.** When developers are forced to handle something they can't handle, they write empty catch blocks.
4. **Async boundaries wrap them anyway.** `CompletableFuture` wraps failures in `CompletionException`. `Future.get()` wraps them in `ExecutionException`.

Checked exceptions still make sense in **library code**, where the caller can really do something different (for example, a parser throwing `ParseException`). And you must always respect `InterruptedException` (see the pitfalls).

## Designing the exception model of a service

A small, planned hierarchy is better than dozens of random classes:

```java
// Base type: carries a stable, machine-readable error code
public abstract sealed class DomainException extends RuntimeException
        permits NotFoundException, BusinessRuleException, ConflictException {
    private final String code;
    protected DomainException(String code, String message, Throwable cause) {
        super(message, cause);
        this.code = code;
    }
    public String code() { return code; }
}

public final class NotFoundException extends DomainException {
    private final String resource;
    public NotFoundException(String resource, Object id) {
        super("NOT_FOUND", resource + " " + id + " not found", null);
        this.resource = resource;
    }
    public String resource() { return resource; }
}

public final class BusinessRuleException extends DomainException {
    public BusinessRuleException(String code, String message) { super(code, message, null); }
}

public final class ConflictException extends DomainException {
    public ConflictException(String message, Throwable cause) { super("CONFLICT", message, cause); }
}
```

Sealed classes (Java 17) make the set explicit. So a pattern-matching `switch` over them can be exhaustive. Clients and dashboards key on the `code` field, never on the message text.

### Translate at the boundary, keep the cause

```java
@Component
class PaymentGatewayClient {
    private final RestClient rest;
    PaymentGatewayClient(RestClient.Builder b) { this.rest = b.baseUrl("https://psp.internal").build(); }

    PaymentResult charge(ChargeRequest req) {
        try {
            return rest.post().uri("/charges").body(req).retrieve().body(PaymentResult.class);
        } catch (HttpClientErrorException.UnprocessableEntity e) {
            // the PSP rejected the card: a business outcome, not a technical failure
            throw new BusinessRuleException("PAYMENT_DECLINED", "Card was declined");
        } catch (ResourceAccessException e) {
            // timeout / connection refused: technical and possibly retryable
            throw new UpstreamUnavailableException("payment-gateway", e); // keep the cause!
        }
    }
}
```

Spring already does this for data access. `@Repository` beans get exception translation. It turns `SQLException` into the `DataAccessException` hierarchy (`DuplicateKeyException`, `CannotAcquireLockException`, and so on).

### One central handler with Problem Details (RFC 9457)

Spring Boot 3 has built-in `ProblemDetail` support. Turn on `spring.mvc.problemdetails.enabled=true`, or extend `ResponseEntityExceptionHandler`.

```java
@RestControllerAdvice
class ApiErrorHandler extends ResponseEntityExceptionHandler {
    private static final Logger log = LoggerFactory.getLogger(ApiErrorHandler.class);

    @ExceptionHandler(NotFoundException.class)
    ProblemDetail notFound(NotFoundException e) {
        var pd = ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, e.getMessage());
        pd.setType(URI.create("https://errors.example.com/not-found"));
        pd.setProperty("code", e.code());
        pd.setProperty("resource", e.resource());
        return pd;                       // 4xx: expected, no stack trace in logs
    }

    @ExceptionHandler(BusinessRuleException.class)
    ProblemDetail rule(BusinessRuleException e) {
        var pd = ProblemDetail.forStatusAndDetail(HttpStatus.UNPROCESSABLE_ENTITY, e.getMessage());
        pd.setProperty("code", e.code());
        return pd;
    }

    @ExceptionHandler(Exception.class)
    ProblemDetail unexpected(Exception e) {
        log.error("Unhandled error", e); // the ONE place a 5xx is logged with a stack trace
        var pd = ProblemDetail.forStatus(HttpStatus.INTERNAL_SERVER_ERROR);
        pd.setDetail("Unexpected error"); // never leak stack traces or SQL to clients
        return pd;
    }
}
```

Add a trace id from Micrometer Tracing in the MDC. Now every 5xx produces exactly one log line, with a stack trace and a correlation id. The client can quote that id to support.

## Failure classification

| Category | Example | HTTP | Log level | Retry? | Alert? |
|---|---|---|---|---|---|
| Validation | bad email format | 400 | none / DEBUG | no | no |
| Not found | unknown order id | 404 | DEBUG | no | no |
| Business rule | insufficient funds | 409 / 422 | INFO | no | only on an unusual spike |
| Concurrency conflict | optimistic lock failure | 409 | INFO | yes | if frequent |
| Upstream unavailable | PSP timeout | 503 / 504 | WARN | yes, with backoff | yes, by rate |
| Bug | NPE, ClassCastException | 500 | ERROR | no | yes |

This table is what interviewers really want to see. The exception type drives the status code, the log level, the retry policy, and the alerting.

## How a request fails end to end

```mermaid
sequenceDiagram
    participant C as Client
    participant Ctl as Controller
    participant S as OrderService
    participant R as Repository
    participant H as ApiErrorHandler
    C->>Ctl: GET /orders/42
    Ctl->>S: find(42)
    S->>R: findById(42)
    R-->>S: Optional.empty()
    S-->>Ctl: throws NotFoundException
    Ctl-->>H: exception propagates
    H-->>C: 404 application/problem+json
```

There is no `try/catch` in the controller or the service. The happy path stays easy to read, and error mapping lives in one place.

## Exceptions and `@Transactional`

By default, Spring rolls back on `RuntimeException` and `Error`. But it **commits** when a checked exception escapes. This surprises a lot of people:

```java
@Transactional(rollbackFor = Exception.class) // needed if you throw checked exceptions
public void importFile(Path p) throws IOException { ... }
```

Here is another trap. Say an inner `@Transactional` bean throws. The shared transaction gets marked rollback-only. If you catch that exception in the outer method and keep going, you get `UnexpectedRollbackException` at commit. So either let it propagate, or use `REQUIRES_NEW` on purpose.

## try-with-resources and suppressed exceptions

```java
try (var in = Files.newInputStream(path);
     var out = Files.newOutputStream(target)) {
    in.transferTo(out);
} // closed in reverse order; if close() also throws, it is attached via getSuppressed()
```

Before Java 7, an exception thrown from `finally { close(); }` replaced the original one. That hid the root cause.

## Performance note

Creating an exception calls `fillInStackTrace()`. It walks the stack, and that is the expensive part. Deep Spring proxy stacks make it worse. For expected outcomes that happen very often, prefer a result type (`Optional`, a sealed `Result`). Or use the protected constructor `RuntimeException(msg, cause, false, false)`, which turns off suppression and stack trace capture. HotSpot also optimizes implicit exceptions that are thrown often (`-XX:+OmitStackTraceInFastThrow`, on by default). That is why you sometimes see an NPE with **no stack trace** in production logs. The first occurrences, earlier in the log, still have one.

## Production story

A team I worked with had a "log and rethrow" habit in every layer. One timeout to a downstream service produced five ERROR stack traces per request, one per layer. During an incident, the log volume itself overloaded the log shipper. On-call could not find the first failure. We changed the approach. We translated at the client boundary into `UpstreamUnavailableException`, with the cause. There was no logging in between, just one log in the advice. And we added a Micrometer counter tagged by error `code`. Log volume during incidents dropped a lot. A dashboard of errors by code replaced grepping stack traces.

## Common follow-ups

- **"Should `Optional` replace exceptions?"** For query methods where the result "may not exist", `Optional` is clearer. For use cases where it "must exist", throwing from the service is fine.
- **"What about `InterruptedException`?"** Propagate it. Or restore the flag with `Thread.currentThread().interrupt()` before you wrap it. Swallowing it breaks cancellation and graceful shutdown.
- **"Exceptions in `CompletableFuture`?"** Use `exceptionally` / `handle`. Unwrap `CompletionException` to get the real cause.
- **"Exceptions in a Kafka consumer?"** Classify them. Retryable failures go to retry with backoff. Non-retryable ones (deserialization, validation) go straight to a dead-letter topic. Spring Kafka's `DefaultErrorHandler` supports `addNotRetryableExceptions`.
- **"Can you catch `Throwable`?"** Only at the very top of a thread, to log and stop. Never to carry on as if nothing happened.

## Pitfalls

- Empty catch blocks, or `log.error(e.getMessage())`, which drops the stack trace and the cause.
- `throw new MyException(e.getMessage())` without passing `e` as the cause.
- Returning `null` on error. This pushes NPEs far away from the real failure.
- Leaking SQL, class names, or stack traces in API responses.
- Using exceptions as control flow in hot loops.
- Assuming a checked exception rolls back the transaction.
- Catching `InterruptedException` and silently moving on.
