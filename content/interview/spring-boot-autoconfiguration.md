---
title: How does Spring Boot auto-configuration work? How would you write a custom starter?
topic: spring
kind: concept
difficulty: medium
tags: [spring-boot, autoconfiguration, starter, conditional, configuration-properties]
order: 30
spokenAnswer: >-
  SpringBootApplication is a combination of three annotations, and the interesting one is EnableAutoConfiguration. It
  imports a deferred import selector that reads the AutoConfiguration dot imports file from every jar on the classpath,
  so each library advertises its own configuration classes. Because the selector is deferred, those classes are
  processed after my own configuration, which is exactly what makes ConditionalOnMissingBean work: if I defined my own
  DataSource or ObjectMapper, Boot sees it and backs off. Every auto-configuration is guarded by conditions, mostly
  ConditionalOnClass so it only activates when the library is present, ConditionalOnProperty for feature switches, and
  ConditionalOnMissingBean for overridable defaults. Ordering between them uses the after and before attributes of the
  AutoConfiguration annotation. When something is configured unexpectedly I start the app with the debug flag to get the
  conditions evaluation report, or hit the actuator conditions endpoint. For a custom starter I create an autoconfigure
  module with a configuration class, a typed ConfigurationProperties record, the conditions and the imports file, plus a
  thin starter module that only pulls dependencies. I test it with ApplicationContextRunner. At my last company we used
  this to standardize tracing, logging and HTTP client timeouts across about forty services.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Auto-configuration is **just regular `@Configuration` classes** that Spring Boot discovers from a well-known file in each jar and evaluates **after** your own configuration, each one guarded by `@Conditional` checks. The design principle is "opinionated defaults that back off": Boot provides a bean only if the library is on the classpath, the feature is enabled, and you have not defined your own. A custom starter packages the same mechanism for your company's cross-cutting concerns.

## The mechanism step by step

`@SpringBootApplication` = `@SpringBootConfiguration` + `@ComponentScan` + `@EnableAutoConfiguration`.

```mermaid
flowchart TD
    A["@EnableAutoConfiguration"] --> B["AutoConfigurationImportSelector (DeferredImportSelector)"]
    B --> C["Read META-INF/spring/...AutoConfiguration.imports from all jars"]
    C --> D["Remove exclusions (exclude attribute, spring.autoconfigure.exclude)"]
    D --> E["Fast filter via precomputed metadata (OnClass, OnBean, OnWebApplication)"]
    E --> F["Sort by before/after and @AutoConfigureOrder"]
    F --> G["Parse each class, evaluate @Conditional on class and @Bean methods"]
    G --> H["Register surviving bean definitions"]
```

Key details:

1. **The imports file.** Since Boot 2.7 auto-configurations are listed in `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`, one fully qualified class per line. Boot 3.0 removed support for registering auto-configurations through `spring.factories` (it is still used for other extension points such as `EnvironmentPostProcessor` and failure analyzers).
2. **Deferred import.** `AutoConfigurationImportSelector` is a `DeferredImportSelector`, so it runs after all user `@Configuration` and component-scanned classes are parsed. That ordering is why `@ConditionalOnMissingBean` can see *your* beans.
3. **Fast filtering.** Spring Boot's annotation processor (`spring-boot-autoconfigure-processor`) writes `META-INF/spring-autoconfigure-metadata.properties` at build time, recording each class's `@ConditionalOnClass` targets. Boot can discard most of the ~150 candidate configurations **without loading their classes**, which matters for startup time.
4. **Ordering.** `@AutoConfiguration(after = DataSourceAutoConfiguration.class)` or `before = ...`. Ordering only affects auto-configs relative to each other; your own config always comes first.
5. **Exclusion.** `@SpringBootApplication(exclude = ...)` or `spring.autoconfigure.exclude=...` in properties.

## The condition annotations you actually use

| Annotation | Matches when | Typical use |
|---|---|---|
| `@ConditionalOnClass` / `OnMissingClass` | class is (not) on classpath | activate only if library present |
| `@ConditionalOnBean` / `OnMissingBean` | bean of type/name does (not) exist | overridable default |
| `@ConditionalOnProperty` | property has value (with `matchIfMissing`) | feature flag |
| `@ConditionalOnWebApplication` (`type = SERVLET/REACTIVE`) | app type | MVC vs WebFlux variants |
| `@ConditionalOnSingleCandidate` | exactly one (or one primary) bean | wiring to "the" DataSource |
| `@ConditionalOnResource` | resource exists | optional config files |
| `@ConditionalOnThreading(VIRTUAL)` | virtual threads enabled (Boot 3.2+) | executor choice |
| `@ConditionalOnCloudPlatform` | running on Kubernetes, etc. | platform defaults |

`@ConditionalOnBean`/`OnMissingBean` only see beans registered *so far*, so they are reliable in auto-configuration classes (processed last) but fragile in your own `@Configuration` classes. Also prefer putting `@ConditionalOnClass` on the class level: a `@Bean` method whose return type is missing from the classpath can fail during introspection.

## Debugging "why is this bean here (or not)?"

- `java -jar app.jar --debug` (or `debug=true`) prints the **CONDITIONS EVALUATION REPORT**: positive matches, negative matches with the reason (`@ConditionalOnClass did not find required class ...`), exclusions and unconditional classes.
- `/actuator/conditions` exposes the same report at runtime; `/actuator/beans` lists beans and dependencies; `/actuator/configprops` shows bound properties (sanitized).
- `ApplicationContextRunner` in tests reproduces any combination of classpath and properties in milliseconds.

## Writing a custom starter

Convention: an `acme-http-spring-boot-autoconfigure` module with the code, and an `acme-http-spring-boot-starter` module (a POM with no code) that depends on it plus the libraries it configures. Third-party starters should **not** start with `spring-boot-`; that prefix is reserved for the Spring team.

```java
@AutoConfiguration(after = RestClientAutoConfiguration.class)
@ConditionalOnClass(RestClient.class)
@ConditionalOnProperty(prefix = "acme.http", name = "enabled", matchIfMissing = true)
@EnableConfigurationProperties(AcmeHttpProperties.class)
public class AcmeHttpAutoConfiguration {

    @Bean
    @ConditionalOnMissingBean
    CorrelationIdInterceptor correlationIdInterceptor() {
        return new CorrelationIdInterceptor();
    }

    @Bean
    @ConditionalOnMissingBean(name = "acmeRestClient")
    RestClient acmeRestClient(RestClient.Builder builder,          // Boot's prototype builder
                              AcmeHttpProperties props,
                              CorrelationIdInterceptor correlation) {
        var settings = ClientHttpRequestFactorySettings.defaults()
                .withConnectTimeout(props.connectTimeout())
                .withReadTimeout(props.readTimeout());
        return builder
                .baseUrl(props.baseUrl().toString())
                .requestFactory(ClientHttpRequestFactoryBuilder.detect().build(settings))
                .requestInterceptor(correlation)
                .build();
    }
}

@ConfigurationProperties("acme.http")
@Validated
public record AcmeHttpProperties(
        @NotNull URI baseUrl,
        @DefaultValue("2s") Duration connectTimeout,
        @DefaultValue("5s") Duration readTimeout,
        @DefaultValue("true") boolean enabled) {}
```

```text
# src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports
com.acme.http.AcmeHttpAutoConfiguration
```

Add `spring-boot-configuration-processor` as an annotation processor so IDEs get autocomplete and documentation for `acme.http.*` (it generates `spring-configuration-metadata.json`), and `spring-boot-autoconfigure-processor` for the fast-filter metadata.

### Testing it

```java
class AcmeHttpAutoConfigurationTest {

    private final ApplicationContextRunner runner = new ApplicationContextRunner()
            .withConfiguration(AutoConfigurations.of(
                    RestClientAutoConfiguration.class, AcmeHttpAutoConfiguration.class))
            .withPropertyValues("acme.http.base-url=https://api.acme.test");

    @Test
    void createsClientByDefault() {
        runner.run(ctx -> assertThat(ctx).hasBean("acmeRestClient"));
    }

    @Test
    void backsOffWhenUserDefinesOwnClient() {
        RestClient custom = RestClient.create();
        runner.withBean("acmeRestClient", RestClient.class, () -> custom)
              .run(ctx -> assertThat(ctx.getBean("acmeRestClient")).isSameAs(custom));
    }

    @Test
    void disabledByProperty() {
        runner.withPropertyValues("acme.http.enabled=false")
              .run(ctx -> assertThat(ctx).doesNotHaveBean("acmeRestClient"));
    }

    @Test
    void notActiveWithoutRestClientOnClasspath() {
        runner.withClassLoader(new FilteredClassLoader(RestClient.class))
              .run(ctx -> assertThat(ctx).doesNotHaveBean(AcmeHttpAutoConfiguration.class));
    }
}
```

## Design guidelines for a good starter

| Do | Don't |
|---|---|
| Make every bean overridable with `@ConditionalOnMissingBean` | Force a bean the user cannot replace |
| Use typed, validated `@ConfigurationProperties` records | Scatter `@Value` strings |
| Guard on classes with `@ConditionalOnClass` | Assume optional libraries exist |
| Offer a single `enabled` switch | Require exclusions to turn it off |
| Use `proxyBeanMethods = false` (implied by `@AutoConfiguration`) | Rely on inter-bean method calls |
| Keep the starter POM thin and version-aligned via a BOM | Pull in conflicting transitive versions |
| Ship customizer interfaces (`AcmeHttpCustomizer`) | Make users copy your config to tweak one setting |

## Production story

We had about forty Spring Boot services each configuring tracing, JSON logging, the HTTP client timeouts and a `ProblemDetail` error format slightly differently. Incidents were harder to trace because half the services dropped the trace header on outbound calls. We built an internal `platform-spring-boot-starter`: an auto-configuration for a `RestClient` with sane timeouts and propagation, a logback JSON encoder, Micrometer common tags (service, region, version) via a `MeterRegistryCustomizer`, and a global exception handler, all overridable. Adopting it was a one-line dependency change plus deleting local config. Because it was versioned and backed by `ApplicationContextRunner` tests, upgrading Boot across the fleet became a single starter release followed by Renovate PRs. The one lesson learned: we initially used `@ConditionalOnBean(ObjectMapper.class)` in a user-level config, it evaluated before Jackson's auto-config and silently never matched; moving it into the auto-configuration class fixed it.

## Common follow-ups

- **"How do I override one auto-configured bean?"** Define a bean of the same type; `@ConditionalOnMissingBean` makes Boot back off. For small tweaks prefer customizers (`Jackson2ObjectMapperBuilderCustomizer`, `RestClientCustomizer`) or properties.
- **"Difference between `@Configuration` and `@AutoConfiguration`?"** `@AutoConfiguration` is a meta-annotated `@Configuration(proxyBeanMethods = false)` with ordering attributes, intended to be loaded from the imports file, never component-scanned.
- **"What if my auto-config is picked up by component scanning?"** It then runs too early and conditions misbehave. Keep auto-configs in a package outside the app's scan base; Boot's `AutoConfigurationExcludeFilter` also skips classes listed in the imports file.
- **"How does Boot know the order of property sources?"** Unrelated to auto-config: command line > env vars > profile-specific files > `application.yml` > defaults.
- **"Does auto-configuration slow startup?"** A little; the metadata fast-filter keeps it cheap. For big gains look at lazy initialization, CDS (class data sharing) or GraalVM native images with Spring AOT, which evaluates conditions at build time.

## Pitfalls

- Using `@ConditionalOnBean` in application configuration where ordering is not guaranteed.
- Putting auto-configuration classes under the application's component-scan package.
- Still registering auto-configurations in `spring.factories` after upgrading to Boot 3 (they are ignored).
- Naming your starter `spring-boot-starter-xyz`.
- Declaring a `@Bean` whose return type comes from an optional dependency without a class-level `@ConditionalOnClass` (or a nested, separately guarded configuration class).
- Excluding auto-configurations to "fix" a problem without reading the conditions report first.
