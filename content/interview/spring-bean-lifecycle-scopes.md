---
title: Describe the Spring bean lifecycle and scopes. How do you inject a prototype into a singleton?
topic: spring
kind: concept
difficulty: medium
tags: [ioc, beans, lifecycle, scopes, bean-post-processor, dependency-injection]
order: 20
spokenAnswer: >-
  The lifecycle starts before any object exists. Spring first collects bean definitions from component scanning, Bean
  methods and auto configuration. BeanFactoryPostProcessors can still change those definitions. That is how property
  placeholders get resolved. Then, for each singleton, Spring creates the bean through the constructor. It injects the
  remaining dependencies and calls the Aware callbacks. Then it runs every BeanPostProcessor, before and after
  initialization. In between, PostConstruct, afterPropertiesSet and any custom init method run. The after
  initialization step is the important one. That is where Spring wraps the bean in a proxy for Transactional, Async or
  caching. So the object other beans receive is often the proxy, not my class. On shutdown, PreDestroy and destroy
  methods run, but never for prototypes. Now scopes. Singleton is the default and means one per container. So it must
  be stateless or thread safe. Prototype gives a new instance per lookup. And there are request, session and
  application scopes for web apps. If I inject a prototype straight into a singleton, I only get one instance, created
  once. To get a fresh one each time, I inject an ObjectProvider and call getObject. For request and session beans, I
  use a scoped proxy. I stick to constructor injection, so dependencies are final and circular dependencies fail fast.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A Spring bean goes through two big phases. First comes **definition processing** (only metadata, no objects yet). Then comes **instance creation**: constructor → injection → aware callbacks → post-processors → init → ready → destroy. In practice, the step that matters most is `BeanPostProcessor.postProcessAfterInitialization`. That is where AOP proxies (`@Transactional`, `@Async`, `@Cacheable`, `@Validated`) replace your object. Scope decides *how many* instances exist and *when* they are created. If you inject a short-lived scope into a long-lived one, you need indirection (`ObjectProvider`, `@Lookup` or a scoped proxy). Otherwise you silently get one shared instance forever.

## Phase 1: definitions, not objects

When `SpringApplication.run` refreshes the `ApplicationContext`, it first builds a registry of `BeanDefinition`s. Each one holds the class name, scope, constructor arguments, init/destroy method names, `@Lazy`, `@Primary`, `@DependsOn`, and so on.

1. **Sources**: `@ComponentScan` (`@Component`, `@Service`, `@Repository`, `@Controller`), `@Configuration` classes with `@Bean` methods, `@Import`, and Boot auto-configurations whose `@Conditional*` checks pass.
2. **`BeanDefinitionRegistryPostProcessor`** can register more definitions. `ConfigurationClassPostProcessor` is the famous one. It parses `@Configuration` classes, and it is the reason component scanning happens at all.
3. **`BeanFactoryPostProcessor`** can change definitions before any regular bean exists. `PropertySourcesPlaceholderConfigurer` resolves `${...}` placeholders here.

These run before normal beans exist. So a `@Bean` method that returns a `BeanFactoryPostProcessor` should be `static`. If it isn't, Spring must create the enclosing configuration class too early. You get a log warning, and `@Value` injection breaks in that class.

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

Here are a few details interviewers like:

- **`@PostConstruct` is itself handled by a post-processor** (`CommonAnnotationBeanPostProcessor`), in its "before initialization" hook. That is why it runs before `afterPropertiesSet`. In the same way, `AutowiredAnnotationBeanPostProcessor` handles `@Autowired` field injection while properties are populated.
- **Proxies are created after init.** Inside `@PostConstruct`, `this` is the raw object. So if you call a `@Transactional` method from there, it runs *without* a transaction. If you need transactional startup work, listen for `ApplicationReadyEvent`. Or implement `SmartInitializingSingleton` (it is called once all non-lazy singletons exist).
- **Destroy order is the reverse of dependency order.** A bean is destroyed before the beans it depends on. For `@Bean` methods, Spring automatically infers a destroy method named `close` or `shutdown`. That is why `HikariDataSource` is closed for you.
- **Graceful shutdown**: `SmartLifecycle` beans (the embedded web server, Kafka listener containers, schedulers) stop in phases *before* the destroy callbacks run. The time budget is `spring.lifecycle.timeout-per-shutdown-phase` (30s by default). Graceful web-server shutdown is on by default since Boot 3.4.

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
| `prototype` | one per lookup/injection | on demand | **no**, the caller owns it | stateful builders, helpers that are not thread-safe |
| `request` | one per HTTP request | first access in the request | yes, at request end | per-request context |
| `session` | one per HTTP session | first access in the session | yes, when the session expires | user preferences, wizards |
| `application` | one per `ServletContext` | first access | yes | rarely needed |
| `websocket` | one per WebSocket session | first access | yes | STOMP session state |

In Spring, "singleton" means one per container per bean *name*. It is not the GoF pattern. Two `@Bean` methods that return the same type give you two singletons. What really matters is concurrency. Every request thread (or virtual thread) shares a singleton. So it must be **stateless**, or hold only thread-safe state.

## The scope mismatch problem

Dependencies are injected **once**, when the consumer is created. So a singleton captures whatever instance existed at that moment.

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

Now every request appends to the same list. That is a data leak between users and a race condition. Here are the fixes, in order of preference.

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

`ObjectProvider` also offers `getIfAvailable`, `getIfUnique` and `stream()`. These help with optional or multiple beans. It also resolves lazily. `jakarta.inject.Provider` works the same way, if you want to keep Spring types out of the class.

### 2. `@Lookup` method injection

Spring subclasses your bean with CGLIB. It overrides the annotated method so that it calls `getBean`. This works, but not for beans created by `@Bean` factory methods. And it is more magic than most teams want.

### 3. Scoped proxy (for request/session)

```java
@Component
@RequestScope   // = @Scope(value = "request", proxyMode = ScopedProxyMode.TARGET_CLASS)
class TenantContext {
    private String tenantId;
    // getters/setters
}
```

The singleton receives a CGLIB proxy. Every method call looks up the real instance for the *current* request. This is ideal for web scopes. But it is a poor fit for prototypes. Each method call on a prototype proxy creates a **new** target. So `b.add(...)` and `b.build()` would hit different objects.

### 4. Just use `new`

If the "prototype" has no injected dependencies, use a plain constructor or a static factory. That is simpler and faster than asking the container. Prototype beans only earn their place when they need injection or AOP.

## Circular dependencies

With constructor injection, if A needs B and B needs A, Spring can build neither. It throws `BeanCurrentlyInCreationException`. Since Boot 2.6, `spring.main.allow-circular-references` defaults to `false`. So even field-injection cycles fail at startup. (Spring used to resolve those through "early singleton references".) Treat a cycle as a design smell. Move the shared logic into a third bean, publish an application event, or invert the dependency. `@Lazy` on one constructor parameter breaks the cycle by injecting a proxy. But it hides the problem instead of fixing it.

## Production story

A team stored the current user's locale in a field of a singleton `@Service` "for convenience". They set it at the start of each request. It worked under light QA traffic. Under load, users sometimes got emails in another customer's language. Worse, one export contained another tenant's header. A thread dump showed nothing, because nothing was blocked. It was a plain data race on shared state. The fix was to make the service stateless and pass the locale explicitly. For the few places where passing the parameter through was awkward, they used a `@RequestScope` `RequestContext` bean. We also added an ArchUnit rule that flags non-final fields in `@Service` classes, so review catches it.

## Common follow-ups

- **"Where exactly is the `@Transactional` proxy created?"** In `postProcessAfterInitialization`, by the auto-proxy creator (`AnnotationAwareAspectJAutoProxyCreator`). For circular references, it can be created earlier through `getEarlyBeanReference`.
- **"JDK proxy or CGLIB?"** Boot defaults to CGLIB (`spring.aop.proxy-target-class=true`), so classes without interfaces get proxied too. CGLIB cannot proxy `final` classes or methods.
- **"Do prototype beans get `@PreDestroy`?"** No. The container forgets them after it hands them out. You release the resources yourself.
- **"`@Lazy` singleton vs prototype?"** `@Lazy` delays creating the single instance until first use. Prototype creates many instances.
- **"Is a singleton bean thread-safe?"** Spring gives no guarantee. It is thread-safe only if you write it that way.
- **"`@Configuration` vs `@Component` with `@Bean` methods?"** `@Configuration` (full mode) is enhanced by CGLIB, so calls between bean methods return the same singleton. With `proxyBeanMethods = false` (lite mode), a direct call creates a new object. Boot auto-configurations use lite mode for faster startup.

## Pitfalls

- Calling transactional or async methods from `@PostConstruct` and expecting proxy behavior.
- Mutable instance fields in singleton services or controllers.
- Injecting a prototype or request-scoped bean directly into a singleton, without a provider or proxy.
- Non-static `@Bean` methods that return `BeanFactoryPostProcessor`.
- Heavy I/O in constructors or `@PostConstruct`. It slows startup and breaks readiness probes. Prefer `ApplicationReadyEvent` for warm-up.
- Expecting destroy callbacks on prototypes. Or relying on shutdown hooks when the pod gets `SIGKILL` after the termination grace period.
