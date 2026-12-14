---
title: Proxy vs Decorator — and how does Spring AOP use proxies?
topic: design-patterns
kind: concept
difficulty: medium
tags: [proxy, decorator, aop, spring, cglib, jdk-dynamic-proxy, transactional, self-invocation]
order: 30
spokenAnswer: >-
  In structure, a proxy and a decorator look the same. Both wrap an object and expose the same interface. So the
  difference is intent. A decorator adds behavior, and the client usually composes it on purpose. The textbook case is
  wrapping an InputStream in a BufferedInputStream, and you can stack several of them. A proxy controls access to the
  real object. That could be for lazy loading, security checks, remote calls, caching, or transactions. A framework
  usually creates it, so the client does not even know it is there. Spring AOP is proxy based. After a bean is created,
  a bean post processor checks whether any advisor applies. For example, Transactional, Cacheable, Async, or a custom
  aspect. If one does, it returns a proxy instead of the raw bean. That proxy is either a JDK dynamic proxy, when you
  proxy by interface, or a CGLIB subclass, which is the Spring Boot default. Each call runs through a chain of
  interceptors before it reaches the target. That one fact explains the classic pitfalls. Self invocation through this
  skips the proxy, so an inner Transactional method does nothing. Final and private methods can't be advised. And
  Hibernate uses the same trick for lazy associations. That is why touching a lazy proxy after the session is closed
  throws LazyInitializationException.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| | Decorator | Proxy |
|---|---|---|
| Intent | **add** responsibilities | **control access** to the subject |
| Who creates it | the client composes it explicitly | a framework or factory, usually invisible |
| Stacking | common (`new A(new B(new C(x)))`) | possible, but usually one proxy with an interceptor chain |
| Gets the real object from | a constructor argument | may create it lazily, or it may live remotely |
| Examples | `BufferedInputStream`, `Collections.synchronizedList`, Spring `ContentCachingRequestWrapper` | Spring AOP, Hibernate lazy proxies, RMI/gRPC stubs, `@FeignClient`, Spring Data repositories |

Same structure, different intent. Technically, Spring AOP is a proxy that **adds decorator-like behavior** through advice. Interviewers like to hear that you see both sides.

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

The order matters. Here, the metrics measure cache hits too. Swap the wrapping if you only want to measure misses. Decorators are explicit and type-safe. They are easy to debug and need no framework. The downside is boilerplate when the interface has many methods.

## Proxy in plain Java

A JDK dynamic proxy generates a class at runtime. That class implements the interfaces you give it and sends every call to an `InvocationHandler`.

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

This is exactly what Spring does. Spring just adds a lot of machinery to decide which methods get which advice.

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

Here are the key mechanics:

- **Where**: `AbstractAutoProxyCreator` is a `BeanPostProcessor` (in Boot, it is `AnnotationAwareAspectJAutoProxyCreator`). It wraps beans after initialization. So any injected reference points to the proxy.
- **JDK vs CGLIB**: JDK proxies only implement interfaces. CGLIB generates a subclass at runtime. Spring Boot sets `spring.aop.proxy-target-class=true` by default. So you get CGLIB subclasses even for beans with interfaces. This avoids surprises, like failing to inject the concrete class.
- **Advisors**: an advisor is a pointcut (where) plus advice (what). `TransactionInterceptor` implements `@Transactional`. `CacheInterceptor` implements `@Cacheable`. `AsyncExecutionInterceptor` implements `@Async`. Method-security interceptors implement `@PreAuthorize`. Spring Retry implements `@Retryable`.
- **Ordering**: advisors have an order. For example, if `@Retryable` sits inside the transaction, each retry reuses the same (maybe broken) transaction. You usually want retry **outside** the transaction. Control this with `@Order` on aspects, or with `@EnableTransactionManagement(order = ...)`.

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

In real projects, prefer Micrometer's built-in `@Timed` / `@Observed` support over hand-written aspects. But this is the shape interviewers want to see.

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

The proxy only wraps calls **from outside**. Inside the target, `this` is the raw object. Here are the fixes, best first:

1. Move `generate` to another bean (the cleanest fix).
2. Use `TransactionTemplate` in code.
3. Inject the bean into itself lazily (`@Lazy ReportService self`) and call `self.generate(id)`.
4. Use AspectJ compile-time or load-time weaving. It changes the bytecode instead of using a proxy.

### 2. Final, private and static methods

CGLIB overrides methods in a subclass. So `final` and `private` methods can't be intercepted. A `final` class can't be proxied at all. (Kotlin classes are final by default. That is why the `kotlin-spring` all-open plugin exists.) Annotations on such methods are silently ignored. Static methods are never proxied.

### 3. Constructors and fields

The target's constructor runs once, for the real object. Older CGLIB versions also ran it for the proxy subclass. Spring uses Objenesis to avoid that. If you access a field on a proxy, you read the proxy's own empty fields, not the target's. So never access bean fields directly from outside.

### 4. Checked exceptions and rollback

By default, `@Transactional` rolls back on unchecked exceptions and `Error`. It does not roll back on checked exceptions. That is really a transaction-semantics pitfall, but it shows up through the proxy's interceptor.

### 5. Hibernate lazy proxies

Hibernate generates subclass proxies (through ByteBuddy) for lazy `@ManyToOne` associations. When you call a getter, it initializes the proxy through the session. If the session is closed, you get `LazyInitializationException`. Also, `getClass()` on a proxy returns the proxy class. That breaks naive `equals` implementations. Use `Hibernate.getClass(obj)` or `instanceof` instead.

## Spring AOP vs AspectJ

| | Spring AOP | AspectJ (CTW/LTW) |
|---|---|---|
| Mechanism | runtime proxies | bytecode weaving |
| Join points | public (and protected/package with CGLIB) method execution on Spring beans | methods, constructors, field access, static init, any object |
| Self-invocation | not intercepted | intercepted |
| Setup | none, Boot default | compiler plugin or Java agent |
| Performance | small cost per call | near zero at runtime |

Most apps never need full AspectJ. Use it when you really need to intercept non-bean objects or self-invocation.

## Production story

A team added `@Transactional(propagation = REQUIRES_NEW)` to an `auditFailure()` method. The goal was to keep audit rows even when the main transaction rolled back. In production, audit rows for failed payments were missing. Why? The method was called from inside the same service class. So the call skipped the proxy. The audit insert joined the outer transaction, and then it rolled back with it. The fix moved auditing into a separate `AuditService` bean. They also added an integration test that checks the audit row exists after a forced failure. And they added an ArchUnit-style check that flags `@Transactional` on private methods.

## Common follow-ups

- **"How can you tell if a bean is a proxy?"** Use `AopUtils.isAopProxy(bean)` or `isCglibProxy`, or look for a class name with `$$SpringCGLIB$$`. In tests, `AopTestUtils.getTargetObject` unwraps it.
- **"Why does Spring Boot default to CGLIB?"** So injection by concrete class works, and behavior is the same whether or not a bean has an interface.
- **"Proxy vs Adapter?"** An adapter changes the interface to fit a client. Proxy and decorator keep the same interface.
- **"Is a Spring Data repository a proxy?"** Yes. Spring generates a JDK proxy that implements your repository interface. It is backed by `SimpleJpaRepository` plus query-method interceptors.
- **"Do virtual threads change anything?"** Not for proxying. Interceptors run on whatever thread calls the method. `@Async` still hands work off to its executor.

## Pitfalls

- Expecting annotations on private, final, or self-invoked methods to work.
- Wrong advice order: retries inside a transaction, or caching outside security checks.
- Comparing beans with `getClass()` and getting the proxy subclass.
- Heavy logic in aspects that hides the control flow from readers. Keep aspects for truly cross-cutting concerns.
- Catching exceptions inside a `@Transactional` method and carrying on, so the interceptor never sees the failure. Or catching after the transaction is marked rollback-only, and getting `UnexpectedRollbackException`.
