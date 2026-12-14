---
title: How do you use AI coding assistants effectively as a senior engineer?
topic: ai-dev
kind: concept
difficulty: medium
tags: [ai, copilot, claude, productivity, prompting, coding-agents, context-engineering]
order: 10
spokenAnswer: >-
  I treat the assistant like a very fast pair programmer. It has read a lot of code, but it knows nothing about my
  system, and it is sometimes confidently wrong. So what I get back depends mostly on the context I give it. Before I
  ask for code, I point it at the relevant classes, our conventions, the constraints, and what done looks like. Ideally
  that is a failing test. For anything bigger than a small function, I ask for a plan first. I correct the plan. Only
  then do I let it implement in small steps that I can compile, test, and review one at a time. When something breaks,
  I give it the real compiler error or test output. I don't just say it does not work. It really shines at writing
  tests and fixtures, mechanical refactors and upgrades, reading unfamiliar legacy code, SQL and scripts, and first
  drafts of docs. I slow down for concurrency, transactions, security, performance critical paths, and newer library
  APIs. That is where it makes things up, or writes code that looks right but is subtly wrong. And I own every line I
  merge. If I cannot explain it, it does not go in.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

An AI assistant **multiplies your judgment**. It does not replace it. Senior engineers get good results by:

- **Engineering the context**: files, conventions, constraints, and acceptance criteria.
- **Plan, review, then implement in small steps**, where you can check each step.
- **Using tests as the contract** and real tool output as feedback.
- **Choosing tasks well**: lean on it where checking is cheap, and take extra care where errors are subtle.
- **Owning the result**: it gets the same review bar as any PR.

## How it works under the hood (and why that matters for how you use it)

You don't need to be an ML engineer. But a few mechanics explain most of the good and bad behavior:

| Mechanic | Consequence | What you do about it |
|---|---|---|
| The model predicts likely next tokens from training data plus your context | It writes *plausible* code, and plausible is not the same as *correct* | Check it with the compiler, tests, and review |
| Training data has a cutoff, and older versions dominate it | It may use `javax.*`, `WebSecurityConfigurerAdapter`, or deprecated APIs | Name the versions: "Spring Boot 3.4, Java 21" |
| It only knows what's in the context window | It reinvents utilities you already have | Point it at existing classes and keep an instruction file |
| Long contexts spread its attention thin | Very long sessions drift and forget early constraints | Start a fresh session per task and restate key rules |
| Agents can run tools (build, tests, grep) | Feedback loops make the output much better | Give agents a reliable `./mvnw verify` and let them iterate |

The practical lesson: **the bottleneck is context and verification, not typing speed.**

## The workflow I actually use

```mermaid
flowchart TD
    A["Define the goal and done criteria"] --> B["Gather context: files, conventions, versions"]
    B --> C["Ask for a plan, not code"]
    C --> D{"Plan correct?"}
    D -- no --> C
    D -- yes --> E["Implement one small step"]
    E --> F["Compile + run tests"]
    F --> G{"Green and I understand it?"}
    G -- no --> H["Feed back exact errors / ask why"]
    H --> E
    G -- yes --> I{"More steps?"}
    I -- yes --> E
    I -- no --> J["Self-review the full diff like a PR"]
    J --> K["Open PR for human review"]
```

### 1. Context first

A weak prompt: *"Add caching to the product service."*

A strong prompt:

> In `ProductQueryService` (Spring Boot 3.4, Java 21), add read-through caching for `findBySku`. Use the existing `CacheConfig` with Caffeine, max 10k entries, 5-minute TTL. Do not cache misses when the product is not found. Evict in `ProductCommandService.update`. Follow the test style in `OrderQueryServiceTest`. First propose a plan; don't write code yet.

Look at what it includes. It has the location, the versions, existing infrastructure to reuse, the exact behavior, an edge case, where to evict, a style reference, and "plan first".

### 2. Plan, then implement in small steps

For a change across many files, I want the plan as a list of files and changes. Reviewing a 15-line plan is far cheaper than reviewing a 500-line diff built on a wrong assumption.

### 3. Tests as the contract

Write the test first, or at least describe it. That gives the model a clear target. It also gives me a way to check the result:

```java
@SpringBootTest
class ProductQueryServiceCacheTest {

    @Autowired ProductQueryService queryService;
    @Autowired ProductCommandService commandService;
    @MockitoSpyBean ProductRepository repository; // Spring Framework 6.2+ replacement for @SpyBean

    @Test
    void secondLookupIsServedFromCache() {
        queryService.findBySku("SKU-1");
        queryService.findBySku("SKU-1");

        verify(repository, times(1)).findBySku("SKU-1");
    }

    @Test
    void notFoundIsNotCached() {
        assertThat(queryService.findBySku("MISSING")).isEmpty();
        assertThat(queryService.findBySku("MISSING")).isEmpty();

        verify(repository, times(2)).findBySku("MISSING");
    }

    @Test
    void updateEvictsEntry() {
        queryService.findBySku("SKU-1");
        commandService.update(new UpdateProduct("SKU-1", "New name"));
        queryService.findBySku("SKU-1");

        verify(repository, times(2)).findBySku("SKU-1");
    }
}
```

The implementation it proposes should then look like this. I can check every annotation against the tests:

```java
@Service
public class ProductQueryService {

    private final ProductRepository repository;

    public ProductQueryService(ProductRepository repository) {
        this.repository = repository;
    }

    // Spring's cache abstraction unwraps Optional: #result is the Product itself,
    // and an empty Optional shows up as null, so this skips caching "not found"
    @Cacheable(cacheNames = "productsBySku", unless = "#result == null")
    public Optional<Product> findBySku(String sku) {
        return repository.findBySku(sku);
    }
}
```

The comment shows the kind of subtle detail I check myself. Spring's cache abstraction unwraps `Optional`, so `#result` refers to the value inside. Assistants often get this wrong in one direction or the other. The `notFoundIsNotCached` test is what proves it.

### 4. Feedback with real signals

Paste the actual compiler error, stack trace, failing assertion, `EXPLAIN ANALYZE` output, or a summary of the profiler flame graph. "It doesn't work" gives the model nothing. A stack trace gives it a precise target.

### 5. Self-review the whole diff

Before I open a PR, I read the full diff as if a colleague wrote it. Does it duplicate something? Does it add a dependency we don't need? Does it swallow exceptions? Does it change behavior outside the scope?

## Where it helps and where to be careful

| High leverage (cheap to verify) | Be careful (subtle failure modes) |
|---|---|
| Unit and integration tests, fixtures, test data builders | Concurrency, memory visibility, locking |
| Boilerplate: DTO records, mappers, config properties | Transaction boundaries and propagation |
| Mechanical refactors and version upgrades | AuthN/AuthZ, crypto, input validation |
| Explaining legacy code, generating sequence diagrams | Performance-critical loops and queries |
| SQL drafts, regex, shell and build scripts | Very new or niche library APIs |
| Docs, runbooks, first drafts of ADRs | Business rules that nobody ever wrote down |

Here's a useful rule of thumb. **Use AI where being wrong is loud** (it fails to compile, a test goes red). **Slow down where being wrong is quiet** (a race condition, a missing authorization check, an N+1 query).

## Chat assistant vs autocomplete vs agent

| Mode | Best for | Watch out for |
|---|---|---|
| Inline autocomplete | Small local completions, repetitive code | Accepting without reading |
| Chat | Explaining code, designing, drafting a function | Copy-pasting code out of context |
| Coding agent (edits files, runs commands) | Changes across many files, with a test suite to iterate against | Large diffs and scope creep; it needs a sandbox and clear stop conditions |

## Production story

I had to migrate a service from Spring Boot 2.7 to 3.x. That meant `javax` to `jakarta`, Spring Security's new lambda DSL, Hibernate 6 query changes, and the move to Micrometer Observation. I wrote a short plan with the agent. Then I let it handle one concern per commit and run `./mvnw verify` after each one. The mechanical parts (imports, security config, property renames) were done in an afternoon. It struggled exactly where I expected. Two HQL queries had changed meaning under Hibernate 6. And there was a hidden behavior change in trailing-slash matching. Integration tests with Testcontainers caught both. The whole migration took about two days instead of the week we had estimated. None of the saved time came from skipping review.

## Common follow-ups

- **How do you prevent hallucinated APIs?** State exact versions. Ask it to name the class it uses. Let the compiler and dependency resolution be the judge. Never add a dependency until you've checked that it exists and is maintained.
- **Do you let it write the tests and the code?** Yes, but I review the tests first. Tests that just mirror the implementation prove nothing. For critical code, I add mutation testing.
- **How do you keep the team consistent?** Shared instruction files in the repo, a small library of proven prompts, and the same CI gates for everyone.
- **What do you never paste into it?** Secrets, credentials, customer data, and production dumps. This holds even with an enterprise plan.
- **Has it made you faster?** On well-scoped work with good tests, yes, clearly. On unclear design problems, the speed-up is smaller. There it works better as a sparring partner than as an author.

## Pitfalls

- Asking for a whole feature in one prompt, then reviewing a giant diff.
- Not stating library and language versions.
- Accepting tests that assert nothing meaningful.
- Letting the assistant bring in new dependencies or patterns that clash with the codebase.
- Running one very long session until the model forgets your constraints.
- Measuring productivity in generated lines instead of delivered, working outcomes.
- Losing the ability to debug the code because you never understood it.
