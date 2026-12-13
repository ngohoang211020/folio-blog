---
title: Proxy vs Decorator — and how does Spring AOP use proxies?
topic: design-patterns
kind: concept
difficulty: medium
tags: [proxy, decorator, aop, spring, cglib, jdk-dynamic-proxy, transactional, self-invocation]
order: 30
spokenAnswer: >-
  Structurally a proxy and a decorator look the same, both wrap an object and expose the same interface, so the
  difference is intent. A decorator adds behaviour and is usually composed explicitly by the client, the textbook case is
  wrapping an InputStream in a BufferedInputStream, and you can stack several of them. A proxy controls access to the
  real object, for lazy loading, security checks, remote calls, caching or transactions, and it is usually created by a
  framework so the client does not even know it is there. Spring AOP is proxy based. After a bean is created, a bean post
  processor checks whether any advisor applies, for example Transactional, Cacheable, Async or a custom aspect, and if so
  it returns a proxy instead of the raw bean. That proxy is either a JDK dynamic proxy when you proxy by interface or a
  CGLIB subclass, which is the Spring Boot default. Each call runs through a chain of interceptors before reaching the
  target. That one fact explains the classic pitfalls. Self invocation through this skips the proxy, so an inner
  Transactional method does nothing. Final and private methods cannot be advised. And Hibernate uses the same trick for
  lazy associations, which is why touching a lazy proxy after the session is closed throws LazyInitializationException.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| | Decorator | Proxy |
|---|---|---|
| Intent | **add** responsibilities | **control access** to the subject |
| Who creates it | client composes explicitly | framework / factory, usually transparent |
| Stacking | common (`new A(new B(new C(x)))`) | possible but usually one proxy with an interceptor chain |
| Knows the real object from | constructor argument | may create it lazily, or it may live remotely |
| Examples | `BufferedInputStream`, `Collections.synchronizedList`, Spring `ContentCachingRequestWrapper` | Spring AOP, Hibernate lazy proxies, RMI/gRPC stubs, `@FeignClient`, Spring Data repositories |

Same structure, different intent. Spring AOP is technically a proxy that **implements decorator-like behaviour** through advice; interviewers like hearing that you see both.

## Decorator in plain Java

```java
public interface PriceService { Money priceOf(ProductId id); }

final class CachingPriceService implements PriceService {           // decorator 1
    private final PriceService delegate;
    private final Map<ProductId, Money> cache = new ConcurrentHashMap<>();
    CachingPriceService(PriceService delegate) { this.delegate = delegate; }
    public Money priceOf(ProductId id) { return cache.computeIfAbsent(id, delegate::priceOf); }
}

final class MeteredPriceService implements PriceService {           // decorator 2
    private final PriceService delegate;
    private final Timer timer;
    MeteredPriceService(PriceService delegate, MeterRegistry r) {
        this.delegate = delegate;
        this.timer = r.timer("price.lookup");
    }
    public Money priceOf(ProductId id) { return timer.record(() -> delegate.priceOf(id)); }
}

PriceService service = new MeteredPriceService(new CachingPriceService(new DbPriceService(ds)), registry);
```

Order matters: here metrics measure cache hits too. Swap the wrapping to measure only misses. Decorators are explicit, type-safe, easy to debug and need no framework. Their downside is boilerplate when the interface has many methods.

## Proxy in plain Java

A JDK dynamic proxy generates, at runtime, a class implementing given interfaces and routes every call to an `InvocationHandler`.

```java
@SuppressWarnings("unchecked")
static <T> T timed(T target, Class<T> iface, MeterRegistry registry) {
    InvocationHandler h = (proxy, method, args) -> {
        long start = System.nanoTime();
        try {
            return method.invoke(target, args);
        } catch (InvocationTargetException e) {
            throw e.getCause();                       // unwrap so callers see the real exception
        } finally {
            registry.timer("call", "method", method.getName())
                    .record(System.nanoTime() - start, TimeUnit.NANOSECONDS);
        }
    };
    return (T) Proxy.newProxyInstance(iface.getClassLoader(), new Class<?>[]{iface}, h);
}
```

This is exactly what Spring does, plus a lot of machinery for matching which methods get which advice.

## How Spring AOP builds proxies

```mermaid
sequenceDiagram
    participant Ctx as ApplicationContext
    participant BPP as AbstractAutoProxyCreator
    participant PF as ProxyFactory
    participant Caller
    participant Proxy
    participant Chain as Interceptor chain
    participant Target as Real bean
    Ctx->>Ctx: instantiate bean, inject deps, run init
    Ctx->>BPP: postProcessAfterInitialization(bean)
    BPP->>BPP: find advisors whose pointcut matches
    BPP->>PF: create proxy (CGLIB or JDK)
    PF-->>Ctx: proxy registered as the bean
    Caller->>Proxy: placeOrder()
    Proxy->>Chain: security, tx, retry, custom aspects
    Chain->>Target: placeOrder()
    Target-->>Caller: result via chain
```

Key mechanics:

- **Where**: `AbstractAutoProxyCreator` (in Boot, `AnnotationAwareAspectJAutoProxyCreator`) is a `BeanPostProcessor`. It wraps beans after initialization, so injected references are to the proxy.
- **JDK vs CGLIB**: JDK proxies implement interfaces only; CGLIB generates a subclass at runtime. Spring Boot sets `spring.aop.proxy-target-class=true` by default, so you get CGLIB subclasses even for beans with interfaces. This avoids surprises like failing to inject the concrete class.
- **Advisors**: a pointcut (where) plus advice (what). `@Transactional` is implemented by `TransactionInterceptor`, `@Cacheable` by `CacheInterceptor`, `@Async` by `AsyncExecutionInterceptor`, `@PreAuthorize` by method-security interceptors, `@Retryable` by Spring Retry.
- **Ordering**: advisors have an order. For example, if `@Retryable` sits inside the transaction, each retry reuses the same (possibly broken) transaction; you usually want retry **outside** the transaction. Control it with `@Order` on aspects or `@EnableTransactionManagement(order = ...)`.

## Writing a custom aspect

```java
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
public @interface Timed { String value(); }

@Aspect
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 10)        // run outside @Transactional
class TimingAspect {
    private final MeterRegistry registry;
    TimingAspect(MeterRegistry registry) { this.registry = registry; }

    @Around("@annotation(timed)")
    Object time(ProceedingJoinPoint pjp, Timed timed) throws Throwable {
        Timer.Sample sample = Timer.start(registry);
        String outcome = "success";
        try {
            return pjp.proceed();
        } catch (Throwable t) {
            outcome = t.getClass().getSimpleName();
            throw t;
        } finally {
            sample.stop(registry.timer(timed.value(), "outcome", outcome));
        }
    }
}
```

In practice, prefer Micrometer's built-in `@Timed` / `@Observed` support over hand-rolled aspects, but this is the shape interviewers want to see.

## The classic pitfalls, explained by the proxy

### 1. Self-invocation

```java
@Service
public class ReportService {
    public void generateAll() {
        for (var id : ids()) generate(id);      // this.generate(): bypasses the proxy
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void generate(long id) { ... }        // no new transaction is started
}
```

The proxy wraps calls **from outside**. Inside the target, `this` is the raw object. Fixes, in order of preference:

1. Move `generate` to another bean (cleanest).
2. Use `TransactionTemplate` programmatically.
3. Inject the bean into itself lazily (`@Lazy ReportService self`) and call `self.generate(id)`.
4. Use AspectJ compile-time or load-time weaving, which modifies bytecode instead of proxying.

### 2. Final, private and static methods

CGLIB overrides methods in a subclass, so `final` and `private` methods cannot be intercepted, and a `final` class cannot be proxied at all (Kotlin classes are final by default, hence the `kotlin-spring` all-open plugin). Annotations on such methods are silently ignored. Static methods are never proxied.

### 3. Constructors and fields

The target's constructor runs once for the real object. Older CGLIB versions also ran it for the proxy subclass; Spring uses Objenesis to avoid that. Field access on a proxy reads the proxy's own empty fields, not the target's, so never access bean fields directly from outside.

### 4. Checked exceptions and rollback

`@Transactional` rolls back on unchecked exceptions and `Error` by default, not on checked exceptions. That is a transaction-semantics pitfall, but it surfaces through the proxy's interceptor.

### 5. Hibernate lazy proxies

Hibernate generates subclass proxies (via ByteBuddy) for lazy `@ManyToOne` associations. Calling a getter triggers initialization through the session. If the session is closed, you get `LazyInitializationException`. Also `getClass()` on a proxy returns the proxy class, which breaks naive `equals` implementations; use `Hibernate.getClass(obj)` or `instanceof`.

## Spring AOP vs AspectJ

| | Spring AOP | AspectJ (CTW/LTW) |
|---|---|---|
| Mechanism | runtime proxies | bytecode weaving |
| Join points | public (and protected/package with CGLIB) method execution on Spring beans | methods, constructors, field access, static init, any object |
| Self-invocation | not intercepted | intercepted |
| Setup | zero, Boot default | compiler plugin or Java agent |
| Performance | small per-call overhead | near zero at runtime |

Most applications never need full AspectJ. Use it when you truly need non-bean or self-invocation interception.

## Production story

A team added `@Transactional(propagation = REQUIRES_NEW)` to an `auditFailure()` method so audit rows would persist even when the main transaction rolled back. In production, audit rows for failed payments were missing. The method was called from inside the same service class, so the proxy was bypassed and the audit insert joined the outer transaction, then rolled back with it. The fix moved auditing into a separate `AuditService` bean. They also added an integration test asserting the audit row exists after a forced failure, and an ArchUnit-style check that flags `@Transactional` on private methods.

## Common follow-ups

- **"How can you tell if a bean is a proxy?"** `AopUtils.isAopProxy(bean)`, `isCglibProxy`, or a class name containing `$$SpringCGLIB$$`. `AopTestUtils.getTargetObject` unwraps in tests.
- **"Why does Spring Boot default to CGLIB?"** So injection by concrete class works and behaviour is consistent whether or not a bean has an interface.
- **"Proxy vs Adapter?"** An adapter changes the interface to fit a client; proxy and decorator keep the same interface.
- **"Is a Spring Data repository a proxy?"** Yes: Spring generates a JDK proxy implementing your repository interface, backed by `SimpleJpaRepository` plus query-method interceptors.
- **"Do virtual threads change anything?"** No for proxying; interceptors run on whatever thread calls the method. `@Async` still hands off to its executor.

## Pitfalls

- Expecting annotations on private, final or self-invoked methods to work.
- Wrong advice order: retries inside a transaction, or caching outside security checks.
- Comparing beans with `getClass()` and getting the proxy subclass.
- Heavy logic in aspects that hides control flow from readers; keep aspects for genuinely cross-cutting concerns.
- Catching exceptions inside a `@Transactional` method and continuing, so the interceptor never sees the failure, or catching after the transaction is marked rollback-only and getting `UnexpectedRollbackException`.
