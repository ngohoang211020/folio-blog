---
title: Describe the Spring bean lifecycle and scopes. How do you inject a prototype into a singleton?
topic: spring
kind: concept
difficulty: medium
tags: [ioc, beans, lifecycle]
order: 20
spokenAnswer: >-
  Spring reads bean definitions, instantiates the bean, injects dependencies, calls aware callbacks, then
  BeanPostProcessors run before and after initialization, and that's where proxies for transactions and AOP are created.
  Then init methods like PostConstruct run, and on shutdown PreDestroy. Scopes: singleton is the default, one per context;
  prototype is a new instance per lookup; and web scopes like request and session. If I inject a prototype into a
  singleton directly, I get only one instance at creation time. To get a fresh one each time I inject an ObjectProvider
  and call getObject, or use a lookup method or a scoped proxy. I prefer constructor injection: it makes dependencies
  explicit, final, and easy to test, and circular dependencies fail fast, which is a design smell anyway.
createdAt: 2026-12-13T00:00:00.000Z
---

## Lifecycle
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
