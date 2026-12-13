---
title: How do you use AI coding assistants effectively as a senior engineer?
topic: ai-dev
kind: concept
difficulty: medium
tags: [ai, copilot, claude, productivity, prompting, coding-agents, context-engineering]
order: 10
spokenAnswer: >-
  I treat the assistant like a very fast pair programmer who has read a lot of code but knows nothing about my system
  and is sometimes confidently wrong. So the quality of what I get back depends mostly on the context I give it. Before
  asking for code I point it at the relevant classes, our conventions, the constraints, and what done looks like, ideally
  as a failing test. For anything bigger than a small function I ask for a plan first, I correct the plan, and only then
  let it implement in small steps that I can compile, test and review one at a time. When something breaks I feed back
  the real compiler error or test output rather than saying it does not work. Where it really shines for me is writing
  tests and fixtures, mechanical refactors and upgrades, reading unfamiliar legacy code, SQL and scripts, and first drafts
  of docs. Where I slow down is concurrency, transactions, security, performance-critical paths and newer library APIs,
  because that is where it hallucinates or produces code that looks right and is subtly wrong. And I own every line I
  merge, so if I cannot explain it, it does not go in.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

An AI assistant is a **force multiplier on your judgment**, not a replacement for it. Senior engineers get good results by:

- **Engineering the context** — files, conventions, constraints, acceptance criteria.
- **Plan → review → implement in small steps**, each one verifiable.
- **Using tests as the contract** and real tool output as feedback.
- **Choosing tasks well** — high leverage where verification is cheap, extra caution where errors are subtle.
- **Owning the result** — same review bar as any PR.

## How it works under the hood (and why that matters for how you use it)

You don't need to be an ML engineer, but a few mechanics explain most good and bad behaviour:

| Mechanic | Consequence | What you do about it |
|---|---|---|
| The model predicts likely next tokens from training data plus your context | It produces *plausible* code, which is not the same as *correct* code | Verify with compiler, tests, and review |
| Training data has a cutoff and is dominated by older versions | It may use `javax.*`, `WebSecurityConfigurerAdapter`, or deprecated APIs | State versions explicitly: "Spring Boot 3.4, Java 21" |
| It only knows what's in the context window | It reinvents utilities you already have | Point at existing classes, keep an instruction file |
| Long contexts dilute attention | Very long sessions drift and forget early constraints | Start fresh sessions per task, restate key rules |
| Agents can run tools (build, tests, grep) | Feedback loops make output much better | Give agents a reliable `./mvnw verify` and let them iterate |

The practical takeaway: **the bottleneck is context and verification, not typing speed.**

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

> In `ProductQueryService` (Spring Boot 3.4, Java 21), add read-through caching for `findBySku`. Use the existing `CacheConfig` with Caffeine, max 10k entries, 5-minute TTL. Cache misses must not be cached when the product is not found. Evict in `ProductCommandService.update`. Follow the test style in `OrderQueryServiceTest`. First propose a plan; don't write code yet.

Notice what it includes: location, versions, existing infrastructure to reuse, exact behaviour, edge case, where to evict, a style reference, and "plan first".

### 2. Plan, then implement in small steps

For a multi-file change I want the plan as a list of files and changes. Reviewing a 15-line plan is far cheaper than reviewing a 500-line diff built on a wrong assumption.

### 3. Tests as the contract

Writing (or at least specifying) the test first gives the model an unambiguous target and gives me a way to verify it:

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

Then the implementation it proposes should look like this, and I can check every annotation against the tests:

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

The comment shows the kind of subtle detail I double-check myself: Spring's cache abstraction unwraps `Optional`, so `#result` refers to the contained value. Assistants often get this wrong one way or the other, and the `notFoundIsNotCached` test is what proves it.

### 4. Feedback with real signals

Paste the actual compiler error, stack trace, failing assertion, `EXPLAIN ANALYZE` output, or profiler flame graph summary. "It doesn't work" gives the model nothing; a stack trace gives it a precise target.

### 5. Self-review the whole diff

Before opening a PR I read the full diff as if a colleague wrote it: does it duplicate something, add an unnecessary dependency, swallow exceptions, change behaviour outside the scope?

## Where it helps and where to be careful

| High leverage (cheap to verify) | Be careful (subtle failure modes) |
|---|---|
| Unit and integration tests, fixtures, test data builders | Concurrency, memory visibility, locking |
| Boilerplate: DTO records, mappers, config properties | Transaction boundaries and propagation |
| Mechanical refactors and version upgrades | AuthN/AuthZ, crypto, input validation |
| Explaining legacy code, generating sequence diagrams | Performance-critical loops and queries |
| SQL drafts, regex, shell and build scripts | Very new or niche library APIs |
| Docs, runbooks, ADR first drafts | Business rules that were never written down |

A useful heuristic: **use AI where being wrong is loud** (fails to compile, test goes red) and **slow down where being wrong is quiet** (race condition, missing authorization check, N+1 query).

## Chat assistant vs autocomplete vs agent

| Mode | Best for | Watch out for |
|---|---|---|
| Inline autocomplete | Small local completions, repetitive code | Accepting without reading |
| Chat | Explaining code, designing, drafting a function | Copy-pasting code out of context |
| Coding agent (edits files, runs commands) | Multi-file changes with a test suite to iterate against | Large diffs, scope creep, needs sandbox and clear stop conditions |

## Production story

I had to migrate a service from Spring Boot 2.7 to 3.x: `javax` to `jakarta`, Spring Security's new lambda DSL, Hibernate 6 query changes, and the move to Micrometer Observation. I wrote a short plan with the agent, then let it do one concern per commit, running `./mvnw verify` after each. The mechanical parts — imports, security config, property renames — were done in an afternoon. Where it struggled was exactly where I expected: two HQL queries whose semantics changed under Hibernate 6, and an implicit behaviour change in trailing-slash matching. Integration tests with Testcontainers caught both. The total migration took about two days instead of the week we had estimated, and none of the time saved came from skipping review.

## Common follow-ups

- **How do you prevent hallucinated APIs?** State exact versions, ask it to cite the class it uses, and let the compiler and dependency resolution be the judge. Never add a dependency you haven't checked exists and is maintained.
- **Do you let it write the tests and the code?** Yes, but I review the tests first, because tests that mirror the implementation prove nothing. For critical code I add mutation testing.
- **How do you keep the team consistent?** Shared instruction files in the repo, a small library of proven prompts, and the same CI gates for everyone.
- **What do you never paste into it?** Secrets, credentials, customer data, production dumps — even with an enterprise plan.
- **Has it made you faster?** On well-scoped work with good tests, noticeably. On ambiguous design problems the speed-up is smaller; there it's more useful as a sparring partner than an author.

## Pitfalls

- Asking for a whole feature in one prompt and then reviewing a giant diff.
- Not stating library and language versions.
- Accepting tests that assert nothing meaningful.
- Letting the assistant introduce new dependencies or patterns that conflict with the codebase.
- Continuing one very long session until the model forgets your constraints.
- Measuring productivity in generated lines rather than delivered, working outcomes.
- Losing the ability to debug the code because you never understood it.
