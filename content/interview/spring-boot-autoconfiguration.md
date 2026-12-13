---
title: How does Spring Boot auto-configuration work? How would you write a custom starter?
topic: spring
kind: concept
difficulty: medium
tags: [spring-boot, autoconfiguration, starter]
order: 30
spokenAnswer: >-
  At SpringBootApplication includes EnableAutoConfiguration, which loads the classes listed in the
  AutoConfiguration dot imports file of every jar on the classpath. Each auto-configuration class is guarded by
  conditions, like ConditionalOnClass, ConditionalOnMissingBean and ConditionalOnProperty, so it only creates beans
  when the library is present and I haven't defined my own. That's why defining my own DataSource bean makes Boot back off.
  To debug I run with dash dash debug to get the conditions evaluation report, or use the actuator conditions endpoint.
  A custom starter is an autoconfigure module with a configuration class, typed ConfigurationProperties, conditions
  and the imports file, plus a starter module that just pulls dependencies. We used this to standardize logging,
  tracing and HTTP client settings across forty services.
createdAt: 2026-12-13T00:00:00.000Z
---

## Mechanism
- `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` (Boot 2.7+/3; replaces `spring.factories`).
- Conditions: `@ConditionalOnClass`, `@ConditionalOnMissingBean`, `@ConditionalOnProperty`, `@ConditionalOnWebApplication`…
- Ordering: `@AutoConfiguration(after = DataSourceAutoConfiguration.class)`.
- Debug: `--debug` → *CONDITIONS EVALUATION REPORT*; `/actuator/conditions`.

## Custom starter

```java
@AutoConfiguration
@ConditionalOnClass(RestClient.class)
@EnableConfigurationProperties(AcmeHttpProperties.class)
public class AcmeHttpAutoConfiguration {
    @Bean
    @ConditionalOnMissingBean
    RestClient acmeRestClient(AcmeHttpProperties props, RestClient.Builder b) {
        return b.baseUrl(props.baseUrl())
                .requestInterceptor(new CorrelationIdInterceptor())
                .build();
    }
}

@ConfigurationProperties("acme.http")
public record AcmeHttpProperties(String baseUrl, Duration timeout) {}
```

```
# src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports
com.acme.http.AcmeHttpAutoConfiguration
```

Test with `ApplicationContextRunner` (fast, no full context).
