---
title: Describe the Spring bean lifecycle and scopes. How do you inject a prototype into a singleton?
topic: spring
kind: concept
difficulty: medium
tags: [ioc, beans, lifecycle, scopes, bean-post-processor, dependency-injection]
order: 20
spokenAnswer: >-
  The lifecycle starts before any object exists. Spring first collects bean definitions from component scanning, Bean
  methods and auto-configuration, and BeanFactoryPostProcessors can still change those definitions, which is how
  property placeholders get resolved. Then for each singleton it instantiates the bean through the constructor, injects
  the remaining dependencies, calls the Aware callbacks, and runs every BeanPostProcessor before and after
  initialization. In between, PostConstruct, afterPropertiesSet and any custom init method run. The after-initialization
  step is the important one, because that is where Spring wraps the bean in a proxy for Transactional, Async or caching,
  so the object other beans receive is often the proxy, not my class. On shutdown PreDestroy and destroy methods run, but
  never for prototypes. For scopes, singleton is the default and means one per container, so it must be stateless or
  thread safe. Prototype gives a new instance per lookup, and there are request, session and application scopes for web
  apps. If I inject a prototype straight into a singleton I only get one instance, created once. To get a fresh one each
  time I inject an ObjectProvider and call getObject, or use a scoped proxy for request and session beans. I stick to
  constructor injection so dependencies are final and circular dependencies fail fast.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A Spring bean goes through two big phases: **definition processing** (metadata only, no objects yet) and **instance creation** (constructor → injection → aware callbacks → post-processors → init → ready → destroy). The step that matters most in practice is `BeanPostProcessor.postProcessAfterInitialization`, because that is where AOP proxies (`@Transactional`, `@Async`, `@Cacheable`, `@Validated`) replace your object. Scope decides *how many* instances exist and *when* they are created; injecting a short-lived scope into a long-lived one needs indirection (`ObjectProvider`, `@Lookup` or a scoped proxy), otherwise you silently get one shared instance forever.

## Phase 1: definitions, not objects

When `SpringApplication.run` refreshes the `ApplicationContext`, it first builds a registry of `BeanDefinition`s: class name, scope, constructor arguments, init/destroy method names, `@Lazy`, `@Primary`, `@DependsOn` and so on.

1. **Sources**: `@ComponentScan` (`@Component`, `@Service`, `@Repository`, `@Controller`), `@Configuration` classes with `@Bean` methods, `@Import`, and Boot auto-configurations whose `@Conditional*` checks pass.
2. **`BeanDefinitionRegistryPostProcessor`** can register more definitions. `ConfigurationClassPostProcessor` is the famous one: it parses `@Configuration` classes and is what makes component scanning happen at all.
3. **`BeanFactoryPostProcessor`** can modify definitions before any regular bean exists. `PropertySourcesPlaceholderConfigurer` resolves `${...}` placeholders here.

Because these run before normal beans exist, a `@Bean` method that returns a `BeanFactoryPostProcessor` should be `static`; otherwise Spring must instantiate the enclosing configuration class too early, and you get a log warning plus broken `@Value` injection in that class.

## Phase 2: creating a singleton

```mermaid
flowchart TD
    A["Instantiate (constructor injection)"] --> B["Populate properties (field and setter injection, @Value)"]
    B --> C["Aware callbacks: BeanNameAware, BeanFactoryAware, ApplicationContextAware"]
    C --> D["BeanPostProcessor.postProcessBeforeInitialization"]
    D --> E["@PostConstruct"]
    E --> F["InitializingBean.afterPropertiesSet"]
    F --> G["custom initMethod"]
    G --> H["BeanPostProcessor.postProcessAfterInitialization (AOP proxy created)"]
    H --> I["Bean ready, SmartInitializingSingleton, ContextRefreshedEvent"]
    I --> J["Shutdown: @PreDestroy, DisposableBean.destroy, destroyMethod"]
```

A few details interviewers like:

- **`@PostConstruct` is itself implemented by a post-processor** (`CommonAnnotationBeanPostProcessor`) in its "before initialization" hook. That is why it runs before `afterPropertiesSet`. `@Autowired` field injection is likewise handled by `AutowiredAnnotationBeanPostProcessor` during property population.
- **Proxies are created after init.** Inside `@PostConstruct`, `this` is the raw object, so calling a `@Transactional` method from there runs *without* a transaction. If you need transactional startup work, listen for `ApplicationReadyEvent` or implement `SmartInitializingSingleton` (called once all non-lazy singletons exist).
- **Destroy order is the reverse of dependency order**, so a bean is destroyed before the beans it depends on. Spring infers a destroy method named `close` or `shutdown` for `@Bean` methods automatically (that is why `HikariDataSource` is closed for you).
- **Graceful shutdown**: `SmartLifecycle` beans (embedded web server, Kafka listener containers, schedulers) are stopped in phases *before* destroy callbacks run, with `spring.lifecycle.timeout-per-shutdown-phase` (30s default) as the budget. Graceful web-server shutdown is on by default since Boot 3.4.

```java
@Component
class PriceCache implements SmartInitializingSingleton {

    private final PriceClient client;
    private final Map<String, BigDecimal> cache = new ConcurrentHashMap<>();

    PriceCache(PriceClient client) {          // 1. constructor injection
        this.client = client;
    }

    @PostConstruct                              // 2. dependencies present, proxies NOT yet applied
    void validate() {
        Objects.requireNonNull(client, "client");
    }

    @Override
    public void afterSingletonsInstantiated() { // 3. whole context is wired, proxies exist
        cache.putAll(client.loadAll());
    }

    @PreDestroy                                 // 4. on context close (singletons only)
    void flush() {
        cache.clear();
    }
}
```

## Scopes

| Scope | Instances | Created | Destroy callbacks | Typical use |
|---|---|---|---|---|
| `singleton` (default) | one per container | eagerly at startup (unless `@Lazy`) | yes | services, repositories, clients |
| `prototype` | one per lookup/injection | on demand | **no**, caller owns it | stateful builders, non-thread-safe helpers |
| `request` | one per HTTP request | first access in request | yes, at request end | per-request context |
| `session` | one per HTTP session | first access in session | yes, on session expiry | user preferences, wizards |
| `application` | one per `ServletContext` | first access | yes | rarely needed |
| `websocket` | one per WebSocket session | first access | yes | STOMP session state |

"Singleton" in Spring means one per container per bean *name*, not the GoF pattern: two `@Bean` methods returning the same type give two singletons. The concurrency consequence is what matters: a singleton is shared by every request thread (or virtual thread), so it must be **stateless** or hold only thread-safe state.

## The scope mismatch problem

Dependencies are injected **once**, when the consumer is created. A singleton therefore captures whatever instance existed at that moment.

```java
@Component
@Scope(ConfigurableBeanFactory.SCOPE_PROTOTYPE)
class CsvReportBuilder {               // not thread-safe: accumulates rows
    private final List<String> rows = new ArrayList<>();
    CsvReportBuilder add(String r) { rows.add(r); return this; }
    String build() { return String.join("\n", rows); }
}

@Service
class BrokenReportService {
    private final CsvReportBuilder builder;   // injected ONCE, shared by all threads
    BrokenReportService(CsvReportBuilder builder) { this.builder = builder; }
}
```

Every request now appends to the same list: a data leak between users and a race condition. Fixes, in order of preference:

### 1. `ObjectProvider` (preferred)

```java
@Service
class ReportService {
    private final ObjectProvider<CsvReportBuilder> builders;

    ReportService(ObjectProvider<CsvReportBuilder> builders) {
        this.builders = builders;
    }

    String export(List<Order> orders) {
        CsvReportBuilder b = builders.getObject();      // new instance per call
        orders.forEach(o -> b.add(o.id() + "," + o.total()));
        return b.build();
    }
}
```

`ObjectProvider` also offers `getIfAvailable`, `getIfUnique` and `stream()` (useful for optional or multiple beans), and resolves lazily. `jakarta.inject.Provider` works the same way if you want to avoid Spring types in the class.

### 2. `@Lookup` method injection

Spring subclasses your bean with CGLIB and overrides the annotated method to call `getBean`. It works, but not for beans created by `@Bean` factory methods, and it is more magic than most teams want.

### 3. Scoped proxy (for request/session)

```java
@Component
@RequestScope   // = @Scope(value = "request", proxyMode = ScopedProxyMode.TARGET_CLASS)
class TenantContext {
    private String tenantId;
    // getters/setters
}
```

The singleton receives a CGLIB proxy; every method call looks up the real instance for the *current* request. This is ideal for web scopes, but a poor fit for prototypes: each method call on a prototype proxy creates a **new** target, so `b.add(...)` and `b.build()` would hit different objects.

### 4. Just use `new`

If the "prototype" has no injected dependencies, a plain constructor or static factory is simpler and faster than asking the container. Prototype beans earn their place only when they need injection or AOP.

## Circular dependencies

With constructor injection, if A needs B and B needs A, neither can be built: Spring throws `BeanCurrentlyInCreationException`. Since Boot 2.6, `spring.main.allow-circular-references` defaults to `false`, so even field-injection cycles (which Spring used to resolve via "early singleton references") fail at startup. Treat a cycle as a design smell: extract the shared logic into a third bean, publish an application event, or invert the dependency. `@Lazy` on one constructor parameter breaks the cycle by injecting a proxy, but it hides the problem rather than fixing it.

## Production story

A team stored the current user's locale in a field of a singleton `@Service` "for convenience", set at the start of each request. Under light QA traffic it worked; under load, users occasionally got emails in another customer's language and, worse, one export contained another tenant's header. A thread dump showed nothing because nothing was blocked: it was a plain data race on shared state. The fix was to make the service stateless and pass the locale explicitly, with a `@RequestScope` `RequestContext` bean for the few places where threading the parameter through was awkward. We added an ArchUnit rule flagging non-final fields in `@Service` classes so it gets caught in review.

## Common follow-ups

- **"Where exactly is the `@Transactional` proxy created?"** In `postProcessAfterInitialization` by the auto-proxy creator (`AnnotationAwareAspectJAutoProxyCreator`). For circular references it can be created earlier via `getEarlyBeanReference`.
- **"JDK proxy or CGLIB?"** Boot defaults to CGLIB (`spring.aop.proxy-target-class=true`), so classes without interfaces are proxied too. `final` classes or methods cannot be proxied by CGLIB.
- **"Do prototype beans get `@PreDestroy`?"** No. The container forgets them after handing them out; release resources yourself.
- **"`@Lazy` singleton vs prototype?"** `@Lazy` delays creation of the single instance until first use; prototype creates many.
- **"Is a singleton bean thread-safe?"** Spring gives no guarantee. It is thread-safe only if you write it that way.
- **"`@Configuration` vs `@Component` with `@Bean` methods?"** `@Configuration` (full mode) is CGLIB-enhanced so inter-bean method calls return the same singleton; with `proxyBeanMethods = false` (lite mode, used by Boot auto-configurations for faster startup) a direct call creates a new object.

## Pitfalls

- Calling transactional or async methods from `@PostConstruct` and expecting proxy behaviour.
- Mutable instance fields in singleton services or controllers.
- Injecting a prototype or request-scoped bean directly into a singleton without a provider or proxy.
- Non-static `@Bean` methods returning `BeanFactoryPostProcessor`.
- Heavy I/O in constructors or `@PostConstruct` that slows startup and breaks readiness probes; prefer `ApplicationReadyEvent` for warm-up.
- Expecting destroy callbacks on prototypes, or relying on shutdown hooks when the pod gets `SIGKILL` after the termination grace period.
