---
title: Proxy vs Decorator — and how does Spring AOP use proxies?
topic: design-patterns
kind: concept
difficulty: medium
tags: [proxy, decorator, aop]
order: 30
spokenAnswer: >-
  Both wrap an object with the same interface. A decorator adds behavior and is usually composed explicitly, like
  wrapping an InputStream in a BufferedInputStream. A proxy controls access to the target: lazy loading, security,
  remote calls, or transactions. Spring AOP is proxy-based: for beans that need advice, like Transactional, Cacheable or
  Async, Spring creates a JDK dynamic proxy if the bean implements an interface, or a CGLIB subclass otherwise, and
  callers get the proxy instead of the real bean. That explains the classic pitfalls: self-invocation skips the proxy,
  final or private methods can't be advised, and Hibernate lazy loading uses proxies too, which is why you get
  LazyInitializationException outside a session.
createdAt: 2026-12-13T00:00:00.000Z
---

| | Decorator | Proxy |
|---|---|---|
| Intent | add responsibilities | control access |
| Created by | client composes explicitly | framework / factory, transparent |
| Examples | `BufferedInputStream`, `Collections.unmodifiableList` | Spring AOP, Hibernate lazy proxies, RMI stubs |

## Spring AOP mechanics
- `BeanPostProcessor` (`AbstractAutoProxyCreator`) wraps beans after initialization.
- JDK dynamic proxy (interface-based) or **CGLIB** subclass (Boot default: `proxyTargetClass=true`).
- Advice chain: `@Transactional`, `@Cacheable`, `@Async`, `@Retryable`, `@PreAuthorize`, custom `@Aspect`.

```java
@Aspect @Component
class TimingAspect {
    @Around("@annotation(com.acme.Timed)")
    Object time(ProceedingJoinPoint pjp) throws Throwable {
        long t0 = System.nanoTime();
        try { return pjp.proceed(); }
        finally { metrics.record(pjp.getSignature().toShortString(), System.nanoTime() - t0); }
    }
}
```

**Pitfalls:** self-invocation, `final` classes/methods with CGLIB, `private` methods, advice order (`@Order`), AspectJ weaving needed for field/constructor join points.
