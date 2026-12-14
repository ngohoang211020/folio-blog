---
title: How does Spring Boot auto-configuration work? How would you write a custom starter?
topic: spring
kind: concept
difficulty: medium
tags: [spring-boot, autoconfiguration, starter, conditional, configuration-properties]
order: 30
spokenAnswer: >-
  SpringBootApplication combines three annotations. The interesting one is EnableAutoConfiguration. It imports a
  deferred import selector. That selector reads the AutoConfiguration dot imports file from every jar on the
  classpath. So each library advertises its own configuration classes. The selector is deferred, so those classes are
  processed after my own configuration. That is exactly what makes ConditionalOnMissingBean work. If I defined my own
  DataSource or ObjectMapper, Boot sees it and backs off. Conditions guard every auto configuration. Mostly
  ConditionalOnClass, so it only turns on when the library is present. ConditionalOnProperty for feature switches. And
  ConditionalOnMissingBean for defaults I can override. Ordering between them uses the after and before attributes of
  the AutoConfiguration annotation. When something is configured in a way I don't expect, I start the app with the
  debug flag. That gives me the conditions evaluation report. Or I call the actuator conditions endpoint. For a custom
  starter, I create an autoconfigure module. It has a configuration class, a typed ConfigurationProperties record, the
  conditions, and the imports file. I add a thin starter module that only pulls in dependencies. I test it with
  ApplicationContextRunner. At my last company, we used this to standardize tracing, logging and HTTP client timeouts
  across about forty services.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

Auto-configuration is **just regular `@Configuration` classes**. Spring Boot finds them through a well-known file in each jar. It evaluates them **after** your own configuration, and `@Conditional` checks guard each one. The design idea is "opinionated defaults that back off". Boot provides a bean only if three things are true: the library is on the classpath, the feature is enabled, and you have not defined your own bean. A custom starter packages the same mechanism for your company's cross-cutting concerns.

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

1. **The imports file.** Since Boot 2.7, auto-configurations are listed in `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`, one fully qualified class per line. Boot 3.0 removed support for registering auto-configurations through `spring.factories`. (That file is still used for other extension points, such as `EnvironmentPostProcessor` and failure analyzers.)
2. **Deferred import.** `AutoConfigurationImportSelector` is a `DeferredImportSelector`. So it runs after Spring has parsed all user `@Configuration` and component-scanned classes. This ordering is why `@ConditionalOnMissingBean` can see *your* beans.
3. **Fast filtering.** Spring Boot's annotation processor (`spring-boot-autoconfigure-processor`) writes `META-INF/spring-autoconfigure-metadata.properties` at build time. It records each class's `@ConditionalOnClass` targets. With this, Boot can drop most of the ~150 candidate configurations **without loading their classes**. That matters for startup time.
4. **Ordering.** Use `@AutoConfiguration(after = DataSourceAutoConfiguration.class)` or `before = ...`. Ordering only affects auto-configs relative to each other. Your own config always comes first.
5. **Exclusion.** Use `@SpringBootApplication(exclude = ...)` or `spring.autoconfigure.exclude=...` in properties.

## The condition annotations you actually use

| Annotation | Matches when | Typical use |
|---|---|---|
| `@ConditionalOnClass` / `OnMissingClass` | the class is (not) on the classpath | turn on only if the library is present |
| `@ConditionalOnBean` / `OnMissingBean` | a bean of that type/name does (not) exist | a default you can override |
| `@ConditionalOnProperty` | the property has a value (with `matchIfMissing`) | feature flag |
| `@ConditionalOnWebApplication` (`type = SERVLET/REACTIVE`) | app type | MVC vs WebFlux variants |
| `@ConditionalOnSingleCandidate` | exactly one bean (or one primary) | wiring to "the" DataSource |
| `@ConditionalOnResource` | the resource exists | optional config files |
| `@ConditionalOnThreading(VIRTUAL)` | virtual threads are enabled (Boot 3.2+) | executor choice |
| `@ConditionalOnCloudPlatform` | running on Kubernetes, etc. | platform defaults |

`@ConditionalOnBean`/`OnMissingBean` only see beans registered *so far*. So they are reliable in auto-configuration classes (which are processed last). But they are fragile in your own `@Configuration` classes. Also, prefer putting `@ConditionalOnClass` at the class level. A `@Bean` method whose return type is missing from the classpath can fail during introspection.

## Debugging "why is this bean here (or not)?"

- `java -jar app.jar --debug` (or `debug=true`) prints the **CONDITIONS EVALUATION REPORT**. It shows positive matches, negative matches with the reason (`@ConditionalOnClass did not find required class ...`), exclusions, and unconditional classes.
- `/actuator/conditions` shows the same report at runtime. `/actuator/beans` lists beans and their dependencies. `/actuator/configprops` shows bound properties (sanitized).
- In tests, `ApplicationContextRunner` reproduces any mix of classpath and properties in milliseconds.

## Writing a custom starter

The convention is two modules. An `acme-http-spring-boot-autoconfigure` module holds the code. An `acme-http-spring-boot-starter` module (a POM with no code) depends on it, plus the libraries it configures. Third-party starters should **not** start with `spring-boot-`. That prefix is reserved for the Spring team.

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

Add `spring-boot-configuration-processor` as an annotation processor. It generates `spring-configuration-metadata.json`, so IDEs get autocomplete and docs for `acme.http.*`. Also add `spring-boot-autoconfigure-processor` for the fast-filter metadata.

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
| Use typed, validated `@ConfigurationProperties` records | Scatter `@Value` strings around |
| Guard on classes with `@ConditionalOnClass` | Assume optional libraries exist |
| Offer a single `enabled` switch | Require exclusions to turn it off |
| Use `proxyBeanMethods = false` (implied by `@AutoConfiguration`) | Rely on calls between bean methods |
| Keep the starter POM thin and version-aligned through a BOM | Pull in conflicting transitive versions |
| Ship customizer interfaces (`AcmeHttpCustomizer`) | Make users copy your config to change one setting |

## Production story

We had about forty Spring Boot services. Each one set up tracing, JSON logging, HTTP client timeouts and a `ProblemDetail` error format a little differently. Incidents were harder to trace, because half the services dropped the trace header on outbound calls. So we built an internal `platform-spring-boot-starter`. It had an auto-configuration for a `RestClient` with sane timeouts and propagation, and a logback JSON encoder. It added Micrometer common tags (service, region, version) through a `MeterRegistryCustomizer`, and a global exception handler. Everything was overridable. Adopting it meant a one-line dependency change plus deleting local config. It was versioned and backed by `ApplicationContextRunner` tests. So upgrading Boot across the fleet became a single starter release, followed by Renovate PRs. One lesson learned: at first we used `@ConditionalOnBean(ObjectMapper.class)` in a user-level config. It was evaluated before Jackson's auto-config, so it silently never matched. Moving it into the auto-configuration class fixed it.

## Common follow-ups

- **"How do I override one auto-configured bean?"** Define a bean of the same type. `@ConditionalOnMissingBean` makes Boot back off. For small tweaks, prefer customizers (`Jackson2ObjectMapperBuilderCustomizer`, `RestClientCustomizer`) or properties.
- **"What is the difference between `@Configuration` and `@AutoConfiguration`?"** `@AutoConfiguration` is meta-annotated with `@Configuration(proxyBeanMethods = false)` and adds ordering attributes. It is meant to be loaded from the imports file, never by component scanning.
- **"What if component scanning picks up my auto-config?"** Then it runs too early, and the conditions misbehave. Keep auto-configs in a package outside the app's scan base. Boot's `AutoConfigurationExcludeFilter` also skips classes listed in the imports file.
- **"How does Boot know the order of property sources?"** That is unrelated to auto-config: command line > env vars > profile-specific files > `application.yml` > defaults.
- **"Does auto-configuration slow startup?"** A little. The metadata fast-filter keeps it cheap. For big gains, look at lazy initialization, CDS (class data sharing), or GraalVM native images with Spring AOT. AOT evaluates the conditions at build time.

## Pitfalls

- Using `@ConditionalOnBean` in application configuration, where ordering is not guaranteed.
- Putting auto-configuration classes under the application's component-scan package.
- Still registering auto-configurations in `spring.factories` after upgrading to Boot 3 (they are ignored).
- Naming your starter `spring-boot-starter-xyz`.
- Declaring a `@Bean` whose return type comes from an optional dependency, without a class-level `@ConditionalOnClass` (or a nested configuration class with its own guard).
- Excluding auto-configurations to "fix" a problem before you read the conditions report.
