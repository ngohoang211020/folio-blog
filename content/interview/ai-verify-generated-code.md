---
title: How do you verify AI-generated code before merging it?
topic: ai-dev
kind: concept
difficulty: medium
tags: [ai, code-review, testing, verification, mutation-testing, static-analysis, supply-chain]
order: 20
spokenAnswer: >-
  I hold it to the same bar as any pull request. I add extra doubt in the places where generated code tends to be
  wrong. The first rule is that I must understand every line. If I cannot explain why something is there, it does not
  get merged. Then I look at the tests before the code. Generated tests often mirror the implementation and assert
  almost nothing. I want tests for edge cases like nulls, empty collections, time zones, money rounding, and concurrent
  access. For critical code, I run mutation testing with PIT to see whether the tests really catch bugs. Next, I check
  that every API and dependency really exists in the versions we use. Made up methods and fake packages are a real
  supply chain risk. I review the quiet failure areas carefully. That means transaction boundaries, thread safety,
  error handling, resource cleanup, authorization checks, and N plus one queries. Static analysis, dependency scanning,
  and secret scanning run in CI, so the machine catches what humans miss. If performance matters, I measure it with a
  benchmark or a load test instead of trusting a claim. Finally, I check fit. It should follow our architecture and not
  duplicate a utility we already have.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

AI-generated code fails in a different way from human code. It is **fluent, confident, and plausible**, so errors hide in places that *look* finished. You check it in layers:

1. **Understand it**: every line, or it doesn't merge.
2. **Distrust the tests**: check what they assert. Use mutation testing for critical paths.
3. **Verify reality**: the APIs, versions, and dependencies really exist and are safe.
4. **Review the quiet failure zones**: transactions, concurrency, security, resources, performance.
5. **Automate the safety net**: compiler, static analysis, architecture rules, and scanners in CI.
6. **Check fit**: conventions, no duplication, and scope limited to what was asked.

## Why AI code needs a slightly different review

| Typical human bug | Typical AI bug |
|---|---|
| Typos, a forgotten edge case, inconsistent naming | Clean-looking code that calls a method that doesn't exist |
| Code style varies, and the intent shows in commit history | Very consistent style that hides a wrong assumption |
| Usually a small, focused change | Often larger than needed, with "helpful" extras |
| Tests written after debugging real failures | Tests generated from the implementation, so they agree with its bugs |
| Uses the team's utilities | Reinvents utilities, or adds a new dependency |

So the reviewer's job changes. It moves from "spot the typo" to **"challenge the assumptions"**.

## The verification pipeline

```mermaid
flowchart TD
    A["AI-generated change"] --> B["Author self-review: can I explain every line?"]
    B --> C["Compile with -Werror + Error Prone"]
    C --> D["Unit + integration tests (Testcontainers)"]
    D --> E["Diff coverage + PIT mutation testing on critical modules"]
    E --> F["ArchUnit, SpotBugs, Sonar quality gate"]
    F --> G["Dependency, licence and secret scanning"]
    G --> H["Human review focused on risk areas"]
    H --> I{"Perf sensitive?"}
    I -- yes --> J["JMH benchmark / load test"]
    I -- no --> K["Merge"]
    J --> K
```

## 1. Understanding: the non-negotiable

Read the diff from top to bottom. For each block, ask: *why is this here, and what happens if I delete it?* Maybe the assistant added a `synchronized`, a `@Transactional(propagation = REQUIRES_NEW)`, a `catch (Exception e)`, or a retry loop. You must be able to justify each one. Unexplained "defensive" code is often where bugs live.

## 2. Tests: check the tests before the code

Generated tests often have three problems. They assert too little. They mock the thing under test. Or they lock in the implementation's bug as expected behavior.

```java
// Weak generated test: passes, proves almost nothing
@Test
void calculatesDiscount() {
    var result = pricing.applyDiscount(new BigDecimal("100.00"), 0.15);
    assertNotNull(result);
}

// What I want: exact values, rounding, boundaries and invalid input
@ParameterizedTest
@CsvSource({
        "100.00, 0.15, 85.00",
        "0.01,   0.50, 0.00",   // HALF_EVEN rounds 0.005 down to 0.00
        "0.03,   0.50, 0.02",   // 0.015 rounds to 0.02 (even)
        "100.00, 0.00, 100.00"
})
void appliesDiscountWithBankersRounding(String price, double rate, String expected) {
    assertThat(pricing.applyDiscount(new BigDecimal(price), rate))
            .isEqualByComparingTo(expected);
}

@Test
void rejectsRateAboveOne() {
    assertThatThrownBy(() -> pricing.applyDiscount(new BigDecimal("10.00"), 1.2))
            .isInstanceOf(IllegalArgumentException.class);
}
```

For critical modules (money, permissions, state machines), use **PIT mutation testing**. It answers the question "would these tests catch a bug?" It changes the bytecode (flips `<` to `<=`, removes calls, negates conditions) and checks that some test fails:

```xml
<plugin>
  <groupId>org.pitest</groupId>
  <artifactId>pitest-maven</artifactId>
  <configuration>
    <targetClasses><param>com.example.pricing.*</param></targetClasses>
    <mutationThreshold>80</mutationThreshold> <!-- fail the build below 80% killed mutants -->
  </configuration>
</plugin>
```

## 3. Verify reality: APIs, versions, dependencies

- **Methods exist in your versions.** Common misses are Spring Boot 2 vs 3 APIs (`javax` vs `jakarta`, the removed `WebSecurityConfigurerAdapter`), Hibernate 5 vs 6 behavior, and older Kafka client configs. The compiler catches methods that don't exist. It does *not* catch one that is deprecated or whose meaning changed.
- **Configuration keys exist.** Spring Boot silently ignores a misspelled or invented `application.yml` property. Check against the docs, or turn on configuration metadata validation in the IDE.
- **Dependencies are real and safe.** Models sometimes suggest packages that don't exist. Attackers then register those names ("slopsquatting"). Before you add any dependency, check the group ID and publisher, how active the maintenance is, and the license. Then run SCA (OWASP Dependency-Check, Snyk, GitHub Dependabot).

## 4. Review the quiet failure zones

In these areas, wrong code still compiles and often passes happy-path tests.

| Area | What to look for |
|---|---|
| Transactions | `@Transactional` on private methods or with self-invocation (the proxy is not applied); remote calls inside transactions; wrong propagation |
| Concurrency | Shared mutable state in singletons, `HashMap` across threads, check-then-act races, missing `volatile`, unbounded executors |
| Error handling | Swallowed exceptions, `catch (Exception)` that hides `InterruptedException`, retries with no backoff or idempotency |
| Resources | Streams or connections without try-with-resources, `@Async` without a bounded executor |
| Security | Missing authorization checks, SQL/JPQL built by string concatenation, logging tokens or PII, SSRF through user-supplied URLs, unsafe deserialization |
| Data access | N+1 with lazy associations, `findAll()` with no paging, missing indexes for new queries |
| Time and money | `LocalDateTime` where you need an instant, `double` for money, `YYYY` vs `yyyy` in formatters |

Here is a classic example. It compiles, passes unit tests, and is wrong:

```java
@Service
public class OrderService {

    public void placeOrder(OrderRequest req) {
        // ... validation ...
        saveOrder(req); // self-invocation: the @Transactional proxy is bypassed
    }

    @Transactional
    public void saveOrder(OrderRequest req) {
        orderRepository.save(Order.from(req));
        outboxRepository.save(OutboxEvent.orderPlaced(req)); // not atomic with the line above
    }
}
```

The fix is to put `@Transactional` on the public entry point, or to move `saveOrder` into another bean. What proves it is an integration test. It forces the outbox insert to fail and asserts that no order row remains.

## 5. Automate the safety net

| Layer | Tools |
|---|---|
| Compiler | `-Xlint:all -Werror`, Error Prone |
| Bug patterns / smells | SpotBugs (+ FindSecBugs), Sonar quality gate |
| Architecture | ArchUnit rules for layering and forbidden dependencies |
| Tests | JUnit 5, Testcontainers, JaCoCo diff coverage, PIT |
| Supply chain | OWASP Dependency-Check / Snyk, license checks, Renovate |
| Secrets | gitleaks, platform secret scanning |
| Ownership | CODEOWNERS with required human approval |

Automation cannot judge intent. But it frees human reviewers to focus on design, correctness, and risk.

## 6. Check fit and scope

- Does it reuse existing utilities (`Money`, `Clock` injection, error handlers) instead of reinventing them?
- Does it follow the project's patterns (records for DTOs, ProblemDetail errors, package layout)?
- Did it change things outside the task's scope, like reformatting unrelated files or "improving" config?

## Production story

A teammate's PR added idempotency to a payment webhook endpoint. The generated code checked `if (!repository.existsByEventId(id))` and then inserted. That is a textbook check-then-act race. Unit tests were green because they ran on one thread. In review, I asked for a concurrent integration test. Two threads delivered the same event against PostgreSQL in Testcontainers. It created duplicate rows in about one run out of five. The fix was a unique constraint on `event_id`, plus catching `DataIntegrityViolationException` as "already processed". That turned a race into a database guarantee. We then added the pattern to our repo instruction file, so the assistant would suggest it next time.

## Common follow-ups

- **Is code review enough on its own?** No. Humans are bad at spotting what's *missing*. Tests, mutation testing, and scanners cover that.
- **Should AI review AI code?** An AI reviewer is a useful extra pass for obvious issues. It does not replace a human owner who is accountable.
- **How much coverage is enough?** About 80% coverage on changed lines is a reasonable gate. For critical code, mutation score is a better signal.
- **How do you verify performance claims?** Use JMH for micro-level code. Use a load test (Gatling, k6) with realistic data for endpoints. Then watch production metrics after release.
- **What if the author can't explain the code?** It goes back. That's the clearest rule and the easiest to enforce.

## Pitfalls

- Trusting green tests without reading what they assert.
- Expecting the compiler to catch API changes in meaning between versions.
- Approving large diffs because they "look clean".
- Adding a dependency just because the assistant suggested it.
- Missing self-invocation and proxy issues with `@Transactional`, `@Async`, `@Cacheable`.
- Ignoring unknown config keys that Spring silently drops.
- Skipping concurrency tests for code that handles retries, webhooks, or idempotency.
