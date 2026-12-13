-- Auto-generated Interview Prep seed (idempotent)

INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ai-security-risks', 'What security risks come with AI-assisted development and LLM features, and how do you mitigate them?', 'ai-dev', 'concept', 'hard', '["ai","security","prompt-injection","supply-chain"]', 'For AI coding tools, the main risks are insecure suggestions, like string-concatenated SQL or missing authorization checks, leaking secrets or proprietary code into prompts, and supply-chain attacks through hallucinated package names that attackers register, sometimes called slopsquatting. I mitigate with an approved enterprise tool that doesn''t train on our data, secret scanning, dependency allow-lists and the same security review and scanners as for human code. If we build LLM features, the big one is prompt injection: untrusted content, like an email or a web page, contains instructions that hijack the model, especially dangerous when the model can call tools. So I treat model output as untrusted input, give tools least privilege, require human confirmation for sensitive actions, validate and constrain outputs, and never put secrets in prompts. OWASP''s Top 10 for LLM applications is a good checklist.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Using AI coding tools

| Risk | Mitigation |
|---|---|
| Insecure code patterns | SAST in CI, security-focused review, secure-coding prompts/instructions |
| Secrets / IP in prompts | enterprise plans with no training on data, secret scanning, redaction |
| Hallucinated / typosquatted packages | dependency allow-list, verify package & publisher, lockfiles, SCA scanning |
| License contamination | license scanning, code-reference filters |
| Over-permissive agents | sandboxed environments, scoped tokens, review before push/deploy |

## Building LLM features (OWASP Top 10 for LLM apps)
- **Prompt injection** (direct & indirect): separate instructions from data, treat retrieved content as untrusted.
- **Excessive agency**: least-privilege tools, allow-listed actions, human-in-the-loop for payments/deletes/emails.
- **Insecure output handling**: never execute/render model output without validation (XSS, SQL, shell).
- **Sensitive data disclosure**: no secrets in system prompts; filter PII; tenant isolation in RAG retrieval.
- **Unbounded consumption**: rate limits, token budgets, timeouts.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ai-team-workflow', 'How would you introduce AI tools into a backend team while keeping code quality high?', 'ai-dev', 'concept', 'medium', '["ai","leadership","process","clean-code"]', 'I''d start with clear guidelines rather than a ban or a free-for-all: which tools are approved, what data may never go into prompts, and that the author is fully accountable for AI-assisted code, same review bar, no exceptions. I''d encode our standards where the tools read them, like repository instruction files describing architecture, conventions and testing rules, so generated code fits the codebase. Quality gates stay automated in CI: formatting, static analysis, architecture tests, coverage on changed code and security scans. I''d pilot with a few volunteers on well-suited work, like test coverage, migrations and refactoring, measure outcomes such as lead time, review time, escaped defects and developer satisfaction, and share what works in short demos. I''d also watch for risks: juniors not learning fundamentals, so they still need to explain their code, and larger PRs, so I keep changes small.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Rollout plan
1. **Policy**: approved tools, data classification (no secrets/PII/customer data), accountability = author.
2. **Context in repo**: instruction files (architecture, naming, testing, error handling), example code, ADRs.
3. **Guardrails in CI**: Spotless, Checkstyle/Error Prone, ArchUnit, coverage on diff, SAST/SCA, required human review.
4. **Pilot**: 3–5 engineers, suitable tasks (tests, refactors, migrations, docs).
5. **Measure**: DORA metrics, PR size & review time, defect escape rate, survey.
6. **Scale & coach**: share prompts/patterns, pair sessions, update guidelines.

## Watch-outs

| Risk | Countermeasure |
|---|---|
| Bigger, harder-to-review PRs | PR size limits, stacked PRs |
| Skill atrophy for juniors | explain-your-code in review, pairing, deliberate practice |
| Inconsistent architecture | repo instructions + ArchUnit |
| False confidence in tests | mutation testing on critical modules |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ai-use-ai-tools-effectively', 'How do you use AI coding assistants effectively as a senior engineer?', 'ai-dev', 'concept', 'medium', '["ai","copilot","claude","productivity"]', 'I treat the AI like a fast junior pair programmer: great at drafts, boilerplate and exploring options, but I own every line that gets merged. I get the best results by giving rich context: the relevant files, conventions, constraints and what done looks like, and by breaking work into small, verifiable steps instead of asking for a whole feature at once. I often ask it to plan first, then implement, then write tests, and I review the plan before any code. It''s strongest for tests, migrations, refactoring with clear rules, reading unfamiliar code, and writing documentation. I''m careful in areas where it''s confidently wrong: concurrency, security, performance, and recent library APIs. And I keep the team aligned with shared prompt files or agent instructions in the repo, so the output follows our architecture and style.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Workflow that works
1. **Context first**: point to the relevant modules, conventions (CLAUDE.md / AGENTS.md / repo instructions), constraints, acceptance criteria.
2. **Plan → review → implement**: ask for a plan, correct it, then let it code in small steps.
3. **Tests as the contract**: write or generate failing tests first; let the AI make them pass.
4. **Iterate with feedback**: paste compiler errors, test output, profiler data — not "it doesn''t work".
5. **Review like a PR from a colleague** (see the verification question).

## Good vs risky uses

| High leverage | Be careful |
|---|---|
| tests, fixtures, test data | concurrency & memory model |
| boilerplate (DTOs, mappers, configs) | security-sensitive code (authz, crypto) |
| refactors with clear rules | performance-critical paths |
| explaining legacy code, writing docs | new/rare library APIs (hallucinations) |
| SQL drafts, regex, scripts | business rules you haven''t specified |

**Senior signal:** measure impact (lead time, defect rate), not "lines generated"; set team guidelines rather than everyone improvising.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ai-verify-generated-code', 'How do you verify AI-generated code before merging it?', 'ai-dev', 'concept', 'medium', '["ai","code-review","testing","verification"]', 'I apply the same bar as any pull request, plus extra skepticism in the places where AI tends to be wrong. First, I must understand every line; if I can''t explain it, it doesn''t get merged. Then tests: I check that tests actually assert behavior and edge cases, not just mirror the implementation, and I run them, ideally with mutation testing or coverage on the changed lines. I verify every API, method and dependency it uses really exists in our versions, since hallucinated methods and packages are common. I review concurrency, transactions, error handling and resource cleanup carefully, run static analysis and security scanners in CI, and for performance-sensitive code I benchmark rather than trust claims. Finally I check it fits our architecture and conventions, because AI happily duplicates code that already exists elsewhere in the codebase.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Verification checklist

| Area | Check |
|---|---|
| Understanding | I can explain every line; no "magic" copied in |
| Correctness | edge cases (null, empty, large, concurrent), off-by-one, time zones, money rounding |
| Tests | assert behavior, not implementation; negative cases; run locally + CI; mutation testing (PIT) for critical code |
| APIs & deps | methods exist in *our* versions; new dependencies are real, maintained, licensed |
| Concurrency/transactions | `@Transactional` boundaries, thread safety, resource closing |
| Security | input validation, authz checks, no secrets, safe SQL, SSRF/XXE |
| Performance | N+1, unbounded loads, blocking calls; benchmark if it matters |
| Fit | follows architecture & conventions; doesn''t duplicate existing utilities |

## Automate the safety net
Compiler warnings as errors · Error Prone/SpotBugs · Sonar quality gate · OWASP Dependency-Check/Snyk · ArchUnit rules · required review by a human owner.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('api-idempotency', 'How do you make a POST endpoint (e.g. payment) idempotent?', 'api', 'concept', 'hard', '["idempotency","payments","reliability"]', 'The client generates a unique idempotency key per logical operation and sends it in a header. On the server, before doing work, I atomically insert the key with status in progress, using a unique constraint in the database or SET NX in Redis. If the insert succeeds, I process the request and store the final response with the key. If the key already exists and is completed, I return the stored response without executing again. If it''s still in progress, I return 409 or ask the client to retry later. I also store a hash of the request body, so reusing the same key with a different payload is rejected. Keys expire after something like 24 hours. Downstream, I pass the same idempotency key to the payment provider, so the whole chain is safe under retries.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```sql
CREATE TABLE idempotency_keys (
  key           TEXT PRIMARY KEY,
  request_hash  TEXT NOT NULL,
  status        TEXT NOT NULL,          -- IN_PROGRESS | COMPLETED
  response_code INT,
  response_body JSONB,
  created_at    TIMESTAMPTZ DEFAULT now()
);
```

```java
public ResponseEntity<?> pay(String key, PayRequest req) {
    String hash = sha256(req);
    boolean inserted = repo.tryInsert(key, hash);              // INSERT … ON CONFLICT DO NOTHING
    if (!inserted) {
        var rec = repo.find(key);
        if (!rec.requestHash().equals(hash)) return status(422).body("key reused with different payload");
        if (rec.isInProgress()) return status(409).header("Retry-After", "1").build();
        return status(rec.responseCode()).body(rec.responseBody());   // replay
    }
    var result = paymentService.charge(req, key);                // pass key to PSP too
    repo.complete(key, 201, result);
    return status(201).body(result);
}
```

**Edge cases:** crash after charging but before `complete` → on retry, query PSP by idempotency key instead of charging again; TTL cleanup; per-user key scope.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('api-rest-best-practices', 'What makes a good REST API? Walk through your design guidelines.', 'api', 'concept', 'medium', '["rest","http","api-design"]', 'I model resources as nouns with plural paths, like slash orders slash id, and use HTTP methods with their real semantics: GET is safe, PUT and DELETE are idempotent, POST creates, PATCH partially updates. Status codes should be precise: 201 with a Location header on create, 400 for validation, 401 versus 403, 404, 409 for conflicts, 422 for business rule violations, and 429 for rate limits, with a consistent error body like RFC 9457 Problem Details. Lists are always paginated, preferably cursor-based, with filtering and sorting through query params. I version from day one, keep changes backward compatible, support idempotency keys on POST for payments, and document with OpenAPI, ideally contract-first. Security basics: authentication on everything, authorization per resource to avoid IDOR, and rate limits.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Checklist

| Area | Guideline |
|---|---|
| Resources | `/customers/{id}/orders`, nouns, plural, max 2 levels of nesting |
| Methods | GET safe · PUT/DELETE idempotent · POST create/actions · PATCH partial (JSON Merge Patch) |
| Status codes | 200/201(+`Location`)/204 · 400/401/403/404/409/422/429 · 500/503 |
| Errors | `application/problem+json` (RFC 9457) with `type`, `title`, `detail`, `traceId` |
| Pagination | cursor (`?after=…&limit=50`) for large/real-time data; return `next` link |
| Filtering/sort | `?status=PAID&sort=-createdAt` |
| Versioning | URI `/v1` or header; additive changes don''t need a new version |
| Idempotency | `Idempotency-Key` header for non-idempotent POSTs |
| Caching | `ETag` + `If-None-Match`, `Cache-Control` |
| Concurrency | `If-Match` with ETag → 412 on conflict (optimistic locking over HTTP) |
| Docs | OpenAPI 3, examples, generated clients |

```http
POST /v1/orders
Idempotency-Key: 6f1c…
→ 201 Created
Location: /v1/orders/ord_123
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('api-rest-grpc-graphql', 'REST vs gRPC vs GraphQL — when would you use each?', 'api', 'concept', 'medium', '["grpc","graphql","rest"]', 'REST over JSON is my default for public and partner APIs: universal tooling, cacheable with HTTP, easy to debug. gRPC uses HTTP 2 and Protobuf, so it''s compact and fast with strong contracts and code generation, plus streaming; I use it for internal service-to-service calls with high throughput or low latency, but browsers need a proxy and it''s harder to inspect. GraphQL lets clients ask for exactly the fields they need from one endpoint, which is great for frontends that aggregate many backend resources, like a mobile app, but it moves complexity to the server: N plus one in resolvers, which needs data loaders, query cost limits for security, and HTTP caching doesn''t work out of the box. A common setup is gRPC inside, REST outside, and a GraphQL or BFF layer for the frontend.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | REST | gRPC | GraphQL |
|---|---|---|---|
| Transport/format | HTTP/1.1+, JSON | HTTP/2, Protobuf | HTTP, JSON |
| Contract | OpenAPI (optional) | `.proto` (required, codegen) | schema (SDL) |
| Performance | good | best (binary, multiplexing) | depends on resolvers |
| Streaming | SSE/WebSocket | bi-directional built-in | subscriptions |
| Caching | HTTP caching | custom | custom (persisted queries) |
| Browser | native | needs gRPC-Web proxy | native |
| Best for | public APIs, CRUD | internal microservices | frontend aggregation / BFF |

**GraphQL pitfalls:** N+1 → `DataLoader` / `@BatchMapping` in Spring for GraphQL; depth & cost limits; authorization per field.

**gRPC pitfalls:** deadlines must be set on every call; load balancing needs L7 (long-lived HTTP/2 connections defeat L4 LB); backward compatibility via field numbers (never reuse them).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('api-versioning-compat', 'How do you evolve an API without breaking existing clients?', 'api', 'concept', 'medium', '["versioning","backward-compatibility","contracts"]', 'The main rule is to make only additive, backward-compatible changes: add optional fields and new endpoints, never rename or remove fields or change their meaning or type. Clients should be tolerant readers that ignore unknown fields. When a breaking change is unavoidable, I introduce a new version, either in the URL like v2 or via a header, run both side by side, mark the old one deprecated with Deprecation and Sunset headers, track who still calls it from metrics, and remove it after a migration window. Between internal services, I use consumer-driven contract tests like Pact or Spring Cloud Contract in CI so a provider can''t ship a breaking change by accident. The same discipline applies to Kafka event schemas, using a schema registry with compatibility checks.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Safe vs breaking

| Safe (additive) | Breaking |
|---|---|
| new optional request field | new required field |
| new response field | removing/renaming a field |
| new endpoint / enum value* | changing type or semantics |
| relaxing validation | tightening validation |

\*New enum values break clients that switch exhaustively — document "unknown values must be tolerated".

## Process for a breaking change
1. Ship `/v2` alongside `/v1`.
2. `Deprecation: true`, `Sunset: <date>` headers + changelog.
3. Monitor usage of v1 per client (API keys) → reach out.
4. Remove after the window.

## Guardrails
- Consumer-driven contracts (Pact / Spring Cloud Contract) in CI.
- OpenAPI diff in PR checks (`oasdiff`).
- Events: Avro/Protobuf + Schema Registry with `BACKWARD` compatibility.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('aws-dynamodb-key-design', 'How do you design DynamoDB partition and sort keys? What is a hot partition?', 'aws', 'concept', 'hard', '["aws","dynamodb","nosql","data-modeling"]', 'In DynamoDB you design the table around access patterns, not entities. I list every query first, then choose a partition key with high cardinality that spreads traffic evenly, like user id or order id, and a sort key that supports range queries within that partition, like a timestamp or a typed prefix such as ORDER hash date. Single-table design stores related entities together so one query fetches an aggregate. Global secondary indexes cover other access patterns. A hot partition happens when one key gets disproportionate traffic, like a celebrity user or a date as the partition key, which throttles requests even if total capacity is fine. Fixes are write sharding by adding a random suffix to the key, caching with DAX, or rethinking the key. Transactions and strong consistency exist but cost more.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Process
1. List access patterns (e.g. "get user''s orders in last 30 days", "get order by id").
2. Pick **PK** for even distribution, **SK** for ranges/hierarchies.
3. Add GSIs for remaining patterns (GSIs are eventually consistent).

| PK | SK | Item |
|---|---|---|
| `USER#42` | `PROFILE` | user profile |
| `USER#42` | `ORDER#2026-12-01#o-981` | order summary |
| `ORDER#o-981` | `ITEM#1` | order line |

```text
Query PK = "USER#42" AND begins_with(SK, "ORDER#2026-12")
```

## Hot partitions
- Causes: low-cardinality PK (`status`, `date`), viral item.
- Fixes: write sharding `PK = "LEADERBOARD#" + (hash % 10)` + scatter-gather reads, DAX/ElastiCache, adaptive capacity helps but isn''t magic.

**Limits to know:** item 400 KB, partition ~3,000 RCU / 1,000 WCU, transactions up to 100 items.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('aws-ha-architecture', 'Design a highly available Spring Boot service on AWS.', 'aws', 'concept', 'medium', '["aws","high-availability","architecture"]', 'I''d deploy across at least three availability zones in one region. Traffic enters through Route 53 and CloudFront if there''s cacheable content, then an Application Load Balancer with AWS WAF. The service runs as containers on ECS Fargate or EKS, in private subnets, with tasks spread across zones and autoscaling on CPU or request count. Data lives in RDS or Aurora with Multi-AZ for automatic failover, read replicas for reads, and ElastiCache Redis in cluster mode. Async work goes through SQS or MSK. Secrets come from Secrets Manager, config from Parameter Store, and IAM roles per task instead of access keys. Observability with CloudWatch or OpenTelemetry to a managed backend. For disaster recovery I''d define RTO and RPO first, then choose backups, pilot light, or a warm standby in a second region.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart TB
  U[Users] --> R53[Route 53] --> CF[CloudFront + WAF] --> ALB[ALB · 3 AZs]
  ALB --> S1[ECS/EKS tasks AZ-a] & S2[AZ-b] & S3[AZ-c]
  S1 & S2 & S3 --> AUR[(Aurora · Multi-AZ · replicas)]
  S1 & S2 & S3 --> EC[(ElastiCache Redis)]
  S1 & S2 & S3 --> Q[[SQS / MSK]]
  S1 & S2 & S3 -.-> SM[Secrets Manager]
```

| Concern | AWS building block |
|---|---|
| Compute | ECS Fargate (simple) / EKS (k8s ecosystem), Auto Scaling |
| Network | VPC, private subnets, NAT per AZ, VPC endpoints (S3, SQS) to cut NAT cost |
| Data | Aurora Multi-AZ, PITR backups; DynamoDB for key-value scale |
| Security | IAM task roles, Secrets Manager rotation, KMS, WAF, Security Groups |
| DR (by RTO/RPO) | backup & restore → pilot light → warm standby → multi-site active/active |

**Senior signal:** mention cost (NAT gateways, cross-AZ data transfer) and the Well-Architected pillars.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('aws-lambda-vs-containers', 'When would you choose AWS Lambda over ECS/EKS for a Java workload?', 'aws', 'concept', 'medium', '["aws","serverless","lambda"]', 'Lambda fits event-driven, spiky or low-volume workloads: S3 triggers, SQS consumers, scheduled jobs, webhooks. You pay per invocation, scale to zero, and don''t manage servers. The trade-offs for Java are cold starts, which I reduce with SnapStart, a small dependency footprint or GraalVM native images; a fifteen-minute limit; and concurrency that can overwhelm a relational database, so I''d use RDS Proxy. For steady, high-throughput APIs with long-lived connections, connection pools, or heavy frameworks like full Spring, containers on ECS or EKS are cheaper and more predictable. In practice I often mix them: the core API on containers, and Lambdas for glue code, async processing and scheduled tasks.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Lambda | ECS Fargate / EKS |
|---|---|---|
| Scaling | per request, to zero | tasks/pods, min ≥ 1 |
| Cost model | per invocation × duration | per vCPU/GB-hour |
| Max duration | 15 min | unlimited |
| Java cold start | 1–5 s (SnapStart / native → ~200 ms) | none after warm-up |
| DB connections | bursty → **RDS Proxy** | stable pools |
| Best for | events, glue, spiky/low traffic | steady APIs, long-running, heavy frameworks |

**Break-even:** above sustained moderate traffic, containers are usually cheaper. Watch Lambda concurrency limits and reserved concurrency to protect downstreams.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('aws-messaging-services', 'SQS vs SNS vs EventBridge vs Kinesis vs MSK — how do you choose?', 'aws', 'concept', 'medium', '["aws","messaging","sqs","kafka"]', 'SQS is a queue for decoupling work between a producer and competing consumers: at-least-once, scales without management, with FIFO queues when I need ordering per message group and deduplication. SNS is pub-sub fan-out: one message pushed to many subscribers, often SNS to several SQS queues so each consumer has its own buffer. EventBridge is an event bus with content-based routing rules, schema registry and SaaS integrations, good for event-driven integration with lower throughput. Kinesis Data Streams and MSK, managed Kafka, are ordered, replayable logs with partitions, for high-throughput streaming, event sourcing, or when multiple consumers need to re-read history. My rule: task queue, SQS; fan-out, SNS plus SQS; routing between domains, EventBridge; streaming and replay, Kafka or Kinesis.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Service | Model | Ordering | Replay | Typical use |
|---|---|---|---|---|
| **SQS** Standard / FIFO | queue, pull, competing consumers | FIFO per group | no | background jobs, buffering |
| **SNS** | pub/sub push | FIFO topics | no | fan-out to SQS/Lambda/HTTP/email |
| **EventBridge** | event bus + rules | no | archive & replay | cross-domain integration, SaaS events |
| **Kinesis** | partitioned log | per shard | yes (retention) | clickstream, analytics |
| **MSK** (Kafka) | partitioned log | per partition | yes | event streaming, Kafka ecosystem |

## SQS details worth knowing
- Visibility timeout > processing time; DLQ after `maxReceiveCount`.
- Long polling (`WaitTimeSeconds=20`) to reduce cost.
- Message size 256 KB → store payload in S3 (claim-check pattern).
- Consumers must be idempotent (at-least-once).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('be-connection-pool-sizing', 'How do you size a database connection pool (HikariCP)? What happens when it''s too small or too big?', 'backend', 'concept', 'medium', '["hikaricp","database","performance"]', 'Counterintuitively, smaller pools are usually faster. The database can only run as many queries truly in parallel as it has CPU cores and IO capacity, so a huge pool just adds context switching and lock contention. A starting point is around cores times two plus the number of disks on the database server, divided across all application instances. So if Postgres allows two hundred connections and I run twenty pods, each pod gets at most ten. Too small, and threads wait on getConnection, which shows up as Hikari pending threads and connection timeout errors. Too big, and the database is overloaded or hits max connections during a deploy, when old and new pods overlap. I monitor active, idle and pending metrics, set a short connection timeout to fail fast, keep transactions short, and use PgBouncer if there are many instances.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```yaml
spring.datasource.hikari:
  maximum-pool-size: 10          # per instance; × replicas (× 2 during rolling deploy!) ≤ DB max_connections
  minimum-idle: 10               # fixed-size pool is recommended
  connection-timeout: 2000       # fail fast (ms) instead of default 30s
  max-lifetime: 1500000          # < DB/proxy idle timeout
  leak-detection-threshold: 20000
```

## Formula (starting point, then load test)
`connections ≈ (db_cores × 2) + effective_spindles` — for the **whole cluster**, not per pod.

## Symptoms
| Too small | Too big |
|---|---|
| `hikaricp_connections_pending` > 0 | DB CPU thrashing, lock contention |
| `SQLTransientConnectionException` timeouts | `too many connections` during deploys |
| latency spikes under load | memory per connection on DB (Postgres ~10 MB) |

**Root causes of pool exhaustion** are usually long transactions (remote calls inside `@Transactional`), slow queries, or leaks — not the pool size. With virtual threads, the pool becomes the real concurrency limit.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('be-distributed-scheduling', 'A @Scheduled job runs on every replica. How do you run it exactly once across a cluster?', 'backend', 'concept', 'medium', '["scheduling","distributed-lock","jobs"]', 'With multiple replicas, each instance fires the same Scheduled method, so the job runs N times. The simple fix is a distributed lock, for example ShedLock, which stores a lock row in the database or Redis with lockAtMostFor, so only one instance runs it and a crashed node doesn''t hold the lock forever. But a lock alone isn''t enough for correctness: the job itself should be idempotent and process work in batches it can mark done, because a lock can expire while a slow job is still running. For heavier or more critical workloads I''d use a proper job system: Quartz in clustered mode, Kubernetes CronJobs, or a queue where a scheduler enqueues work and workers compete for messages, which also scales horizontally.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
@Scheduled(cron = "0 */5 * * * *")
@SchedulerLock(name = "expireReservations", lockAtMostFor = "4m", lockAtLeastFor = "30s")
public void expireReservations() {
    List<Reservation> batch;
    while (!(batch = repo.findExpired(500)).isEmpty()) {   // idempotent, batch-wise
        batch.forEach(r -> r.expire());
        repo.saveAll(batch);
    }
}
```

| Option | When |
|---|---|
| ShedLock (DB/Redis) | simple periodic jobs inside the service |
| Quartz clustered (JDBC job store) | many jobs, misfire handling, persistence |
| Kubernetes CronJob | batch jobs decoupled from the service |
| Scheduler → queue → workers | large workloads, parallelism, retries |
| `SELECT … FOR UPDATE SKIP LOCKED` | DB-backed work queue, competing consumers |

**Pitfalls:** lock expiry while still running (fencing tokens / idempotency), clock skew, long transactions in jobs.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('be-graceful-shutdown', 'How do you achieve zero-downtime deployments and graceful shutdown for a Spring Boot service?', 'backend', 'concept', 'medium', '["deployment","kubernetes","shutdown"]', 'On deploy, Kubernetes sends SIGTERM to the old pod and at the same time removes it from the service endpoints, but that removal propagates with a delay. So first I add a short preStop sleep so the load balancer stops sending new requests. Then Spring Boot''s graceful shutdown stops accepting new requests and waits for in-flight ones to finish, up to a timeout. Kafka consumers should stop polling and commit offsets, scheduled jobs should finish or be safely resumable, and thread pools should drain. The termination grace period must be longer than preStop plus the shutdown timeout. On the startup side, readiness probes keep traffic away until the app is warmed up. And database changes must be backward compatible with both versions running at once, using expand and contract migrations.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```yaml
# application.yml
server.shutdown: graceful
spring.lifecycle.timeout-per-shutdown-phase: 20s
management.endpoint.health.probes.enabled: true
```

```yaml
# deployment.yaml
spec:
  terminationGracePeriodSeconds: 45          # > preStop + shutdown timeout
  containers:
    - lifecycle:
        preStop:
          exec: { command: ["sh", "-c", "sleep 10"] }   # let endpoints/LB catch up
      readinessProbe:
        httpGet: { path: /actuator/health/readiness, port: 8080 }
      livenessProbe:
        httpGet: { path: /actuator/health/liveness, port: 8080 }
```

## Checklist
- In-flight HTTP requests drain (graceful shutdown).
- Kafka: stop container, commit offsets; idempotent consumers for redelivery.
- `@Scheduled` / batch jobs: resumable, distributed lock released.
- Executors: `shutdown()` + `awaitTermination`.
- DB schema: **expand → migrate → contract** so v1 and v2 run against the same schema.
- Rolling update `maxUnavailable: 0`, `maxSurge: 1` (or canary).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('be-what-happens-url', 'What happens end-to-end when a user calls your API from the browser?', 'backend', 'concept', 'easy', '["http","dns","tls","networking"]', 'The browser resolves the domain through DNS, usually hitting caches first, and gets the address of a CDN or load balancer. It opens a TCP connection, or QUIC for HTTP 3, and does a TLS handshake to verify the certificate and agree on keys. The request goes to the CDN or edge, then an L7 load balancer or API gateway that terminates TLS, applies rate limits and auth, and routes to a healthy instance of the service. In the Spring app, Tomcat takes a thread or virtual thread, the filter chain runs security and tracing, the DispatcherServlet maps to a controller, the service runs business logic and calls the database through a connection pool, and the response is serialized to JSON and goes back the same path, possibly cached. Each hop is a place to add latency, so I''d point out keep-alive, connection pooling and caching.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '1. **DNS**: browser → OS → resolver cache → authoritative (often geo-DNS to nearest edge).
2. **Connection**: TCP 3-way handshake (or QUIC), **TLS 1.3** (1-RTT, 0-RTT resumption).
3. **Edge**: CDN (static/cached), WAF.
4. **Load balancer / API gateway**: TLS termination, auth, rate limit, routing, retries.
5. **Service**: Tomcat connector → filter chain (security, tracing, CORS) → `DispatcherServlet` → controller → service → repository.
6. **Data**: HikariCP connection → DB (index lookup, buffer cache) / Redis cache.
7. **Response**: Jackson serialization, compression (gzip/br), `Cache-Control`/`ETag`.

## Where latency hides
DNS TTLs · cold TLS handshakes (keep-alive, HTTP/2) · pool waits (DB, HTTP clients) · N+1 queries · serialization of huge payloads · cross-region hops.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-disagreement', 'Describe a time you disagreed with a technical decision. What did you do?', 'behavioral', 'concept', 'medium', '["star","conflict","influence"]', 'Our architect proposed splitting a module into five microservices for the next quarter. I thought it was premature: the team was six people, we lacked tracing, and most features touched all five areas. Instead of arguing in the meeting, I wrote a short design doc comparing the options, with data: how many features in the last quarter crossed module boundaries, our deployment frequency, and the operational cost. I proposed a modular monolith with enforced boundaries first, and extracting the one module that actually needed independent scaling. We discussed it openly, the architect agreed with a compromise, and we extracted one service. Six months later that service scaled independently during peak, and the rest stayed easy to change. The lesson for me: disagree with data, offer an alternative, and commit once a decision is made.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Key behaviors to show
- **Assume good intent**; understand the other side''s goals first.
- Disagree with **data and trade-offs**, not opinions (design doc, ADR, prototype, benchmark).
- Offer an **alternative**, not just criticism.
- **Disagree and commit** once a decision is made — and help it succeed.
- Reflect on what you learned.

## Red flags to avoid
"I was right and they were wrong" · escalating to management first · going around the decision.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-mentoring', 'How do you mentor junior engineers and raise the bar of a team?', 'behavioral', 'concept', 'easy', '["leadership","mentoring","code-review"]', 'I adapt to the person: I start by understanding their goals and gaps, then give them stretch tasks with a safety net rather than easy tickets. In code reviews I explain the why, separate must-fix from nits, and sometimes pair instead of writing long comments. For example, I mentored a junior engineer who struggled with concurrency bugs; we paired on a real incident, then she wrote a short internal guide on our thread pool setup, and three months later she owned the async processing module. At team level I raise the bar with lightweight practices: design docs for bigger changes, architecture decision records, a definition of done that includes metrics and alerts, and blameless postmortems. I measure success by the team needing me less.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Concrete practices
- 1:1s with goals; stretch assignments with clear support.
- Code review: explain *why*, label comments (`nit:`, `must:`), approve with suggestions; pair on complex PRs.
- Design docs / ADRs for non-trivial changes → teaches trade-off thinking.
- Rotate on-call with shadowing; postmortems as learning.
- Internal tech talks, "lunch & learn", documentation ownership.

## Prepare one story
Person + starting point → what you did → measurable growth (they own a module, lead a feature, got promoted).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-production-incident', 'Tell me about a major production incident you handled.', 'behavioral', 'concept', 'medium', '["star","incident","ownership"]', 'Situation: during a flash sale, our checkout error rate jumped to thirty percent. Task: I was the on-call lead and had to restore service and find the root cause. Action: I first mitigated, not debugged: we saw the database connection pool was exhausted, so I scaled the service down a bit to cut connections, turned on a feature flag to disable a non-critical recommendation call, and the error rate dropped within ten minutes. Then I found the root cause: a new release called the payment provider inside a database transaction, so slow provider responses held connections. Result: we moved the call outside the transaction, added a pool saturation alert and a lint rule, and I ran a blameless postmortem. We had no repeat during the next two sales events.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## STAR template
- **S**ituation — context, impact (users, revenue, error rate).
- **T**ask — your responsibility.
- **A**ction — what *you* did: mitigate → communicate → diagnose → fix.
- **R**esult — numbers + what changed afterwards (alerts, tests, process).

## What interviewers look for
- **Mitigation before root cause** (rollback, feature flag, scale, rate-limit).
- Clear communication (status updates, incident commander role).
- Data-driven diagnosis (metrics, traces, logs).
- **Blameless postmortem** and systemic follow-ups, not "I worked harder".

> [!NOTE]
> Prepare 2 stories: one technical (performance/outage) and one involving coordination across teams.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('beh-tell-me-about-yourself', 'Tell me about yourself (Senior Backend Engineer version).', 'behavioral', 'concept', 'easy', '["intro","storytelling"]', 'I''m a backend engineer with about X years of experience, mostly in Java and Spring Boot, building high-traffic services in domains like e-commerce and payments. In my current role I own the order and checkout services, which handle around N thousand requests per second at peak. Recently I led the migration of our checkout from a monolith to event-driven services with Kafka and the outbox pattern, which cut p99 latency by forty percent and removed our biggest source of incidents. Beyond coding, I do design reviews, mentor two mid-level engineers, and drive our on-call and reliability practices. I''m looking for a role where I can work on larger-scale distributed systems and have more influence on architecture, which is why this position interested me.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '> [!TIP]
> Replace the placeholders (X years, N rps, %) with **your own real numbers**. Keep it to 60–90 seconds.

## Structure: Present → Past highlight → Future
1. **Present**: role, stack, domain, scope (traffic, team size).
2. **Highlight**: one impactful project with a measurable result.
3. **Beyond code**: mentoring, design reviews, on-call, process improvements.
4. **Why this role**: connect to the company''s problems.

## Avoid
- Reciting the CV chronologically.
- Listing technologies without impact.
- Negativity about current employer.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-cas-atomics', 'What is CAS (compare-and-swap)? How do Atomic classes and LongAdder work, and what is the ABA problem?', 'concurrency', 'concept', 'medium', '["cas","atomic","lock-free"]', 'Compare-and-swap is a CPU instruction that atomically sets a memory location to a new value only if it still holds the expected value. Atomic classes like AtomicInteger build lock-free operations on it: read the value, compute the new one, and CAS in a loop until it succeeds. No thread ever blocks, but under heavy contention many CAS attempts fail and spin, burning CPU. LongAdder solves that for counters by spreading updates across several cells and summing them on read, so it scales much better for write-heavy metrics, at the cost of a slightly stale sum. The ABA problem is when a value changes from A to B and back to A, so CAS succeeds even though the state changed in between; it matters for lock-free data structures, and AtomicStampedReference fixes it by pairing the value with a version.', NULL, NULL, 45, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
// What incrementAndGet does conceptually
int prev, next;
do {
    prev = value.get();
    next = prev + 1;
} while (!value.compareAndSet(prev, next));   // retry on contention
```

| Class | Use |
|---|---|
| `AtomicInteger/Long` | counters, sequence ids (low–medium contention) |
| `LongAdder` / `LongAccumulator` | hot counters/metrics (high contention) |
| `AtomicReference` | swap immutable snapshots (config reload) |
| `AtomicStampedReference` | CAS + version → avoids ABA |
| `VarHandle` | low-level CAS/fences on fields (JDK 9+) |

## Lock-free ≠ wait-free
Lock-free: *some* thread always progresses. Under extreme contention individual threads can still retry many times.

```java
private final AtomicReference<Config> config = new AtomicReference<>(Config.load());
void reload() { config.set(Config.load()); }          // readers always see a full snapshot
Config current() { return config.get(); }
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-completablefuture', 'How do you compose async calls with CompletableFuture and handle timeouts and errors?', 'concurrency', 'concept', 'medium', '["completablefuture","async"]', 'CompletableFuture lets me run tasks asynchronously and compose them: thenApply to transform, thenCompose to chain another async call, thenCombine or allOf to run things in parallel and join results. For errors I use exceptionally or handle to provide a fallback, and orTimeout or completeOnTimeout, from Java 9, to bound latency. The common mistakes are using the default common pool for blocking IO, so I always pass my own executor; calling join in the middle of a chain, which blocks; and forgetting that exceptions get wrapped in CompletionException. On Java 21, for a lot of fan-out cases I''d now just use virtual threads with plain blocking code, which is easier to read and debug.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
Executor io = Executors.newVirtualThreadPerTaskExecutor();

CompletableFuture<User>  user   = supplyAsync(() -> users.get(id), io);
CompletableFuture<List<Order>> orders = supplyAsync(() -> ordersClient.list(id), io)
        .completeOnTimeout(List.of(), 300, MILLISECONDS)      // degrade gracefully
        .exceptionally(ex -> { log.warn("orders failed", ex); return List.of(); });

Profile p = user.thenCombine(orders, Profile::new)
                .orTimeout(1, SECONDS)
                .join();
```

| Method | Use |
|---|---|
| `thenApply` | sync transform |
| `thenCompose` | flatMap to another future |
| `thenCombine` / `allOf` / `anyOf` | parallel join |
| `exceptionally` / `handle` / `whenComplete` | errors, fallback, logging |
| `orTimeout` / `completeOnTimeout` | latency bounds |

**Pitfalls:** default `ForkJoinPool.commonPool()` for IO; `*Async` variants without executor; swallowed exceptions when nobody calls `join`/`get`; cancellation does not interrupt the running task.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-concurrenthashmap', 'How is ConcurrentHashMap thread-safe, and how do you do atomic updates with it?', 'concurrency', 'concept', 'medium', '["concurrenthashmap","collections","atomic"]', 'Since Java 8, ConcurrentHashMap uses CAS to insert into an empty bin and synchronizes only on the first node of a non-empty bin, so writers to different bins don''t block each other, and reads are lock-free using volatile reads. Resizing is done cooperatively by multiple threads. Size is tracked with striped counters like LongAdder. The trap is doing check-then-act: if not containsKey then put is a race. Instead I use atomic methods like computeIfAbsent, merge, and compute. For example, counting words is map dot merge word, one, Integer sum. One caveat: the function in computeIfAbsent must be short and must not modify the same map, or it can deadlock or throw.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Internals (Java 8+)
- Empty bin → **CAS** insert. Non-empty → `synchronized (firstNode)`.
- Reads: no locks (volatile `Node.val`/`next`).
- Treeification like `HashMap`; cooperative resize with `ForwardingNode`.
- No `null` keys/values (ambiguity of `get` returning null).

## Atomic compound ops

```java
ConcurrentHashMap<String, LongAdder> hits = new ConcurrentHashMap<>();
hits.computeIfAbsent(path, k -> new LongAdder()).increment();

counts.merge(word, 1, Integer::sum);

// ❌ race
if (!map.containsKey(k)) map.put(k, v);
// ✅
map.putIfAbsent(k, v);
```

- `computeIfAbsent` function: keep it fast, no recursion into the same map (can throw `IllegalStateException: Recursive update`).
- Iterators are **weakly consistent** — no `ConcurrentModificationException`.
- `size()` is an estimate under concurrency; `mappingCount()` for long.

**Compare:** `Collections.synchronizedMap` (one lock, compound ops still need external sync) vs `ConcurrentSkipListMap` (sorted, concurrent).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-deadlock', 'What causes a deadlock, how do you detect it, and how do you prevent it?', 'concurrency', 'concept', 'medium', '["deadlock","locks"]', 'A deadlock needs four conditions: mutual exclusion, hold and wait, no preemption, and a circular wait. The classic case is two threads locking two accounts in opposite order during a transfer. To detect it, a thread dump with jcmd Thread.print or jstack prints found one Java-level deadlock with the lock cycle, and ThreadMXBean can detect it programmatically. To prevent it, I break circular wait by always acquiring locks in a global order, for example by account id, use tryLock with a timeout so threads back off, keep critical sections small and never call external code while holding a lock. The same idea applies in databases: update rows in a consistent order and keep transactions short.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Coffman conditions
Mutual exclusion · Hold-and-wait · No preemption · **Circular wait** (easiest to break).

```java
void transfer(Account a, Account b, long amount) {
    Account first  = a.id() < b.id() ? a : b;   // global lock ordering
    Account second = first == a ? b : a;
    synchronized (first) {
        synchronized (second) {
            a.debit(amount);
            b.credit(amount);
        }
    }
}
```

## Alternatives
- `lock.tryLock(50, MILLISECONDS)` + back-off with jitter.
- Avoid nested locks; use immutable data / message passing / single-writer.

## Detection
- `jcmd <pid> Thread.print` → *"Found one Java-level deadlock"*.
- `ThreadMXBean.findDeadlockedThreads()` in a health check.
- **DB deadlocks**: engine detects and aborts one tx → retry with idempotency; order updates by PK.

Related: **livelock** (threads keep reacting, no progress) and **starvation** (unfair locks, priority).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-java-memory-model-volatile', 'Explain the Java Memory Model, happens-before and volatile.', 'concurrency', 'concept', 'hard', '["jmm","volatile","visibility"]', 'The Java Memory Model defines when a write by one thread is guaranteed to be visible to another. Without synchronization, the compiler and CPU can reorder operations and cache values, so a thread might never see an update. Happens-before is the rule set that gives guarantees: unlocking a monitor happens-before a later lock of the same monitor, a volatile write happens-before every later read of that variable, thread start and join, and final fields after construction. Volatile gives visibility and ordering but not atomicity, so count plus plus on a volatile is still a race; for that I use AtomicInteger or LongAdder. A classic use of volatile is a stop flag, or the instance field in double-checked locking.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Three problems
- **Visibility** — another thread may never see your write (register/cache).
- **Ordering** — reordering by compiler/CPU.
- **Atomicity** — read-modify-write races.

## Happens-before edges
- Program order within a thread.
- Monitor unlock → subsequent lock of the same monitor.
- `volatile` write → subsequent read of the same variable.
- `Thread.start()` → actions in the started thread; thread actions → `join()` returns.
- Final-field freeze at end of constructor (if `this` doesn''t escape).
- `java.util.concurrent` handoffs (e.g. `BlockingQueue.put` → `take`, `Future.get`).

```java
class Singleton {
    private static volatile Singleton instance;      // volatile prevents seeing a half-built object
    static Singleton get() {
        var local = instance;
        if (local == null) {
            synchronized (Singleton.class) {
                local = instance;
                if (local == null) instance = local = new Singleton();
            }
        }
        return local;
    }
}
// Simpler: holder idiom or enum singleton.
```

| Need | Tool |
|---|---|
| Visibility of a flag | `volatile boolean` |
| Atomic counter (high contention) | `LongAdder` |
| CAS on a reference | `AtomicReference.compareAndSet` |
| Compound invariants | `synchronized` / `ReentrantLock` |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-locking-mechanisms', 'Compare Java locking mechanisms — synchronized, ReentrantLock, ReadWriteLock, StampedLock.', 'concurrency', 'concept', 'hard', '["locks","synchronized","reentrantlock","stampedlock"]', 'Synchronized is the built-in monitor lock: simple, reentrant, released automatically, and the JVM optimizes it with lock elision and coarsening. ReentrantLock gives the same semantics but adds tryLock with timeout, interruptible locking, optional fairness and multiple conditions, at the cost of having to unlock in a finally block. ReentrantReadWriteLock allows many readers or one writer, which helps for read-heavy data, but writers can starve and it has overhead. StampedLock adds optimistic reads: you read without locking, then validate the stamp, and only fall back to a read lock if a write happened; it''s fast but not reentrant and easy to misuse. My default is synchronized or a concurrent collection; I reach for explicit locks only when I need timeouts, conditions or read-heavy optimization, and above all I minimize what happens inside any lock.', NULL, NULL, 35, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Mechanism | Reentrant | tryLock / timeout | Fairness | Read sharing | Notes |
|---|---|---|---|---|---|
| `synchronized` | ✓ | ✗ | ✗ | ✗ | simplest; auto-release; `wait/notify` |
| `ReentrantLock` | ✓ | ✓ | optional | ✗ | `lockInterruptibly`, multiple `Condition`s |
| `ReentrantReadWriteLock` | ✓ | ✓ | optional | ✓ | read-heavy; writer starvation possible |
| `StampedLock` | ✗ | ✓ | ✗ | ✓ + **optimistic read** | fastest reads; no conditions |
| `Semaphore` | n/a | ✓ | optional | permits | limit concurrency (bulkhead) |

```java
private final StampedLock sl = new StampedLock();
private double x, y;

double distanceFromOrigin() {
    long stamp = sl.tryOptimisticRead();
    double cx = x, cy = y;
    if (!sl.validate(stamp)) {             // a writer slipped in → take real read lock
        stamp = sl.readLock();
        try { cx = x; cy = y; } finally { sl.unlockRead(stamp); }
    }
    return Math.hypot(cx, cy);
}
```

```java
if (lock.tryLock(100, TimeUnit.MILLISECONDS)) {
    try { /* critical section */ } finally { lock.unlock(); }
} else {
    throw new BusyException();            // back off instead of blocking forever
}
```

**Beyond the JVM:** for multiple instances you need DB locks (`SELECT … FOR UPDATE`, advisory locks) or a distributed lock with fencing tokens — a JVM lock only protects one process.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-platform-vs-virtual-threads', 'Platform threads vs virtual threads — what happens under the hood?', 'concurrency', 'concept', 'hard', '["virtual-threads","loom","os-threads"]', 'A platform thread is a thin wrapper over an operating system thread: about one megabyte of reserved stack, scheduled by the OS kernel, expensive to create and context switch, so we pool them and can only have a few thousand. A virtual thread is a Java object scheduled by the JVM. Its stack lives on the heap as stack chunks and grows as needed, so it costs a few hundred bytes to a few kilobytes. The JVM runs virtual threads on a small ForkJoinPool of carrier platform threads. When a virtual thread blocks on IO, a lock or sleep, the JVM saves its continuation, unmounts it from the carrier, and mounts another one, so blocking becomes cheap. Since JDK 24 even synchronized blocks no longer pin the carrier. The result: thread-per-request code that scales like async code, but it doesn''t make CPU-bound work faster.', NULL, NULL, 25, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Platform thread | Virtual thread |
|---|---|---|
| Backed by | 1:1 OS thread | M:N on carrier threads (ForkJoinPool, ≈ #cores) |
| Stack | fixed, ~1 MB reserved, native | growable stack chunks on the **heap** |
| Creation cost | ~µs + syscall | ~ns, just an object |
| Scheduling | OS kernel, preemptive | JVM, cooperative at blocking points |
| How many | thousands | millions |
| Pool them? | yes | **no** — one per task |

## Mount / unmount
1. Virtual thread runs → **mounted** on a carrier.
2. Hits a blocking op (socket read, `LockSupport.park`, `Thread.sleep`, `BlockingQueue.take`) → JDK code yields: continuation frames are copied to the heap, carrier is freed.
3. When IO is ready → continuation is re-scheduled on any carrier.

## Pinning (when unmount can''t happen)
- Native frames / JNI, and (JDK 21–23) `synchronized` blocks → carrier blocked too.
- **JDK 24 — JEP 491** makes `synchronized` release the carrier; remaining pinning cases are rarer (native code, class init).
- Detect with JFR event `jdk.VirtualThreadPinned`.

```java
Thread.ofPlatform().name("worker").start(task);
Thread.ofVirtual().name("req-", 0).start(task);
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) { ... }
```

**Interview trap:** "Virtual threads are faster" → no; they increase *throughput* for blocking workloads, not per-request speed.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-thread-pool-sizing', 'How do you size and configure a ThreadPoolExecutor? What happens when it''s saturated?', 'concurrency', 'concept', 'medium', '["executor","thread-pool","backpressure"]', 'For CPU-bound work I size the pool around the number of cores. For IO-bound work the rough formula is cores times one plus wait time over compute time, but I validate with load tests. The important part is how ThreadPoolExecutor behaves: it creates threads up to the core size, then queues tasks, and only when the queue is full does it grow to max size, and after that it applies the rejection policy. So with an unbounded LinkedBlockingQueue, max pool size is never used and the queue can grow until out of memory. In production I use a bounded queue, named threads, a deliberate rejection policy such as CallerRunsPolicy for backpressure or failing fast, and I expose metrics for active threads and queue depth. For blocking IO on Java 21, virtual threads often remove the sizing problem entirely.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Execution order (common trap)
1. `poolSize < core` → new thread.
2. else → **enqueue**.
3. queue full and `poolSize < max` → new thread.
4. else → `RejectedExecutionHandler`.

> With `Executors.newFixedThreadPool` the queue is an **unbounded** `LinkedBlockingQueue` → hidden OOM risk.

```java
var pool = new ThreadPoolExecutor(
    16, 32, 60, TimeUnit.SECONDS,
    new ArrayBlockingQueue<>(500),
    Thread.ofPlatform().name("payment-io-", 0).factory(),
    new ThreadPoolExecutor.CallerRunsPolicy());   // natural backpressure
```

## Sizing
- CPU-bound: `N_cpu` (or `N_cpu + 1`).
- IO-bound: `N_cpu × U × (1 + W/C)` → then load test.
- Separate pools per dependency (**bulkhead**) so a slow downstream doesn''t exhaust everything.

## Rejection policies
`AbortPolicy` (throw, default) · `CallerRunsPolicy` (throttle producer) · `DiscardPolicy` / `DiscardOldestPolicy` (lossy — only for best-effort work).

**Shutdown:** `shutdown()` → `awaitTermination` → `shutdownNow()`; tie it to Spring lifecycle for graceful shutdown.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('conc-virtual-threads', 'What are virtual threads (Java 21) and when should you NOT use them?', 'concurrency', 'concept', 'medium', '["loom","virtual-threads","java21"]', 'Virtual threads are lightweight threads managed by the JVM, mounted on a small pool of carrier platform threads. When a virtual thread blocks on IO, it unmounts and the carrier runs something else, so I can have a million concurrent blocking tasks with simple thread-per-request code instead of reactive programming. They help IO-bound workloads, not CPU-bound ones. Things to watch: before Java 24, blocking inside a synchronized block pins the carrier, so I used ReentrantLock in hot paths; I don''t pool virtual threads, I create one per task; ThreadLocal-heavy code can use a lot of memory; and the real limit moves downstream, so I still need connection pool limits or a semaphore to protect the database. In Spring Boot 3.2 plus it''s one property: spring.threads.virtual.enabled equals true.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Model
- `Thread.ofVirtual().start(r)` / `Executors.newVirtualThreadPerTaskExecutor()`.
- Carriers = `ForkJoinPool` sized to cores. Blocking JDK calls (sockets, `Lock`, `sleep`, `BlockingQueue`) → **unmount**.

## Good fit
Thread-per-request servers, fan-out HTTP/DB calls, replacing `CompletableFuture` chains with plain blocking code.

## Caveats

| Caveat | Mitigation |
|---|---|
| **Pinning**: `synchronized` + blocking (JDK 21–23), native frames | `ReentrantLock`; JDK 24 (JEP 491) fixes `synchronized` pinning; detect via `-Djdk.tracePinnedThreads` / JFR `VirtualThreadPinned` |
| CPU-bound work | no benefit — use platform pool |
| Don''t pool them | create per task; limit concurrency with `Semaphore` |
| Downstream overload (DB pool of 20 vs 10k virtual threads) | bound with semaphores / pool sizes, timeouts |
| Heavy `ThreadLocal` caches | prefer `ScopedValue` (preview → final) |

```java
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    var user  = exec.submit(() -> userClient.get(id));
    var order = exec.submit(() -> orderClient.list(id));
    return new Profile(user.get(), order.get());
}
```

**Follow-up:** Structured concurrency (`StructuredTaskScope`) for cancellation and error propagation across subtasks.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-indexing-btree', 'How do B-tree indexes work, and how do you design composite indexes?', 'database', 'concept', 'medium', '["indexes","sql","performance"]', 'A B-plus tree index keeps keys sorted in a balanced tree with leaf pages linked together, so equality lookups and range scans are O of log n page reads. For composite indexes the column order matters because of the leftmost prefix rule: an index on customer id and created at helps queries filtering on customer id, or customer id plus a range on created at, but not created at alone. My rule of thumb is equality columns first, then the range or sort column. A covering index that includes all selected columns avoids going back to the table. Indexes cost write performance and storage, and they''re useless if I wrap the column in a function or have an implicit type cast. I always verify with EXPLAIN ANALYZE instead of guessing.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## B+tree essentials
- Balanced, high fan-out (hundreds of keys/page) → 3–4 levels for millions of rows.
- Leaves linked → efficient range scans and `ORDER BY`.
- InnoDB: clustered by PK (secondary index stores PK → double lookup). Postgres: heap + separate indexes (index-only scans with visibility map).

## Composite index design

```sql
-- Query
SELECT id, total FROM orders
WHERE customer_id = ? AND status = ''PAID'' AND created_at >= ?
ORDER BY created_at DESC LIMIT 20;

-- Index: equality → equality → range/sort, covering extra column
CREATE INDEX idx_orders_cust_status_created
  ON orders (customer_id, status, created_at DESC) INCLUDE (total);   -- INCLUDE: Postgres
```

## Why an index isn''t used
- Function on column: `WHERE lower(email) = ?` → use expression index.
- Implicit cast (`varchar` vs number), leading wildcard `LIKE ''%abc''`.
- Low selectivity (planner prefers seq scan), stale statistics → `ANALYZE`.
- `OR` across different columns → union or separate indexes.

**Costs:** slower writes, more WAL/redo, bloat. Remove unused indexes (`pg_stat_user_indexes.idx_scan = 0`).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-isolation-levels', 'Explain transaction isolation levels and the anomalies each prevents.', 'database', 'concept', 'hard', '["transactions","isolation","mvcc"]', 'There are four standard levels. Read uncommitted allows dirty reads. Read committed, the Postgres default, prevents dirty reads but allows non-repeatable reads, where the same row changes between two reads. Repeatable read, the MySQL InnoDB default, gives a stable snapshot, and in practice with MVCC also prevents most phantoms, but still allows write skew, for example two doctors both going off call because each saw the other on call. Serializable prevents all of these, in Postgres with serializable snapshot isolation which aborts conflicting transactions, so the app must retry. The anomaly I see most in real systems is lost update from read-modify-write, which I fix with an atomic update statement, SELECT FOR UPDATE, or optimistic locking with a version column.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Level | Dirty read | Non-repeatable read | Phantom | Write skew |
|---|---|---|---|---|
| Read Uncommitted | ✗ possible | possible | possible | possible |
| Read Committed (PG default) | ✓ prevented | possible | possible | possible |
| Repeatable Read (MySQL default) | ✓ | ✓ | ✓* (MVCC snapshot; InnoDB gap locks for locking reads) | possible |
| Serializable | ✓ | ✓ | ✓ | ✓ |

## Lost update — the practical one

```sql
-- ❌ read in app, write back → lost update under concurrency
-- ✅ atomic
UPDATE account SET balance = balance - :amt WHERE id = :id AND balance >= :amt;
-- ✅ pessimistic
SELECT * FROM account WHERE id = :id FOR UPDATE;
```

```java
@Entity class Account { @Version long version; }   // ✅ optimistic → OptimisticLockException → retry
```

## MVCC
Readers don''t block writers: each tx sees a snapshot (Postgres: xmin/xmax tuples + VACUUM; InnoDB: undo logs). Serializable in Postgres = SSI → `could not serialize access` → **retry with backoff**.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-optimistic-pessimistic-locking', 'Optimistic vs pessimistic locking — when do you use each? (e.g. preventing overselling)', 'database', 'concept', 'medium', '["locking","concurrency","inventory"]', 'Optimistic locking assumes conflicts are rare: I read a row with its version, and the update includes where version equals the old version. If zero rows are updated, someone else changed it, so I retry or return a conflict. It has no locks held, so it scales well for low contention, and JPA supports it with the Version annotation. Pessimistic locking uses SELECT FOR UPDATE to lock the row for the rest of the transaction, which is better when contention is high and retries would be wasteful, but it reduces throughput and risks deadlocks. For inventory, the simplest robust approach is a conditional atomic update: update stock set quantity equals quantity minus one where id equals x and quantity greater than zero, and check the affected row count. For extreme hot items like flash sales, I''d move the counter to Redis with an atomic decrement or a Lua script, and reconcile with the database asynchronously.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Optimistic | Pessimistic |
|---|---|---|
| Mechanism | `version` column, check on write | `SELECT … FOR UPDATE` |
| Contention | low | high |
| Failure mode | retries / 409 Conflict | waiting, deadlocks, lock timeouts |
| Holds locks | no | for tx duration |

```sql
-- Overselling guard: atomic conditional update
UPDATE inventory SET qty = qty - :n
WHERE sku = :sku AND qty >= :n;      -- affected rows = 0 → out of stock
```

```java
@Entity class Product { @Version private long version; }

@Retryable(retryFor = ObjectOptimisticLockingFailureException.class, maxAttempts = 3,
           backoff = @Backoff(delay = 50, multiplier = 2, random = true))
@Transactional
public void reserve(String sku, int n) { ... }
```

**Flash sale scale:** Redis `DECRBY` / Lua script as gate → async order creation via queue → DB as source of truth with reconciliation.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-sharding-replication', 'How do you scale a relational database — replication, partitioning, sharding?', 'database', 'concept', 'hard', '["scaling","sharding","replication"]', 'I go step by step. First, fix queries and indexes and add caching, which solves most problems. Then read replicas to scale reads, accepting replication lag, so reads that must see your own writes go to the primary. Then vertical scaling and table partitioning, for example by month for time-series data, which makes queries and archiving cheaper. Sharding is the last resort because it''s expensive: I choose a shard key that matches the main access pattern and spreads load, like tenant id or user id, use consistent hashing or a directory to map keys to shards, and accept that cross-shard joins and transactions become hard. Alternatives are distributed SQL like CockroachDB or Vitess, which handle the sharding for you.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Ladder (do in order)
1. Query/index tuning, connection pooling (HikariCP / PgBouncer).
2. Cache (Redis) for hot reads.
3. **Read replicas** (async) — handle lag: read-your-writes via primary or LSN tracking.
4. **Partitioning** (same server): range by date, list by region → partition pruning, cheap `DROP PARTITION`.
5. Vertical split: move bounded contexts to separate DBs.
6. **Sharding** (horizontal, many servers).

## Shard key choice

| Strategy | Pros | Cons |
|---|---|---|
| Hash(user_id) | even distribution | range queries scatter |
| Range (date/id) | range scans | hotspots on latest range |
| Directory/lookup | flexible rebalancing | extra hop, SPOF |
| Tenant-based | isolation, data locality | big tenants → hotspots |

## Consequences
- Cross-shard queries → scatter-gather or a separate read model (CQRS / search index).
- Cross-shard transactions → saga instead of 2PC.
- Globally unique IDs: Snowflake/ULID instead of auto-increment.
- Resharding: consistent hashing / virtual shards to limit data movement.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-slow-query-tuning', 'An endpoint became slow because of a query. How do you diagnose and fix it?', 'database', 'concept', 'medium', '["explain","tuning","postgres"]', 'I first find the actual query, via APM traces or pg stat statements sorted by total time, so I focus on what costs the most overall, not just the slowest single call. Then I run EXPLAIN ANALYZE with BUFFERS on realistic parameters and look for sequential scans on big tables, big gaps between estimated and actual rows, which point to stale statistics, sorts spilling to disk, and nested loops over many rows. Fixes in order of preference: add or adjust an index, rewrite the query, for example keyset pagination instead of large offsets, select fewer columns, update statistics, and only then change config like work mem. I also check the application side: N plus one patterns, missing connection pool limits, and lock waits. After the fix I compare before and after and add a regression check.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```sql
-- 1. Find top offenders
SELECT query, calls, total_exec_time, mean_exec_time, rows
FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 10;

-- 2. Inspect plan with real execution
EXPLAIN (ANALYZE, BUFFERS) SELECT ...;
```

## What to look for

| Plan smell | Action |
|---|---|
| `Seq Scan` on large table with selective filter | index |
| `rows=10` estimated vs `rows=500000` actual | `ANALYZE`, extended statistics |
| `Sort Method: external merge Disk` | index for ORDER BY, or `work_mem` |
| Nested Loop with huge outer side | join order/indexes, hash join |
| High `Buffers: shared read` | cold cache / too much data read |

## Classic rewrite — keyset pagination

```sql
-- ❌ OFFSET 100000 scans and discards 100k rows
SELECT * FROM events ORDER BY id LIMIT 50 OFFSET 100000;
-- ✅
SELECT * FROM events WHERE id > :lastSeenId ORDER BY id LIMIT 50;
```

Also check: lock waits (`pg_locks`, `pg_stat_activity`), pool exhaustion (Hikari `pending` threads), autovacuum lag/bloat.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('db-sql-vs-nosql', 'SQL vs NoSQL — how do you pick a database for a new service?', 'database', 'concept', 'medium', '["nosql","data-modeling","cap"]', 'I start from the access patterns and consistency requirements, not from the technology. If the data is relational, needs transactions across entities and ad hoc queries, like orders and payments, I use Postgres; it''s my default and handles JSON too. Key-value stores like Redis or DynamoDB fit simple lookups by key at very high scale with predictable latency, but you design the table around queries upfront. Document stores fit aggregates that are read and written together. Wide column stores like Cassandra fit huge write volumes and time-series data with partition-key queries. Search engines like Elasticsearch are for full text and analytics, usually as a secondary read model. I also weigh team experience and operational cost: a well-run Postgres beats a badly-run exotic database.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Need | Good choice |
|---|---|
| Transactions, joins, constraints, ad hoc queries | PostgreSQL / MySQL |
| Key lookups at massive scale, single-digit ms | DynamoDB, Redis |
| Aggregates read/written together, flexible schema | MongoDB |
| Heavy writes, time-series, partition-key access | Cassandra / ScyllaDB |
| Full-text search, faceting | Elasticsearch / OpenSearch |
| Graph traversals | Neo4j |
| Analytics | ClickHouse, BigQuery |

## CAP / PACELC
Under a partition choose **C** or **A**; otherwise trade **Latency** vs **Consistency** (PACELC). Dynamo-style stores: tunable consistency (`R + W > N` for strong reads).

**Senior signal:** polyglot persistence has an ops cost (backups, upgrades, on-call). Justify each new store; keep a single source of truth and feed others via CDC (Debezium).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('devops-deployment-strategies', 'Compare rolling, blue-green and canary deployments. How do you design a CI/CD pipeline?', 'devops', 'concept', 'medium', '["cicd","deployment","canary"]', 'Rolling updates replace pods gradually; they''re the Kubernetes default, cheap, but both versions serve traffic during the rollout and rollback is another rollout. Blue-green runs a full second environment and switches traffic at once, giving instant rollback, at double the cost, and the database still has to support both versions. Canary sends a small percentage of traffic, like five percent, to the new version, compares error rate and latency against the baseline, and promotes automatically or rolls back, which is the safest for high-traffic services, using Argo Rollouts or a service mesh. My pipeline: on every PR, build, unit and integration tests with Testcontainers, static analysis and dependency scanning; on merge, build an immutable image once, deploy to staging, run smoke and contract tests, then progressive delivery to production with feature flags to decouple deploy from release.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Strategy | Rollback speed | Cost | Risk exposure |
|---|---|---|---|
| Recreate | slow (downtime) | low | 100 % |
| Rolling | medium | low | grows gradually |
| Blue-green | instant (switch) | 2× infra | 100 % at switch |
| **Canary** | fast (automated) | low–medium | small % first |

## Pipeline sketch

```mermaid
flowchart LR
  PR[PR] --> CI[Build · unit · Testcontainers IT · lint · SAST · dependency scan]
  CI --> M[Merge to main]
  M --> IMG[Build image once · sign · push]
  IMG --> STG[Deploy staging · smoke · contract tests]
  STG --> CAN[Canary 5% → 25% → 100% with metric analysis]
```

- **Build once, promote the same artifact** through environments.
- GitOps (Argo CD/Flux): desired state in Git, auditable rollbacks.
- **Feature flags** separate deploy from release; kill switches for risky features.
- DB migrations (Flyway/Liquibase) run before app rollout, backward compatible.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('devops-docker-java', 'How do you build a production-ready Docker image for a Spring Boot app?', 'devops', 'concept', 'easy', '["docker","containers","jvm"]', 'I use a multi-stage build: compile with Maven or Gradle in a JDK image, then copy only the artifact into a slim JRE runtime image, like Eclipse Temurin JRE or a distroless Java image. Spring Boot''s layered jars let me copy dependencies, snapshot dependencies and application code as separate layers, so a code change doesn''t invalidate the large dependency layer and pushes are fast. The container runs as a non-root user, uses exec-form entrypoint so the JVM gets SIGTERM, and sets memory with MaxRAMPercentage instead of a fixed Xmx. I pin base image versions, scan images for CVEs in CI, and add no secrets to the image. Buildpacks with spring-boot build-image are a good alternative that does most of this for you.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```dockerfile
# ---- build ----
FROM eclipse-temurin:21-jdk AS build
WORKDIR /src
COPY . .
RUN ./mvnw -q -DskipTests package && \
    java -Djarmode=tools -jar target/app.jar extract --layers --launcher --destination /layers

# ---- runtime ----
FROM eclipse-temurin:21-jre
RUN useradd -r -u 1001 app
WORKDIR /app
COPY --from=build /layers/dependencies/ ./
COPY --from=build /layers/spring-boot-loader/ ./
COPY --from=build /layers/snapshot-dependencies/ ./
COPY --from=build /layers/application/ ./
USER 1001
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError"
EXPOSE 8080
ENTRYPOINT ["java", "org.springframework.boot.loader.launch.JarLauncher"]
```

| Practice | Why |
|---|---|
| Multi-stage, JRE/distroless runtime | smaller image, smaller attack surface |
| Layered jar | cache-friendly, fast pushes |
| Non-root user | security |
| Exec-form `ENTRYPOINT` | JVM is PID 1 and receives SIGTERM |
| `MaxRAMPercentage` | respects container memory limit |
| Pin digests + Trivy/Grype scan | reproducible, CVE gate |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('devops-kubernetes-jvm', 'How do you configure a Java service on Kubernetes (resources, probes, autoscaling)?', 'devops', 'concept', 'medium', '["kubernetes","jvm","autoscaling"]', 'For resources, I set memory request equal to limit for the JVM, because exceeding the limit means an OOM kill, and size the heap to about seventy-five percent of it, leaving room for metaspace, threads and direct memory. For CPU I set a request but often no limit or a generous one, because CPU throttling hurts JVM latency and GC, and the JVM uses the CPU count to size thread pools and GC threads. Probes: readiness on the actuator readiness endpoint so traffic waits for warm-up, liveness only checks the process itself, never downstream dependencies, otherwise a database outage restarts every pod. A startup probe protects slow starts. For scaling, the HPA on CPU works, but for queue consumers I scale on lag with KEDA. Plus a PodDisruptionBudget and anti-affinity across zones for availability.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```yaml
resources:
  requests: { cpu: "1", memory: "1Gi" }
  limits:   { memory: "1Gi" }               # memory limit = request; CPU limit often omitted
startupProbe:
  httpGet: { path: /actuator/health/liveness, port: 8080 }
  failureThreshold: 30
  periodSeconds: 2
readinessProbe:
  httpGet: { path: /actuator/health/readiness, port: 8080 }
livenessProbe:
  httpGet: { path: /actuator/health/liveness, port: 8080 }   # must NOT check DB/Kafka
```

| Topic | Guidance |
|---|---|
| Heap | `-XX:MaxRAMPercentage=70-75` |
| CPU < 2 | JVM picks SerialGC → set `-XX:+UseG1GC` explicitly or give ≥ 2 CPUs |
| Autoscaling | HPA on CPU/RPS; KEDA on Kafka lag / SQS depth |
| Availability | ≥ 3 replicas, PDB `minAvailable`, topology spread across zones |
| Config/secrets | ConfigMap + Secret (or External Secrets / Vault), not baked in image |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('devops-zero-downtime-migrations', 'How do you run database schema migrations with zero downtime?', 'devops', 'concept', 'hard', '["flyway","migrations","expand-contract"]', 'During a rolling deploy the old and new versions run at the same time against the same database, so every migration must be compatible with both. I use expand and contract. For renaming a column: first expand, add the new column and have the new code write to both and read from the new one with fallback; backfill old rows in small batches; once all instances run the new version, switch reads fully; and in a later release, contract by dropping the old column. I also avoid locking operations on big tables: in Postgres, create indexes concurrently, add columns without volatile defaults, and add constraints as NOT VALID and validate later. In MySQL, use online DDL or tools like gh-ost. Migrations are versioned with Flyway, reviewed like code, and tested on a production-sized copy.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Expand → migrate → contract (rename `name` → `full_name`)

| Release | Schema | Code |
|---|---|---|
| 1 (expand) | `ADD COLUMN full_name` (nullable) | write both, read `full_name` ?? `name` |
| — | backfill in batches | — |
| 2 | (optional) `NOT NULL` via `NOT VALID` + `VALIDATE` | read/write only `full_name` |
| 3 (contract) | `DROP COLUMN name` | — |

## Postgres lock-safe DDL

```sql
CREATE INDEX CONCURRENTLY idx_orders_customer ON orders(customer_id);   -- not inside a tx
ALTER TABLE orders ADD CONSTRAINT fk_cust FOREIGN KEY (customer_id)
  REFERENCES customers(id) NOT VALID;
ALTER TABLE orders VALIDATE CONSTRAINT fk_cust;                          -- weaker lock
SET lock_timeout = ''3s'';                                                 -- don''t queue behind long tx
```

## Rules
- Never rename/drop in the same release that stops using it.
- Backfills in batches with sleeps; watch replication lag.
- `lock_timeout` + retry so DDL doesn''t block all traffic behind it.
- MySQL: `ALGORITHM=INPLACE, LOCK=NONE`, or gh-ost / pt-online-schema-change.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-clean-architecture-layered', 'Layered vs Clean Architecture vs Hexagonal — what''s the real difference?', 'design-patterns', 'concept', 'medium', '["clean-architecture","layered","ddd"]', 'Classic layered architecture goes controller, service, repository, and dependencies flow downward, so the business layer ends up depending on the persistence layer and the database schema tends to drive the domain. Clean architecture, hexagonal and onion are variations of the same idea: invert that dependency so business rules sit at the center and infrastructure depends on them through interfaces. Clean architecture names the rings, entities, use cases, interface adapters, frameworks, while hexagonal talks about ports and adapters, but the dependency rule is the same. In interviews I''d say: layered is fine and fast for CRUD-heavy services; inverted architectures pay off when domain logic is complex or long-lived. I''d also mention package-by-feature over package-by-layer, which keeps related code together.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Layered (N-tier) | Clean / Hexagonal / Onion |
|---|---|---|
| Dependency direction | UI → service → **DB** | everything → **domain** |
| Domain depends on | JPA entities, repositories | nothing (pure Java) |
| Testing business rules | needs DB or mocks of repos | plain unit tests with fakes |
| Best for | CRUD, admin tools, prototypes | complex rules, long-lived core domains |
| Cost | low | more interfaces & mapping |

## The dependency rule
> Source code dependencies point only inward. Nothing in an inner circle knows anything about an outer circle.

## Practical middle ground
- Package **by feature** (`order/`, `payment/`), not by layer (`controllers/`, `services/`).
- Keep JPA entities out of the API (DTOs/records at the edge).
- Extract ports only where infrastructure is likely to change or tests need it.
- Spring Modulith / ArchUnit to verify module boundaries.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-clean-code', 'What does clean code mean to you as a senior engineer? Give concrete practices.', 'design-patterns', 'concept', 'easy', '["clean-code","code-review","maintainability"]', 'For me clean code means the next person can understand and change it safely. Concretely: intention-revealing names, small functions that do one thing at one level of abstraction, no hidden side effects, and early returns instead of deep nesting. Make illegal states unrepresentable with types, like value objects instead of raw strings, and prefer immutability. Handle errors explicitly at the right layer. Comments explain why, not what. Tests are part of clean code: fast, readable, named after behavior. I also value consistency over personal taste, so formatting and static analysis are automated in CI. And I avoid over-engineering: duplication is cheaper than the wrong abstraction, so I abstract after the third similar case, not the first.', NULL, NULL, 80, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Practices with examples

| Practice | Before → After |
|---|---|
| Intention-revealing names | `d` → `daysSinceLastLogin` |
| Guard clauses | nested `if` pyramid → early `return`/`throw` |
| Value objects | `String email` → `record Email(String value)` with validation |
| No boolean flags | `send(msg, true)` → `sendUrgent(msg)` |
| Small, single-purpose methods | 200-line method → steps named by intent |
| Explicit errors | returning `null` → `Optional` / domain exception |
| Immutability | setters everywhere → records, `final`, withers |
| Comments = why | `// increment i` → `// PSP rejects retries within 2s, so we delay` |

```java
// Before
if (user != null) { if (user.isActive()) { if (!order.items().isEmpty()) { ... } } }

// After
if (user == null || !user.isActive()) throw new InactiveUserException();
if (order.items().isEmpty()) return OrderResult.empty();
...
```

## Automate it
Spotless/Checkstyle formatting, Error Prone / SpotBugs / SonarQube, ArchUnit for architecture rules — so reviews focus on design, not style.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-ddd-aggregates', 'Explain DDD bounded contexts, aggregates and domain events. How do they help microservice design?', 'design-patterns', 'concept', 'hard', '["ddd","aggregates","bounded-context"]', 'A bounded context is a boundary in which a model and its language are consistent. Customer means something different in billing than in shipping, and that''s fine as long as each context owns its model. Inside a context, an aggregate is a cluster of objects treated as one consistency unit with a root entity, like Order with its order lines. All changes go through the root, which enforces invariants, and one transaction modifies one aggregate. Other aggregates are referenced by id, not object references. When something important happens, the aggregate emits a domain event like OrderPlaced, and other aggregates or contexts react asynchronously, which gives eventual consistency between them. For microservices, bounded contexts are the best candidates for service boundaries, and the one-aggregate-per-transaction rule tells you where strong consistency is really needed.', NULL, NULL, 90, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Building blocks
- **Bounded context**: model + ubiquitous language + team ownership. Integrate via context mapping (anti-corruption layer, published language, events).
- **Aggregate**: consistency boundary; root enforces invariants; reference others **by id**; keep it small.
- **Domain event**: past-tense fact (`OrderPlaced`), published after commit (outbox).
- **Value object**: immutable, equality by value (`Money`, `Address`).

```java
public class Order {                                   // aggregate root
    private final OrderId id;
    private final List<OrderLine> lines = new ArrayList<>();
    private OrderStatus status = OrderStatus.DRAFT;
    private final List<DomainEvent> events = new ArrayList<>();

    public void addLine(ProductId p, int qty, Money price) {
        if (status != OrderStatus.DRAFT) throw new IllegalStateException("order locked");
        if (lines.size() >= 50) throw new TooManyLinesException();   // invariant
        lines.add(new OrderLine(p, qty, price));
    }

    public void place() {
        if (lines.isEmpty()) throw new EmptyOrderException();
        status = OrderStatus.PLACED;
        events.add(new OrderPlaced(id, total()));
    }
}
```

**Rule of thumb:** one transaction = one aggregate; cross-aggregate rules → domain events + eventual consistency (or a saga across contexts).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-factory-patterns', 'Static factory method vs Factory Method vs Abstract Factory vs Builder — explain with Java examples.', 'design-patterns', 'concept', 'easy', '["factory","builder","creational"]', 'A static factory method is just a named static method that returns an instance, like List.of, Optional.of or Duration.ofSeconds. Compared to constructors it can have a descriptive name, cache instances, and return a subtype. The Factory Method pattern lets subclasses decide which class to create, by overriding a creation method in a base class. Abstract Factory creates families of related objects through one interface, for example a cloud provider factory that returns matching storage and queue clients for AWS or GCP. Builder handles objects with many optional parameters, avoiding telescoping constructors and producing immutable objects, like HttpRequest.newBuilder. In Spring, the container itself is the big factory, and FactoryBean or at Bean methods are the factory hooks I use most.', NULL, NULL, 70, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Pattern | Intent | JDK / Spring example |
|---|---|---|
| Static factory | named creation, caching, subtype return | `List.of`, `Integer.valueOf` (caches −128..127), `EnumSet.of` |
| Factory Method | subclass decides concrete product | `Collection.iterator()`, `AbstractApplicationContext.createBeanFactory` |
| Abstract Factory | family of related products | `DocumentBuilderFactory`, cloud SDK client factories |
| Builder | many optional params, immutability | `HttpRequest.newBuilder()`, `StringBuilder`, Lombok `@Builder` |

```java
public final class Money {
    private Money(BigDecimal amount, Currency c) { ... }
    public static Money of(String amount, String currency) {          // static factory
        return new Money(new BigDecimal(amount), Currency.getInstance(currency));
    }
    public static Money zero(Currency c) { return new Money(BigDecimal.ZERO, c); }
}

interface CloudFactory { BlobStore blobStore(); MessageQueue queue(); }   // abstract factory
class AwsFactory implements CloudFactory { ... S3BlobStore / SqsQueue ... }
class GcpFactory implements CloudFactory { ... GcsBlobStore / PubSubQueue ... }

var req = HttpRequest.newBuilder(URI.create(url))                      // builder
        .timeout(Duration.ofSeconds(2)).header("Accept", "application/json").GET().build();
```

**When not to:** a factory with a single implementation and no variation is just indirection.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-hexagonal-architecture', 'What is Hexagonal Architecture (Ports & Adapters) and how would you structure a Spring Boot service with it?', 'design-patterns', 'concept', 'medium', '["hexagonal","ports-and-adapters","architecture"]', 'Hexagonal architecture puts the domain and use cases in the center, with no dependency on frameworks, databases or HTTP. The core defines ports, which are interfaces: inbound ports like a PlaceOrder use case, and outbound ports like an OrderRepository or PaymentGateway. Adapters on the outside implement them: a REST controller or Kafka listener drives the inbound port, and a JPA repository or HTTP client implements the outbound port. Dependencies always point inward. The benefits are testability, since I can test use cases with in-memory fakes, and the freedom to swap infrastructure, for example moving from REST to Kafka without touching business logic. The cost is more interfaces and mapping between domain objects and JPA entities, so I use it for services with real business rules, not thin CRUD.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart LR
  REST[REST controller] --> IN((Inbound port<br/>PlaceOrderUseCase))
  KAFKA[Kafka listener] --> IN
  IN --> CORE[Domain + application services]
  CORE --> OUT1((OrderRepository port))
  CORE --> OUT2((PaymentGateway port))
  OUT1 --> JPA[JPA adapter]
  OUT2 --> HTTP[Stripe HTTP adapter]
```

## Package layout

```text
order/
  domain/            Order, OrderLine, Money  (no Spring, no JPA annotations)
  application/
    port/in/         PlaceOrderUseCase
    port/out/        OrderRepository, PaymentGateway
    service/         PlaceOrderService implements PlaceOrderUseCase
  adapter/
    in/web/          OrderController
    in/messaging/    OrderCommandListener
    out/persistence/ OrderJpaEntity, OrderPersistenceAdapter
    out/payment/     StripePaymentAdapter
```

```java
public interface PaymentGateway { PaymentResult charge(OrderId id, Money amount); }   // port (core)

@Component
class StripePaymentAdapter implements PaymentGateway { ... }                          // adapter (outside)
```

## Enforce it
ArchUnit test: `noClasses().that().resideInAPackage("..domain..").should().dependOnClassesThat().resideInAnyPackage("org.springframework..", "jakarta.persistence..")`.

| Pros | Cons |
|---|---|
| framework-free domain, fast unit tests | more types & mapping |
| swap adapters (REST↔Kafka, Postgres↔Mongo) | overkill for simple CRUD |
| clear boundaries for teams | needs discipline/enforcement |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-proxy-decorator-aop', 'Proxy vs Decorator — and how does Spring AOP use proxies?', 'design-patterns', 'concept', 'medium', '["proxy","decorator","aop"]', 'Both wrap an object with the same interface. A decorator adds behavior and is usually composed explicitly, like wrapping an InputStream in a BufferedInputStream. A proxy controls access to the target: lazy loading, security, remote calls, or transactions. Spring AOP is proxy-based: for beans that need advice, like Transactional, Cacheable or Async, Spring creates a JDK dynamic proxy if the bean implements an interface, or a CGLIB subclass otherwise, and callers get the proxy instead of the real bean. That explains the classic pitfalls: self-invocation skips the proxy, final or private methods can''t be advised, and Hibernate lazy loading uses proxies too, which is why you get LazyInitializationException outside a session.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Decorator | Proxy |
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
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-singleton-pitfalls', 'How do you implement a thread-safe Singleton in Java, and why are Spring singletons different?', 'design-patterns', 'concept', 'easy', '["singleton","thread-safety"]', 'The simplest thread-safe singletons are an enum with one value, which also handles serialization and reflection, or the holder class idiom, where a static nested class holds the instance and the JVM''s class initialization guarantees lazy and thread-safe creation. Double-checked locking works only with a volatile field. But classic singletons are global state: hard to test and they hide dependencies. In Spring, singleton means one instance per application context, managed by the container and injected, so I get the benefits without static access. The catch is the same though: a Spring singleton is shared by all request threads, so it must be stateless or thread-safe, never store request data in fields.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
public enum IdGenerator {           // 1. enum singleton
    INSTANCE;
    private final AtomicLong seq = new AtomicLong();
    public long next() { return seq.incrementAndGet(); }
}

public final class Config {          // 2. holder idiom (lazy, no locking)
    private Config() {}
    private static final class Holder { static final Config INSTANCE = new Config(); }
    public static Config get() { return Holder.INSTANCE; }
}
```

| Classic singleton | Spring singleton bean |
|---|---|
| one per classloader | one per `ApplicationContext` |
| static access, hidden dependency | injected, mockable |
| hard to test | easy to replace in tests |

> [!WARNING]
> Bug seen in real code: `@Service` with a mutable field like `private User currentUser;` — shared across all requests → data leaks between users.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-solid-principles', 'Explain SOLID with real examples from a Spring codebase.', 'design-patterns', 'concept', 'easy', '["solid","oop","clean-code"]', 'Single responsibility: a class has one reason to change, so an OrderService doesn''t also format emails and call the payment API directly. Open-closed: I add a new payment method by adding a new PaymentProvider implementation, not by editing a giant switch. Liskov: a subclass must honor the parent''s contract, a classic violation is a read-only list that throws on add. Interface segregation: small focused interfaces, like separate reader and writer ports, so clients don''t depend on methods they don''t use. Dependency inversion: high-level code depends on abstractions, and Spring injects the implementation, which is what makes unit testing with fakes easy. I treat SOLID as guidelines, not rules: over-abstracting a simple CRUD service is its own problem.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Principle | Smell it prevents | Spring example |
|---|---|---|
| **S**ingle responsibility | God services | split `OrderService` / `OrderNotifier` / `PaymentGateway` |
| **O**pen–closed | growing `switch` on type | `List<PaymentProvider>` injected, pick by `supports(method)` |
| **L**iskov substitution | subclass breaks caller assumptions | `Square extends Rectangle`, unmodifiable list throwing on `add` |
| **I**nterface segregation | fat interfaces | `OrderReader` vs `OrderWriter` ports |
| **D**ependency inversion | domain depends on infrastructure | domain defines `PaymentPort`; adapter implements it (hexagonal) |

```java
public interface PaymentProvider {
    boolean supports(PaymentMethod m);
    PaymentResult pay(Order o);
}

@Service
class PaymentService {
    private final List<PaymentProvider> providers;          // OCP: new provider = new bean
    PaymentService(List<PaymentProvider> providers) { this.providers = providers; }

    PaymentResult pay(Order o) {
        return providers.stream().filter(p -> p.supports(o.method())).findFirst()
            .orElseThrow(() -> new UnsupportedPaymentMethod(o.method()))
            .pay(o);
    }
}
```

**Senior signal:** know when *not* to abstract (YAGNI) — one implementation rarely needs an interface unless it''s a port to infrastructure or needed for testing.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('dp-strategy-factory-spring', 'How do you implement Strategy and Factory patterns idiomatically in Spring?', 'design-patterns', 'concept', 'medium', '["strategy","factory","spring"]', 'Strategy encapsulates interchangeable algorithms behind one interface, for example different discount or shipping calculations. In Spring I make each strategy a bean implementing the interface, and inject them all as a Map of bean name to strategy, or a List, and build a lookup by a key the strategy exposes. That acts as the factory, so there''s no switch statement and adding a new strategy means adding one class. Spring itself is full of factories, BeanFactory and FactoryBean, and static factory methods like List.of or Duration.ofSeconds are the simplest form. I''d avoid a strategy when there are only two branches that rarely change; an if is more readable.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
public interface ShippingStrategy {
    Carrier carrier();
    Money cost(Parcel p);
}

@Component class GhnShipping implements ShippingStrategy { ... }
@Component class FedexShipping implements ShippingStrategy { ... }

@Component
class ShippingStrategyFactory {
    private final Map<Carrier, ShippingStrategy> byCarrier;

    ShippingStrategyFactory(List<ShippingStrategy> strategies) {
        this.byCarrier = strategies.stream()
            .collect(Collectors.toUnmodifiableMap(ShippingStrategy::carrier, Function.identity()));
    }

    ShippingStrategy get(Carrier c) {
        var s = byCarrier.get(c);
        if (s == null) throw new IllegalArgumentException("No strategy for " + c);
        return s;
    }
}
```

- Duplicate keys fail at startup (`toUnmodifiableMap` throws) — good fail-fast behavior.
- Alternatives: `Map<String, ShippingStrategy>` (bean name → bean) injected directly; Java `enum` with abstract methods for tiny cases; sealed interfaces + `switch` pattern matching (Java 21) when the set is closed.

**Related patterns:** Template Method (`JdbcTemplate`, `RestTemplate` callbacks), Chain of Responsibility (servlet filters, `HandlerInterceptor`), Observer (`ApplicationEventPublisher`).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ds-arraylist-vs-linkedlist', 'ArrayList vs LinkedList vs ArrayDeque — which do you use and why?', 'data-structures', 'concept', 'easy', '["arraylist","linkedlist","arraydeque","cpu-cache"]', 'ArrayList is backed by a resizable array: O of one random access, amortized O of one append, and inserting or removing in the middle shifts elements, O of n. LinkedList is a doubly linked list: O of one insert or remove only if you already hold the node through an iterator; finding a position is O of n, and every element is a separate node object with two pointers, so it uses several times more memory and is cache-unfriendly. In practice ArrayList beats LinkedList almost everywhere, even for many middle inserts, because copying contiguous memory is very fast. For queues and stacks I use ArrayDeque, which is a circular array, faster than LinkedList and the legacy Stack class. I''d only pick LinkedList when I need its iterator-based removal semantics, which is rare.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Operation | ArrayList | LinkedList | ArrayDeque |
|---|---|---|---|
| `get(i)` | **O(1)** | O(n) | — |
| add at end | O(1) amortized | O(1) | O(1) amortized |
| add/remove at front | O(n) | O(1) | **O(1)** |
| insert in middle | O(n) shift | O(n) to find + O(1) link | — |
| Memory per element | ~4–8 B ref | ~24–40 B node + ref | ~4–8 B ref |
| CPU cache locality | excellent | poor (pointer chasing) | excellent |

## Growth
ArrayList grows by **1.5×** (`newCap = old + old >> 1`) → pre-size with `new ArrayList<>(n)` when known.

## Rules of thumb
- List → `ArrayList`.
- Queue/Deque/Stack → `ArrayDeque` (no `null`s).
- Concurrent queue → `ConcurrentLinkedQueue` / `ArrayBlockingQueue` / `LinkedBlockingQueue`.
- Immutable → `List.of(...)` / `List.copyOf(...)`.

**Trap:** `list.remove(int)` vs `remove(Object)` overload with `List<Integer>`; and `ConcurrentModificationException` when removing in a for-each loop → use `removeIf` or an `Iterator`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ds-concurrent-collections', 'Which concurrent collections do you know, and how do BlockingQueue and CopyOnWriteArrayList work?', 'data-structures', 'concept', 'medium', '["concurrent-collections","blockingqueue","copyonwrite"]', 'The main ones are ConcurrentHashMap for maps, ConcurrentSkipListMap and Set when I need sorted concurrent access, CopyOnWriteArrayList for read-mostly lists, ConcurrentLinkedQueue as a lock-free unbounded queue, and the BlockingQueue family for producer-consumer. CopyOnWriteArrayList copies the whole array on every write, so reads are lock-free and iterators never throw ConcurrentModificationException, perfect for listener lists, but terrible for frequent writes. BlockingQueues make producers wait when full and consumers wait when empty: ArrayBlockingQueue is bounded with one lock, LinkedBlockingQueue has separate put and take locks and is unbounded by default, which is a memory risk, SynchronousQueue hands off directly with zero capacity, and DelayQueue releases elements after a delay. I always prefer bounded queues to get backpressure.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Collection | Mechanism | Use case |
|---|---|---|
| `ConcurrentHashMap` | CAS + per-bin locks | shared caches, counters |
| `ConcurrentSkipListMap/Set` | lock-free skip list | sorted concurrent index, time windows |
| `CopyOnWriteArrayList` | copy array on write | listeners, config lists (read ≫ write) |
| `ConcurrentLinkedQueue/Deque` | lock-free (Michael–Scott) | non-blocking work queues |
| `ArrayBlockingQueue` | bounded, single lock | backpressure between stages |
| `LinkedBlockingQueue` | two locks; **unbounded by default** | executor queues (set a capacity!) |
| `SynchronousQueue` | direct hand-off | `newCachedThreadPool` |
| `DelayQueue` / `PriorityBlockingQueue` | heap | scheduling, retries with delay |
| `LinkedTransferQueue` | hand-off or enqueue | high-throughput pipelines |

```java
BlockingQueue<Event> q = new ArrayBlockingQueue<>(10_000);
// producer
if (!q.offer(event, 50, TimeUnit.MILLISECONDS)) metrics.dropped.increment();   // explicit backpressure
// consumer
Event e = q.take();
```

**Avoid:** `Collections.synchronizedList` for compound operations without external locking; legacy `Vector`/`Hashtable`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ds-hashset-hashmap-relationship', 'How is HashSet implemented, and how do HashMap, LinkedHashMap and TreeMap differ?', 'data-structures', 'concept', 'medium', '["hashset","hashmap","treemap","linkedhashmap"]', 'HashSet is just a wrapper around a HashMap: each element is stored as a key with a shared dummy value, so add, remove and contains are average O of one and depend on good hashCode and equals. LinkedHashMap extends HashMap with a doubly linked list through the entries, so iteration follows insertion order, or access order, which makes it a natural LRU cache. TreeMap is a red-black tree ordered by the keys'' compareTo or a Comparator, so operations are O of log n, but you get sorted iteration and navigation methods like floorKey, ceilingKey and subMap, which are great for time ranges or leaderboards. TreeMap uses compareTo instead of equals for key identity, so the two must be consistent. Same split for sets: HashSet, LinkedHashSet and TreeSet.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
// java.util.HashSet (simplified)
private transient HashMap<E, Object> map;
private static final Object PRESENT = new Object();
public boolean add(E e) { return map.put(e, PRESENT) == null; }
```

| | HashMap | LinkedHashMap | TreeMap |
|---|---|---|---|
| Structure | array of buckets (+ tree bins) | HashMap + doubly linked list | red-black tree |
| get/put | O(1) avg | O(1) avg | O(log n) |
| Order | none | insertion or access | sorted by key |
| `null` key | 1 allowed | 1 allowed | ✗ (with natural ordering) |
| Extras | — | `removeEldestEntry` (LRU) | `floorKey`, `ceilingEntry`, `headMap`, `subMap` |
| Key contract | `hashCode`/`equals` | same | `compareTo` / `Comparator` |

```java
// Find the price tier for a quantity
TreeMap<Integer, BigDecimal> tiers = new TreeMap<>(Map.of(1, p1, 100, p2, 1000, p3));
BigDecimal unitPrice = tiers.floorEntry(quantity).getValue();
```

**Thread-safe counterparts:** `ConcurrentHashMap`, `ConcurrentSkipListMap` (sorted), `ConcurrentHashMap.newKeySet()`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ds-java-collections-complexity', 'Give the time complexity of common Java collections and when you''d choose each.', 'data-structures', 'concept', 'easy', '["big-o","collections","cheat-sheet"]', 'For lookups by key, HashMap and HashSet are O of one on average. When I need ordering, TreeMap and TreeSet are O of log n with range queries. ArrayList gives O of one index access and append. ArrayDeque gives O of one at both ends, so it''s my queue and stack. PriorityQueue is a binary heap: O of log n offer and poll, O of one peek, but contains is O of n. For concurrent code: ConcurrentHashMap, ConcurrentSkipListMap for sorted, CopyOnWriteArrayList for read-mostly lists like listeners, and BlockingQueues for producer-consumer. I always mention that Big O hides constants: memory layout and boxing often matter more, which is why primitive arrays or specialized libraries win in hot paths.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Collection | Add | Remove | Get / contains | Notes |
|---|---|---|---|---|
| `ArrayList` | O(1)* | O(n) | O(1) index / O(n) contains | default list |
| `LinkedList` | O(1) | O(1) via iterator | O(n) | rarely the right choice |
| `ArrayDeque` | O(1)* ends | O(1) ends | — | queue/stack |
| `HashMap`/`HashSet` | O(1) avg | O(1) avg | O(1) avg (O(log n) worst, tree bins) | |
| `LinkedHashMap` | O(1) | O(1) | O(1) | ordered; LRU |
| `TreeMap`/`TreeSet` | O(log n) | O(log n) | O(log n) | sorted, range ops |
| `PriorityQueue` | O(log n) | O(log n) poll, O(n) arbitrary | O(1) peek, O(n) contains | binary heap |
| `ConcurrentHashMap` | O(1) | O(1) | O(1) | lock-free reads |
| `ConcurrentSkipListMap` | O(log n) | O(log n) | O(log n) | concurrent + sorted |
| `CopyOnWriteArrayList` | **O(n)** (copy) | O(n) | O(1) | read-mostly |

\* amortized

**Senior nuance:** boxing (`List<Integer>`: 16 B object per element) and cache misses can dominate; for millions of primitives use `int[]`, `IntStream`, or primitive collections (fastutil, Eclipse Collections).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ds-priorityqueue-heap', 'How does PriorityQueue work internally, and where would you use a heap in backend code?', 'data-structures', 'concept', 'medium', '["heap","priorityqueue","scheduling"]', 'PriorityQueue is a binary min-heap stored in an array: for an element at index i, its children are at two i plus one and two i plus two. Offer appends to the end and sifts up, poll moves the last element to the root and sifts down, both O of log n, and peek is O of one. Building a heap from a collection is O of n. It''s not sorted, iteration order is arbitrary, and it''s not thread-safe; PriorityBlockingQueue is the concurrent version. In backend systems heaps show up in top-K problems, merging sorted streams, scheduling the next timer or delayed job, like DelayQueue or ScheduledThreadPoolExecutor, and in algorithms like Dijkstra. For top K largest I keep a min-heap of size K so memory stays bounded.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```text
index:   0   1   2   3   4   5
heap:   [2,  5,  3,  9,  6,  8]      parent(i) = (i-1)/2, children = 2i+1, 2i+2
```

| Operation | Cost |
|---|---|
| `offer` | O(log n) — sift up |
| `poll` | O(log n) — sift down |
| `peek` | O(1) |
| `remove(Object)` / `contains` | O(n) |
| heapify (`new PriorityQueue<>(collection)`) | O(n) |

```java
// Next job to run: earliest deadline first
PriorityQueue<Job> jobs = new PriorityQueue<>(Comparator.comparing(Job::runAt));

// Top K largest with bounded memory
PriorityQueue<Long> minHeap = new PriorityQueue<>();
for (long v : stream) { minHeap.offer(v); if (minHeap.size() > k) minHeap.poll(); }
```

**Where the JDK uses heaps:** `ScheduledThreadPoolExecutor` (delayed work queue), `DelayQueue`, `Timer`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-checked-vs-unchecked-exceptions', 'Checked vs unchecked exceptions — how do you design error handling in a service?', 'core-java', 'concept', 'easy', '["exceptions","api-design"]', 'Checked exceptions extend Exception and must be declared or handled, unchecked ones extend RuntimeException. In service code I mostly use unchecked, domain-specific exceptions, like OrderNotFoundException, because checked exceptions leak through every layer and don''t compose with lambdas and streams. I wrap low-level checked exceptions at the boundary, keeping the cause. Then a single global handler, ControllerAdvice in Spring, maps them to HTTP status codes and a consistent error body like Problem Details. I never swallow exceptions, I log once at the boundary rather than at every layer, and I use try-with-resources for anything closeable.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Hierarchy

`Throwable` → `Error` (don''t catch: `OutOfMemoryError`, `StackOverflowError`) and `Exception` → checked; `RuntimeException` → unchecked.

## Service-layer guidelines

- Domain exceptions: `unchecked`, meaningful names, carry context (ids), keep the `cause`.
- Translate at boundaries (repository/HTTP client) — callers shouldn''t see `SQLException`.
- **Log once**, at the edge, with correlation id. Log-and-rethrow everywhere = duplicate noise.
- `try-with-resources` for `AutoCloseable`; suppressed exceptions preserved.
- Don''t use exceptions for control flow in hot paths (stack trace cost; can disable via constructor flags).

```java
@RestControllerAdvice
class ApiErrors {
    @ExceptionHandler(OrderNotFoundException.class)
    ProblemDetail notFound(OrderNotFoundException e) {
        var pd = ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, e.getMessage());
        pd.setProperty("orderId", e.orderId());
        return pd;
    }
}
```

**Follow-up:** What happens to `@Transactional` on a checked exception? (By default Spring rolls back only on unchecked exceptions and `Error`; use `rollbackFor`.)
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-equals-hashcode', 'What is the equals/hashCode contract and what breaks if you violate it?', 'core-java', 'concept', 'easy', '["object","collections"]', 'If two objects are equal according to equals, they must return the same hashCode. The reverse is not required, unequal objects may collide. equals must be reflexive, symmetric, transitive, consistent, and return false for null. If I override equals but not hashCode, hash-based collections break: I can put an object in a HashSet and then contains returns false for an equal instance because it looks in a different bucket. In practice I use records or generate both methods from the same immutable fields, and for JPA entities I base equality on a business key or the id with care, never on mutable fields.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## The contract

1. `a.equals(b)` ⇒ `a.hashCode() == b.hashCode()`.
2. `equals` is reflexive, symmetric, transitive, consistent; `x.equals(null) == false`.
3. Same hash does **not** imply equal (collisions are fine).

## What breaks

```java
class Point { int x, y; /* equals overridden, hashCode NOT */ }

Set<Point> set = new HashSet<>();
set.add(new Point(1, 2));
set.contains(new Point(1, 2)); // false — different identity hash → different bucket
```

- Symmetry violations with inheritance (`ColorPoint extends Point`) → prefer composition, or `getClass()` checks.
- Mutable fields in `hashCode` → object "disappears" from a `HashSet` after mutation.

## Modern approach

```java
record Point(int x, int y) {} // equals/hashCode/toString generated from components
```

**JPA entities:** don''t use generated `@Id` alone when entities may be compared before persist; use a natural/business key or a UUID assigned at construction, and keep `hashCode` stable (e.g. `getClass().hashCode()`).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-hashmap-internals', 'How does HashMap work internally, and what changed in Java 8?', 'core-java', 'concept', 'medium', '["collections","hashmap","hashing"]', 'HashMap is an array of buckets. When I put a key, it calls hashCode, spreads the high bits into the low bits, and masks with table size minus one to pick a bucket. Collisions are chained in a linked list, and since Java 8 a bucket turns into a red-black tree once it has more than eight entries and the table has at least sixty-four buckets, so worst-case lookup goes from O of n to O of log n. When size passes capacity times load factor, 0.75 by default, the table doubles and entries are split between the old index and old index plus old capacity. The contract that matters in practice: equal objects must have equal hash codes, keys should be immutable, and HashMap is not thread-safe, so for concurrent access I use ConcurrentHashMap.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Structure

- `Node<K,V>[] table` — capacity is always a power of two (default 16).
- Index = `(n - 1) & hash`, where `hash = h ^ (h >>> 16)` (spreads high bits so small tables still use them).
- Each bucket: linked list of `Node`s → **treeified** into a red-black tree (`TreeNode`) when the bucket has **> 8** nodes *and* `table.length >= 64` (otherwise it resizes instead). Untreeify at ≤ 6.

## put() flow

1. Lazily allocate the table on first put.
2. Compute index; empty bucket → insert.
3. Otherwise walk the chain: same `hash` **and** `equals` → replace value.
4. Append; treeify if threshold reached.
5. `++size > threshold` (`capacity * loadFactor`) → `resize()` (double). Because capacity is a power of two, each entry either stays at `i` or moves to `i + oldCap` — no rehash needed.

## Gotchas interviewers probe

| Topic | Answer |
|---|---|
| Mutable keys | Changing a field used in `hashCode` after insertion → entry becomes unreachable. |
| `null` | One `null` key allowed (bucket 0); `ConcurrentHashMap` allows none. |
| Iteration order | Not guaranteed; use `LinkedHashMap` (insertion/access order — LRU via `removeEldestEntry`). |
| Concurrency | Concurrent puts can lose updates; pre-Java 8 resize could create a cycle (infinite loop). |
| Initial capacity | Pre-size with `HashMap.newHashMap(expected)` (Java 19+) to avoid resizes. |

```java
// LRU cache in a few lines
class Lru<K, V> extends LinkedHashMap<K, V> {
    private final int max;
    Lru(int max) { super(16, 0.75f, true); this.max = max; }
    @Override protected boolean removeEldestEntry(Map.Entry<K, V> e) { return size() > max; }
}
```

**Follow-ups:** Why power-of-two capacity? How does `ConcurrentHashMap` differ (CAS on empty bin, `synchronized` on bin head, no segment locks since Java 8)?
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-immutability-records', 'How do you design an immutable class, and where do records fit?', 'core-java', 'concept', 'medium', '["immutability","records","design"]', 'An immutable class has final fields set once in the constructor, no setters, is final or has a private constructor so subclasses can''t add mutability, and makes defensive copies of mutable inputs and outputs like lists or dates. Immutability gives me thread safety for free, safe sharing and caching, and good hash keys. Records, since Java 16, give me a concise transparent data carrier with final fields, a canonical constructor, and generated equals, hashCode and toString. They are shallowly immutable, so I still copy collections in a compact constructor with List.copyOf. I use records for DTOs, value objects and events, but not for JPA entities, which need a no-arg constructor and mutable state.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Checklist

- `final` class (or private constructor + factories).
- All fields `private final`.
- No setters / mutators; "withers" return new instances.
- Defensive copies of mutable inputs **and** getters (`List.copyOf`, `new Date(d.getTime())`).
- Don''t leak `this` from the constructor.

## Records

```java
public record Money(BigDecimal amount, Currency currency) {
    public Money {                       // compact canonical constructor
        Objects.requireNonNull(amount);
        if (amount.scale() > currency.getDefaultFractionDigits())
            throw new IllegalArgumentException("bad scale");
    }
    public Money plus(Money o) { return new Money(amount.add(o.amount), currency); }
}

public record Order(String id, List<Line> lines) {
    public Order { lines = List.copyOf(lines); } // shallow → copy collections
}
```

| Good fit | Poor fit |
|---|---|
| DTOs, API responses, Kafka events, value objects, composite map keys | JPA entities (proxies, no-arg ctor, mutable), types needing inheritance |

**Follow-up:** Why are immutable objects thread-safe? (Final field semantics in the JMM guarantee visibility of fields after construction without synchronization.)
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-streams-pitfalls', 'When would you avoid Java Streams or parallel streams?', 'core-java', 'concept', 'medium', '["streams","performance","functional"]', 'Streams are great for readable, declarative transformations, but I avoid them in very hot loops where boxing and lambda overhead matter, when I need checked exceptions or early exits with complex state, and when a simple for loop is clearer. Parallel streams I use rarely: they run on the shared common ForkJoinPool, so one blocking task can starve the whole application, and they only pay off for large, CPU-bound, easily splittable data like arrays, with no shared mutable state. For IO-bound work I prefer an explicit executor or virtual threads. Also streams are lazy and single-use, and side effects inside map or peek are a code smell.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Where streams shine
Filtering/mapping/grouping collections: `collect(groupingBy(..., counting()))`, `toMap` with merge function, `flatMap` over nested data.

## Pitfalls

| Pitfall | Fix |
|---|---|
| Boxing in numeric pipelines | `IntStream`, `mapToLong`, `sum()` |
| `toMap` throws on duplicate keys | Provide a merge function |
| Side effects in `map`/`peek` | Keep pipelines pure; use `forEach` at the end only |
| Reusing a stream | Streams are single-use → `IllegalStateException` |
| Parallel + blocking IO | Uses `ForkJoinPool.commonPool()` (cores − 1) → starves other code |
| Parallel on `LinkedList` / `Stream.iterate` | Poor splitting → slower than sequential |
| Ordered ops (`limit`, `findFirst`) in parallel | Expensive; use `unordered()` / `findAny` |

```java
// IO fan-out: don''t use parallelStream — use virtual threads (Java 21)
try (var exec = Executors.newVirtualThreadPerTaskExecutor()) {
    List<Future<Price>> fs = ids.stream().map(id -> exec.submit(() -> client.price(id))).toList();
    for (var f : fs) prices.add(f.get());
}
```

**Rule of thumb:** measure with JMH before claiming a parallel stream is faster.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('java-string-immutability-pool', 'Why is String immutable, and what are the String pool and compact strings?', 'core-java', 'concept', 'easy', '["string","memory"]', 'String is immutable for security, thread safety and caching. Strings are used as class names, file paths, URLs and map keys, so if they could change after a check, you''d get security bugs and broken hash maps. Immutability also lets the JVM cache the hash code and share instances in the string pool, which lives on the heap since Java 7. Literals are interned automatically, new String always creates a new object. Since Java 9, compact strings store Latin-1 text in a byte array with one byte per char, which roughly halves memory for most text. For building strings in loops I use StringBuilder, though simple concatenation is optimized with invokedynamic since Java 9.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '- **Immutability benefits:** safe as `HashMap` keys (hash cached), thread-safe sharing, security (class loading, paths), pooling.
- **String pool:** literals and `intern()` results; on the heap since Java 7 (GC-able). `"a" == "a"` is true; `new String("a") == "a"` is false → always use `equals`.
- **Compact strings (Java 9, JEP 254):** `byte[] value` + `coder` (LATIN1/UTF16).
- **Concatenation:** `javac` emits `invokedynamic` → `StringConcatFactory` (Java 9+); still use `StringBuilder` inside loops.
- **G1 string deduplication** (`-XX:+UseStringDeduplication`) dedups backing arrays of long-lived strings.
- Passwords: prefer `char[]` so they can be zeroed (strings linger in the heap until GC).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-garbage-collectors', 'Compare G1, ZGC and Parallel GC. How do you choose and tune a collector?', 'jvm', 'concept', 'hard', '["gc","g1","zgc","tuning"]', 'Parallel GC maximizes throughput with stop-the-world collections, good for batch jobs where pauses don''t matter. G1, the default since Java 9, splits the heap into regions, collects the regions with the most garbage first and targets a pause goal, 200 milliseconds by default, a good balance for most services. ZGC, generational since Java 21, does almost everything concurrently with colored pointers and load barriers, giving sub-millisecond pauses even on huge heaps, at the cost of some CPU and throughput. My approach: start with G1 and a sensible heap size, turn on GC logging, measure p99 latency and allocation rate, and switch to ZGC only if pause times are a real SLO problem. Most GC issues are actually allocation or leak problems, so I fix the code before tuning flags.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Generational hypothesis
Most objects die young → cheap young collections (copying Eden → Survivor → promote to Old after tenuring threshold).

| Collector | Pauses | Best for | Notes |
|---|---|---|---|
| Serial | STW, single thread | tiny heaps, CLI | default in very small containers (<2 CPU / <1.8 GB) |
| Parallel | STW, multi-thread | batch, throughput | |
| **G1** (default) | short STW + concurrent marking | most services, 4–32 GB | `-XX:MaxGCPauseMillis=200`, humongous objects ≥ ½ region |
| **ZGC** (gen. in 21+) | < 1 ms | latency-sensitive, large heaps | colored pointers + load barriers; more CPU |
| Shenandoah | < 10 ms | similar to ZGC | concurrent compaction via forwarding pointers |

## Tuning workflow
1. Enable logs: `-Xlog:gc*:file=gc.log:time,uptime,level,tags`.
2. Look at: allocation rate, promotion rate, pause p99, time in GC %, old-gen after full GC (leak?).
3. Fix code first: reduce allocation (pooling buffers, avoiding boxing, streaming large payloads).
4. Size heap (`-Xms = -Xmx` in prod for predictability).
5. Only then flags: pause target, `G1HeapRegionSize` for humongous allocations, or switch collector.

```bash
-XX:+UseZGC -XX:+ZGenerational   # Java 21 (generational is default from 23)
```

**Follow-ups:** What is a safepoint? What triggers a Full GC in G1 (evacuation failure, humongous allocation failure, metaspace)?
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-jit-classloading', 'How does the JIT compiler work, and why do Java services need warm-up?', 'jvm', 'concept', 'medium', '["jit","performance","startup"]', 'The JVM starts by interpreting bytecode, profiles which methods are hot, and compiles them with tiered compilation: C1 for quick compilation with profiling, then C2 for heavily optimized code using inlining, escape analysis and speculative optimizations based on observed types. If an assumption breaks, it deoptimizes back to the interpreter. That''s why a freshly started service has worse latency for the first minutes. To deal with it I use readiness probes plus warm-up traffic, and for fast startup options like Class Data Sharing, CRaC checkpoints, or GraalVM native image, which trades peak throughput and some dynamic features for millisecond startup. Spring Boot 3 supports both AOT and native.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Tiered compilation
`Interpreter (level 0)` → `C1 with profiling (3)` → `C2 optimized (4)`.
Key C2 optimizations: **inlining** (the mother of all optimizations), escape analysis / scalar replacement, loop unrolling, lock elision, devirtualization of monomorphic call sites.

## Warm-up strategies

| Technique | Trade-off |
|---|---|
| Readiness probe + synthetic warm-up requests | simple; slower rollout |
| AppCDS / CDS archives (`-XX:SharedArchiveFile`) | faster class loading, small gain |
| Project Leyden AOT cache (JDK 24+) | caches loaded/linked classes & profiles |
| CRaC (checkpoint/restore) | near-instant start; must handle open sockets/secrets |
| GraalVM native image | ms startup, low RSS; closed-world, reflection config, lower peak perf |

## Class loading (bonus)
Bootstrap → Platform → Application loaders, **parent delegation**. Phases: load → link (verify, prepare, resolve) → initialize (`<clinit>`, thread-safe → basis of the *holder idiom* singleton).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-memory-leak-diagnosis', 'A service''s heap keeps growing until OOM in production. How do you investigate?', 'jvm', 'concept', 'hard', '["troubleshooting","heap-dump","production"]', 'First I confirm it''s a real leak and not just a heap that''s too small: I look at old generation usage after each full or mixed GC in GC logs or metrics. If the floor keeps rising, it''s a leak. I make sure the JVM writes a heap dump on OutOfMemoryError, or I take one with jcmd GC.heap_dump on a pod I''ve pulled out of the load balancer, then open it in Eclipse MAT and look at the dominator tree and the leak suspects report to find which objects retain most memory and their GC root path. Typical culprits are unbounded caches or maps, ThreadLocals in thread pools, listeners never removed, and classloader leaks on redeploy. If the heap is fine but the pod still gets killed, it''s native memory, so I use Native Memory Tracking. Then I fix, add a bounded cache or eviction, and add an alert on old-gen after GC.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Step by step

1. **Confirm**: old-gen occupancy *after* GC trending up (Micrometer `jvm_memory_used_bytes{area="heap"}`, GC logs). Saw-tooth with stable floor = not a leak.
2. **Capture evidence** safely:
   ```bash
   -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps
   jcmd <pid> GC.class_histogram | head -30      # cheap, quick look
   jcmd <pid> GC.heap_dump /dumps/app.hprof       # STW! drain traffic first
   ```
3. **Analyze** in Eclipse MAT: *Leak Suspects*, *Dominator Tree*, *Path to GC Roots (exclude weak refs)*. Compare two histograms taken minutes apart.
4. **Common causes**

| Cause | Fix |
|---|---|
| Unbounded `static Map` cache | Caffeine with `maximumSize` / TTL |
| `ThreadLocal` in pooled threads | `remove()` in `finally` |
| Listeners/callbacks not deregistered | Weak refs or explicit lifecycle |
| Huge result sets loaded in memory | Pagination / streaming (`Stream<T>` with fetch size) |
| Classloader leak (hot redeploy) | Stop threads/drivers on shutdown |
| Native: direct buffers, Netty, glibc arenas | NMT, `MALLOC_ARENA_MAX=2`, jemalloc |

5. **Prevent**: alert on heap-after-GC > 80 %, load test with soak runs, JFR continuous recording (`-XX:StartFlightRecording`) for allocation profiling.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-memory-model-areas', 'Describe the JVM memory areas. What lives on the heap vs the stack vs metaspace?', 'jvm', 'concept', 'medium', '["jvm","memory","heap"]', 'Each thread has its own stack with frames holding local primitives and references, plus a program counter. The heap is shared and holds all objects and arrays, and it''s what the garbage collector manages, usually split into young and old generations. Metaspace, since Java 8, holds class metadata in native memory instead of the old PermGen, so it''s bounded by MaxMetaspaceSize rather than heap. There''s also the code cache for JIT-compiled code, and direct buffers and thread stacks in native memory. In containers this matters: total memory is heap plus metaspace plus thread stacks plus direct memory, so I set MaxRAMPercentage to around 70 to 75 percent and leave headroom, otherwise the pod gets OOM-killed even though the heap looks fine.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Area | Shared? | Contents | Error when full |
|---|---|---|---|
| Thread stack | per thread | frames: locals, operand stack, return address | `StackOverflowError` |
| Heap (young: Eden + Survivors, old) | shared | objects, arrays, string pool | `OutOfMemoryError: Java heap space` |
| Metaspace (native) | shared | class metadata, method bytecode | `OOM: Metaspace` (classloader leaks!) |
| Code cache | shared | JIT-compiled native code | JIT stops compiling |
| Direct / native | shared | `ByteBuffer.allocateDirect`, Netty, thread stacks | `OOM: Direct buffer memory` / container OOMKill |

## Escape analysis
The JIT may **scalar-replace** objects that never escape a method, so "all objects are on the heap" is the logical model, not always the physical one.

## Containers (the practical part)

```bash
JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError -XX:+HeapDumpOnOutOfMemoryError"
```

- JVM is container-aware since 10 (8u191).
- Pod memory = heap + metaspace + (threads × `-Xss`) + direct + code cache + GC overhead.
- Diagnose native growth with `-XX:NativeMemoryTracking=summary` + `jcmd <pid> VM.native_memory`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('jvm-production-cpu-spike', 'CPU is at 100% on one Java pod. Walk me through finding the cause.', 'jvm', 'concept', 'medium', '["troubleshooting","profiling","threads"]', 'First I check whether it''s the application or the GC: GC logs or the GC time metric tell me quickly if the JVM is thrashing because the heap is nearly full. If it''s application threads, I find the hottest threads with top dash H on the process, convert the thread id to hex, and match it against a thread dump from jcmd Thread.print, taking three dumps a few seconds apart to see which stacks stay hot. Better still, I use async-profiler or a JFR recording to get a flame graph with low overhead. Common causes are infinite loops, catastrophic regex backtracking, a hot lock being spun on, excessive logging or serialization, and retry storms. After the fix I add a regression test and a CPU alert, and I check if the deployment changed traffic patterns.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```bash
# 1. GC or app?
jcmd <pid> GC.heap_info ; jstat -gcutil <pid> 1000 5

# 2. Hot threads
top -H -p <pid>                 # note TID with high %CPU
printf ''%x\n'' <tid>             # → nid=0x...
jcmd <pid> Thread.print > td1.txt   # repeat 3× ~5s apart, grep nid

# 3. Profile (low overhead, production-safe)
asprof -d 30 -e cpu -f /tmp/flame.html <pid>
jcmd <pid> JFR.start duration=60s filename=/tmp/rec.jfr
```

| Symptom in profile | Likely cause |
|---|---|
| `java.util.regex.Pattern$Loop` | catastrophic backtracking on user input |
| `HashMap.getNode` spinning (old JDK) | concurrent modification of HashMap |
| GC threads dominate | heap too small / leak / allocation storm |
| Jackson / logging frames | serializing huge objects, debug logging in prod |
| `Unsafe.park` + spin | lock contention; consider lock-free / sharding |

Mitigate first (scale out, roll back, rate-limit), diagnose second, then postmortem.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-binary-tree-level-order', 'LeetCode 102 — Binary Tree Level Order Traversal', 'coding', 'coding', 'medium', '["tree","bfs","queue"]', 'This is a breadth-first search with a queue. I push the root, then loop while the queue isn''t empty: I record the queue size, which is the number of nodes in the current level, poll exactly that many nodes, add their values to a level list, and push their non-null children. After the inner loop I add the level list to the result. Every node is enqueued and dequeued once, so O of n time, and the queue holds at most one level, O of the tree width. The level-size snapshot is the key trick, and the same template solves right side view, zigzag order and minimum depth.', 'https://leetcode.com/problems/binary-tree-level-order-traversal/', 'O(n) time · O(width) space', 150, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Return the values of a binary tree level by level, left to right.

```java
class Solution {
    public List<List<Integer>> levelOrder(TreeNode root) {
        List<List<Integer>> result = new ArrayList<>();
        if (root == null) return result;
        ArrayDeque<TreeNode> queue = new ArrayDeque<>();
        queue.add(root);
        while (!queue.isEmpty()) {
            int size = queue.size();                      // nodes in this level
            List<Integer> level = new ArrayList<>(size);
            for (int i = 0; i < size; i++) {
                TreeNode node = queue.poll();
                level.add(node.val);
                if (node.left != null) queue.add(node.left);
                if (node.right != null) queue.add(node.right);
            }
            result.add(level);
        }
        return result;
    }
}
```

**Same template:** Right Side View (199), Zigzag (103), Minimum Depth (111), Average of Levels (637).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-coin-change', 'LeetCode 322 — Coin Change (dynamic programming)', 'coding', 'coding', 'medium', '["dynamic-programming"]', 'Greedy doesn''t work for arbitrary coin systems, so I use dynamic programming. Let dp of a be the minimum number of coins to make amount a. dp of zero is zero, and for every amount from one to the target, dp of a is one plus the minimum of dp of a minus coin, over all coins that fit. I initialize everything to amount plus one as infinity, and at the end if dp of amount is still larger than amount, it''s impossible, so return minus one. It''s O of amount times number of coins time and O of amount space. I''d explain the recurrence first, maybe show the top-down memoized version, then convert to the bottom-up table.', 'https://leetcode.com/problems/coin-change/', 'O(amount × coins) time · O(amount) space', 90, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given coin denominations and an `amount`, return the fewest coins needed to make that amount, or `-1` if impossible (unlimited coins of each kind).

## Recurrence
`dp[0] = 0`, `dp[a] = 1 + min(dp[a - c])` for each coin `c ≤ a`.

```java
class Solution {
    public int coinChange(int[] coins, int amount) {
        int[] dp = new int[amount + 1];
        Arrays.fill(dp, amount + 1);          // "infinity"
        dp[0] = 0;
        for (int a = 1; a <= amount; a++) {
            for (int c : coins) {
                if (c <= a) dp[a] = Math.min(dp[a], dp[a - c] + 1);
            }
        }
        return dp[amount] > amount ? -1 : dp[amount];
    }
}
```

**Complexity:** O(amount × |coins|) time, O(amount) space.

**DP interview recipe:** define state → recurrence → base case → order of evaluation → space optimization. Related: Coin Change II (518, count ways — loop coins outer), Longest Increasing Subsequence (300).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-course-schedule', 'LeetCode 207 — Course Schedule (cycle detection / topological sort)', 'coding', 'coding', 'medium', '["graph","topological-sort","bfs"]', 'Courses and prerequisites form a directed graph, and I can finish all courses only if the graph has no cycle. I use Kahn''s algorithm: build an adjacency list and an in-degree count for each course, put all courses with in-degree zero in a queue, and repeatedly take one, count it as taken, and decrement the in-degree of its neighbors, adding any that drop to zero. If at the end I''ve taken all courses, there''s no cycle. It''s O of V plus E. The same algorithm gives a valid order, which is Course Schedule Two, and it''s exactly how build tools or workflow engines resolve task dependencies, or how you''d detect circular dependencies between Spring beans or microservices.', 'https://leetcode.com/problems/course-schedule/', 'O(V + E) time and space', 70, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
There are `numCourses` courses labeled `0..n-1` and pairs `[a, b]` meaning you must take `b` before `a`. Return whether you can finish all courses.

```java
class Solution {
    public boolean canFinish(int numCourses, int[][] prerequisites) {
        List<List<Integer>> graph = new ArrayList<>();
        for (int i = 0; i < numCourses; i++) graph.add(new ArrayList<>());
        int[] indegree = new int[numCourses];
        for (int[] p : prerequisites) {
            graph.get(p[1]).add(p[0]);
            indegree[p[0]]++;
        }

        ArrayDeque<Integer> queue = new ArrayDeque<>();
        for (int i = 0; i < numCourses; i++) if (indegree[i] == 0) queue.add(i);

        int taken = 0;
        while (!queue.isEmpty()) {
            int course = queue.poll();
            taken++;
            for (int next : graph.get(course)) {
                if (--indegree[next] == 0) queue.add(next);
            }
        }
        return taken == numCourses;
    }
}
```

**Complexity:** O(V + E).

**Alternative:** DFS with 3 colors (white/gray/black) — a gray→gray edge is a cycle.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-kth-largest', 'LeetCode 215 — Kth Largest Element in an Array', 'coding', 'coding', 'medium', '["heap","quickselect"]', 'Sorting works in O of n log n, but I can do better. With a min-heap of size k, I push each number and pop when the size exceeds k; at the end the heap top is the kth largest, O of n log k time and O of k space, and it works for streams. Quickselect is O of n on average: partition around a random pivot like in quicksort, but only recurse into the side that contains the target index. Random pivots avoid the O of n squared worst case on sorted input. I''d mention both, and usually code the heap first because it''s short and hard to get wrong, then quickselect if they ask for linear time.', 'https://leetcode.com/problems/kth-largest-element-in-an-array/', 'O(n log k) heap · O(n) average quickselect', 80, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Return the `k`-th largest element of an unsorted array (k-th in sorted order, not distinct).

### Min-heap of size k
```java
class Solution {
    public int findKthLargest(int[] nums, int k) {
        PriorityQueue<Integer> heap = new PriorityQueue<>();
        for (int n : nums) {
            heap.offer(n);
            if (heap.size() > k) heap.poll();
        }
        return heap.peek();
    }
}
```

### Quickselect (average O(n))
```java
class Solution {
    private final Random rnd = new Random();

    public int findKthLargest(int[] nums, int k) {
        int target = nums.length - k, lo = 0, hi = nums.length - 1;
        while (true) {
            int p = partition(nums, lo, hi, lo + rnd.nextInt(hi - lo + 1));
            if (p == target) return nums[p];
            if (p < target) lo = p + 1; else hi = p - 1;
        }
    }

    private int partition(int[] a, int lo, int hi, int pivotIdx) {
        int pivot = a[pivotIdx];
        swap(a, pivotIdx, hi);
        int store = lo;
        for (int i = lo; i < hi; i++) if (a[i] < pivot) swap(a, i, store++);
        swap(a, store, hi);
        return store;
    }

    private void swap(int[] a, int i, int j) { int t = a[i]; a[i] = a[j]; a[j] = t; }
}
```

**Follow-up:** kth largest in a stream (703) → keep the size-k heap as state; p99 latency in monitoring → histograms/t-digest instead of exact selection.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-longest-consecutive-sequence', 'LeetCode 128 — Longest Consecutive Sequence', 'coding', 'coding', 'medium', '["hash-set","array"]', 'Sorting gives O of n log n, but the problem asks for linear time. I put all numbers into a HashSet. Then for each number, I only start counting if number minus one is not in the set, meaning it''s the start of a sequence. From there I count upward while number plus one exists. Each number is visited at most twice, once in the outer loop and once while extending a sequence, so the total is O of n. The trick is the start-of-sequence check, without it the solution becomes quadratic. I iterate over the set rather than the array to skip duplicates.', 'https://leetcode.com/problems/longest-consecutive-sequence/', 'O(n) time · O(n) space', 130, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an unsorted integer array, return the length of the longest run of consecutive integers (e.g. `[100,4,200,1,3,2]` → 4 for `1,2,3,4`). Must run in O(n).

```java
class Solution {
    public int longestConsecutive(int[] nums) {
        Set<Integer> set = new HashSet<>();
        for (int n : nums) set.add(n);
        int best = 0;
        for (int n : set) {
            if (set.contains(n - 1)) continue;          // not a sequence start
            int len = 1;
            while (set.contains(n + len)) len++;
            best = Math.max(best, len);
        }
        return best;
    }
}
```

**Follow-up:** Union-Find alternative; streaming input → union-find with interval merging.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-longest-substring', 'LeetCode 3 — Longest Substring Without Repeating Characters', 'coding', 'coding', 'medium', '["sliding-window","hash-map","string"]', 'This is a sliding window problem. I keep a left pointer and move a right pointer across the string, with a map from character to its last seen index. When the character at right was already seen inside the current window, I jump left to one past its last index, never moving left backwards. At each step the window from left to right has no repeats, so I update the max length. Each character is processed once, so it''s O of n time, and space is bounded by the alphabet size. For ASCII I can use an int array of size 128 instead of a map, which is faster.', 'https://leetcode.com/problems/longest-substring-without-repeating-characters/', 'O(n) time · O(min(n, alphabet)) space', 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given a string `s`, return the length of the longest substring that contains no repeated characters.

## Approach
Sliding window `[left, right]`; store last index of each char; on repeat, `left = max(left, last[c] + 1)`.

```java
class Solution {
    public int lengthOfLongestSubstring(String s) {
        int[] last = new int[128];
        Arrays.fill(last, -1);
        int best = 0, left = 0;
        for (int right = 0; right < s.length(); right++) {
            char c = s.charAt(right);
            if (last[c] >= left) left = last[c] + 1;
            last[c] = right;
            best = Math.max(best, right - left + 1);
        }
        return best;
    }
}
```

**Complexity:** O(n) time, O(1) space for a fixed alphabet (use `HashMap<Character,Integer>` for Unicode).

**Pattern:** variable-size sliding window — also used for "minimum window substring", "longest substring with at most K distinct characters".
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-lru-cache', 'LeetCode 146 — LRU Cache', 'coding', 'coding', 'medium', '["design","hash-map","linked-list"]', 'I need O of one get and put, so I combine a hash map from key to node with a doubly linked list ordered by recency. The head side is most recently used and the tail is least recently used, with sentinel head and tail nodes to avoid null checks. On get, if the key exists I move its node to the front and return the value. On put, if the key exists I update and move it to the front; otherwise I create a node, add it to the front and the map, and if size exceeds capacity I remove the node before the tail sentinel and delete it from the map. In real Java code I''d just extend LinkedHashMap with access order true and override removeEldestEntry, and for concurrency use Caffeine.', 'https://leetcode.com/problems/lru-cache/', 'O(1) per get/put · O(capacity) space', 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Design a cache with fixed `capacity` supporting `get(key)` (return value or −1) and `put(key, value)`; when full, evict the least recently used key. Both operations O(1).

## Approach
`HashMap<Integer, Node>` + doubly linked list with sentinels (most recent after `head`).

```java
class LRUCache {
    private static final class Node {
        int key, val; Node prev, next;
        Node(int k, int v) { key = k; val = v; }
    }
    private final int capacity;
    private final Map<Integer, Node> map = new HashMap<>();
    private final Node head = new Node(0, 0), tail = new Node(0, 0);

    public LRUCache(int capacity) {
        this.capacity = capacity;
        head.next = tail; tail.prev = head;
    }

    public int get(int key) {
        Node n = map.get(key);
        if (n == null) return -1;
        unlink(n); addFront(n);
        return n.val;
    }

    public void put(int key, int value) {
        Node n = map.get(key);
        if (n != null) { n.val = value; unlink(n); addFront(n); return; }
        n = new Node(key, value);
        map.put(key, n); addFront(n);
        if (map.size() > capacity) {
            Node lru = tail.prev;
            unlink(lru); map.remove(lru.key);
        }
    }

    private void unlink(Node n) { n.prev.next = n.next; n.next.prev = n.prev; }
    private void addFront(Node n) {
        n.next = head.next; n.prev = head;
        head.next.prev = n; head.next = n;
    }
}
```

**Complexity:** O(1) per op.

**Follow-ups:** thread-safety (lock striping, or Caffeine — uses W-TinyLFU, better hit rate than LRU); TTL expiry; LFU cache (LeetCode 460).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-merge-intervals', 'LeetCode 56 — Merge Intervals', 'coding', 'coding', 'medium', '["sorting","intervals"]', 'I sort the intervals by start time. Then I go through them keeping the last merged interval. If the current interval starts before or at the end of the last one, they overlap, so I extend the end to the max of both ends. Otherwise I start a new merged interval. Sorting dominates, so it''s O of n log n time, and the output takes O of n space. The edge cases are touching intervals, like one to three and three to five, which should merge, and an interval fully contained inside another, which the max handles.', 'https://leetcode.com/problems/merge-intervals/', 'O(n log n) time · O(n) space', 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an array of intervals `[start, end]`, merge all overlapping intervals and return the non-overlapping result.

```java
class Solution {
    public int[][] merge(int[][] intervals) {
        Arrays.sort(intervals, Comparator.comparingInt(a -> a[0]));
        List<int[]> out = new ArrayList<>();
        for (int[] cur : intervals) {
            if (out.isEmpty() || out.get(out.size() - 1)[1] < cur[0]) {
                out.add(cur);
            } else {
                int[] last = out.get(out.size() - 1);
                last[1] = Math.max(last[1], cur[1]);
            }
        }
        return out.toArray(new int[0][]);
    }
}
```

**Complexity:** O(n log n) time, O(n) output.

**Real-world link:** merging booking time slots, maintenance windows. **Follow-ups:** insert interval (57), meeting rooms II (253 — min-heap of end times).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-merge-k-sorted-lists', 'LeetCode 23 — Merge k Sorted Lists', 'coding', 'coding', 'hard', '["heap","linked-list","divide-and-conquer"]', 'I use a min-heap holding the current head of each list. I push all non-null heads, then repeatedly pop the smallest node, append it to the result, and push its next node if it exists. The heap never has more than k nodes, so each of the N total nodes costs log k, giving O of N log k. A dummy head node makes building the result list clean. An alternative is divide and conquer, merging lists in pairs like merge sort, with the same complexity and no extra heap. This is exactly the k-way merge used in external sorting and in LSM-tree compaction, which is a nice link to databases.', 'https://leetcode.com/problems/merge-k-sorted-lists/', 'O(N log k) time · O(k) space', 100, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Merge `k` sorted linked lists into one sorted list.

```java
class Solution {
    public ListNode mergeKLists(ListNode[] lists) {
        PriorityQueue<ListNode> heap = new PriorityQueue<>(Comparator.comparingInt(n -> n.val));
        for (ListNode head : lists) if (head != null) heap.offer(head);

        ListNode dummy = new ListNode(0), tail = dummy;
        while (!heap.isEmpty()) {
            ListNode node = heap.poll();
            tail.next = node;
            tail = node;
            if (node.next != null) heap.offer(node.next);
        }
        return dummy.next;
    }
}
```

**Complexity:** O(N log k), N = total nodes; heap O(k).

**Real-world:** k-way merge in external sort, merging sorted SSTables (LSM compaction), merging paginated results from shards (scatter-gather).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-number-of-islands', 'LeetCode 200 — Number of Islands', 'coding', 'coding', 'medium', '["graph","bfs","dfs","union-find"]', 'I treat the grid as a graph where land cells connect to adjacent land cells. I scan every cell, and when I find a land cell that isn''t visited, I increment the island count and flood-fill the whole island with BFS or DFS, marking cells as visited, either by changing them to water or with a visited array if I can''t mutate input. Every cell is visited a constant number of times, so it''s O of rows times columns. I prefer BFS with an explicit queue in Java because recursive DFS can overflow the stack on a large grid. Union-Find is an alternative, especially for the follow-up where land is added dynamically.', 'https://leetcode.com/problems/number-of-islands/', 'O(rows × cols) time and space', 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given a 2D grid of `''1''` (land) and `''0''` (water), count islands (groups of land connected horizontally/vertically).

```java
class Solution {
    private static final int[][] DIRS = {{1,0},{-1,0},{0,1},{0,-1}};

    public int numIslands(char[][] grid) {
        int rows = grid.length, cols = grid[0].length, count = 0;
        ArrayDeque<int[]> queue = new ArrayDeque<>();
        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] != ''1'') continue;
                count++;
                grid[r][c] = ''0'';
                queue.add(new int[]{r, c});
                while (!queue.isEmpty()) {
                    int[] cur = queue.poll();
                    for (int[] d : DIRS) {
                        int nr = cur[0] + d[0], nc = cur[1] + d[1];
                        if (nr >= 0 && nr < rows && nc >= 0 && nc < cols && grid[nr][nc] == ''1'') {
                            grid[nr][nc] = ''0'';
                            queue.add(new int[]{nr, nc});
                        }
                    }
                }
            }
        }
        return count;
    }
}
```

**Complexity:** O(R·C) time, O(min(R,C)) queue worst case for BFS.

**Follow-ups:** Number of Islands II (305) → Union-Find with path compression; max area of island (695).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-print-foobar-alternately', 'LeetCode 1115 — Print FooBar Alternately (concurrency)', 'coding', 'coding', 'medium', '["concurrency","semaphore","threads"]', 'Two threads call foo and bar, and the output must alternate foo bar n times. The cleanest solution uses two semaphores: the foo semaphore starts with one permit and bar with zero. The foo thread acquires foo, prints, then releases bar. The bar thread acquires bar, prints, then releases foo. That forces strict alternation with no busy waiting. Alternatives are a lock with two conditions or synchronized with wait and notifyAll in a while loop, to protect against spurious wakeups. It''s a small problem but shows that I understand happens-before, signaling, and why I''d use java util concurrent tools instead of hand-rolled volatile spinning.', 'https://leetcode.com/problems/print-foobar-alternately/', 'O(n) · two semaphores', 110, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Class `FooBar` has methods `foo(Runnable printFoo)` and `bar(Runnable printBar)`, each looping `n` times. Thread A calls `foo`, thread B calls `bar`. Ensure the output is `foobar` repeated `n` times.

```java
class FooBar {
    private final int n;
    private final Semaphore fooTurn = new Semaphore(1);
    private final Semaphore barTurn = new Semaphore(0);

    public FooBar(int n) { this.n = n; }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            fooTurn.acquire();
            printFoo.run();
            barTurn.release();
        }
    }

    public void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            barTurn.acquire();
            printBar.run();
            fooTurn.release();
        }
    }
}
```

## Alternative: wait/notify
```java
private boolean fooTurn = true;
public synchronized void foo(Runnable p) throws InterruptedException {
    for (int i = 0; i < n; i++) {
        while (!fooTurn) wait();         // while, not if: spurious wakeups
        p.run(); fooTurn = false; notifyAll();
    }
}
```

**Related:** Print in Order (1114 — `CountDownLatch`), H2O (1117), Dining Philosophers (1226).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-product-except-self', 'LeetCode 238 — Product of Array Except Self', 'coding', 'coding', 'medium', '["prefix-sum","array"]', 'Division is not allowed, and it would break with zeros anyway. The idea is prefix and suffix products: the answer at i is the product of everything to the left times everything to the right. I do one pass left to right writing the running prefix product into the output array, then a second pass right to left, keeping a running suffix product in a single variable and multiplying it in. That''s O of n time and O of one extra space besides the output. It''s the same prefix technique used for prefix sums and range queries.', 'https://leetcode.com/problems/product-of-array-except-self/', 'O(n) time · O(1) extra space', 140, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Return an array where `answer[i]` equals the product of all elements except `nums[i]`, in O(n) without division.

```java
class Solution {
    public int[] productExceptSelf(int[] nums) {
        int n = nums.length;
        int[] ans = new int[n];
        ans[0] = 1;
        for (int i = 1; i < n; i++) ans[i] = ans[i - 1] * nums[i - 1];   // prefix
        int suffix = 1;
        for (int i = n - 1; i >= 0; i--) {
            ans[i] *= suffix;                                            // × suffix
            suffix *= nums[i];
        }
        return ans;
    }
}
```

**Pattern:** prefix/suffix accumulation — also Trapping Rain Water (42), Range Sum Query (303), Subarray Sum Equals K (560, prefix sums + hash map).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-search-rotated-sorted-array', 'LeetCode 33 — Search in Rotated Sorted Array', 'coding', 'coding', 'medium', '["binary-search","array"]', 'The array was sorted and then rotated, so at any midpoint at least one half is still sorted. I run binary search: compare the middle with the left end. If the left half is sorted and the target lies within its range, I search left, otherwise right. If instead the right half is sorted, I check whether the target lies in that range and move accordingly. Each step discards half, so it''s O of log n. The edge cases are equal elements at boundaries, which is why I use less-than-or-equal when checking whether the left half is sorted, and computing mid as left plus right minus left over two to avoid overflow.', 'https://leetcode.com/problems/search-in-rotated-sorted-array/', 'O(log n) time · O(1) space', 120, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
A sorted array of distinct integers has been rotated at an unknown pivot. Return the index of `target`, or `-1`, in O(log n).

```java
class Solution {
    public int search(int[] nums, int target) {
        int lo = 0, hi = nums.length - 1;
        while (lo <= hi) {
            int mid = lo + (hi - lo) / 2;
            if (nums[mid] == target) return mid;
            if (nums[lo] <= nums[mid]) {                       // left half sorted
                if (nums[lo] <= target && target < nums[mid]) hi = mid - 1;
                else lo = mid + 1;
            } else {                                           // right half sorted
                if (nums[mid] < target && target <= nums[hi]) lo = mid + 1;
                else hi = mid - 1;
            }
        }
        return -1;
    }
}
```

**Binary search template tips:** `lo + (hi - lo) / 2`; decide inclusive/exclusive bounds once; related: Find Minimum in Rotated Sorted Array (153), search on answer space (Koko Eating Bananas 875).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-sliding-window-maximum', 'LeetCode 239 — Sliding Window Maximum', 'coding', 'coding', 'hard', '["sliding-window","monotonic-deque","deque"]', 'A heap gives O of n log k, but the optimal solution uses a monotonic deque of indices whose values are decreasing from front to back. For each new element, I pop from the back every index whose value is smaller or equal, because those can never be the maximum while the new element is in the window. I push the new index, and pop from the front if that index has slid out of the window. The front is always the maximum of the current window, so once the first window is full I record it. Each index is pushed and popped at most once, giving O of n. This monotonic queue idea is also used in rate-limiting style sliding window computations and stock span problems.', 'https://leetcode.com/problems/sliding-window-maximum/', 'O(n) time · O(k) space', 170, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an array and window size `k`, return the maximum of each window as it slides from left to right.

```java
class Solution {
    public int[] maxSlidingWindow(int[] nums, int k) {
        int n = nums.length;
        int[] result = new int[n - k + 1];
        ArrayDeque<Integer> dq = new ArrayDeque<>();      // indices, values decreasing
        for (int i = 0; i < n; i++) {
            while (!dq.isEmpty() && dq.peekFirst() <= i - k) dq.pollFirst();   // out of window
            while (!dq.isEmpty() && nums[dq.peekLast()] <= nums[i]) dq.pollLast(); // useless smaller ones
            dq.offerLast(i);
            if (i >= k - 1) result[i - k + 1] = nums[dq.peekFirst()];
        }
        return result;
    }
}
```

**Pattern:** monotonic stack/deque — Daily Temperatures (739), Next Greater Element (496), Largest Rectangle in Histogram (84).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-top-k-frequent', 'LeetCode 347 — Top K Frequent Elements', 'coding', 'coding', 'medium', '["heap","hash-map","bucket-sort"]', 'First I count frequencies with a hash map. Then there are two options. A min-heap of size k ordered by frequency: for each entry I push it and pop when the heap grows beyond k, so the heap keeps the k most frequent, O of n log k. Or bucket sort: frequencies are at most n, so I make an array of lists indexed by frequency, and walk it from the highest bucket down collecting k elements, which is O of n. In an interview I''d mention both and implement the heap since it also generalizes to streaming data. For a huge stream at scale, like trending hashtags, I''d use an approximate structure such as Count-Min Sketch with a heap.', 'https://leetcode.com/problems/top-k-frequent-elements/', 'O(n log k) with heap · O(n) with buckets', 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an integer array `nums` and `k`, return the `k` most frequent elements (any order).

```java
class Solution {
    public int[] topKFrequent(int[] nums, int k) {
        Map<Integer, Integer> freq = new HashMap<>();
        for (int n : nums) freq.merge(n, 1, Integer::sum);

        PriorityQueue<Map.Entry<Integer, Integer>> heap =
            new PriorityQueue<>(Map.Entry.comparingByValue());   // min-heap by count
        for (var e : freq.entrySet()) {
            heap.offer(e);
            if (heap.size() > k) heap.poll();
        }
        int[] res = new int[k];
        for (int i = k - 1; i >= 0; i--) res[i] = heap.poll().getKey();
        return res;
    }
}
```

### Bucket sort variant — O(n)
```java
List<Integer>[] buckets = new List[nums.length + 1];
freq.forEach((num, c) -> {
    if (buckets[c] == null) buckets[c] = new ArrayList<>();
    buckets[c].add(num);
});
// iterate buckets from high to low until k collected
```

**System-design tie-in:** "top K trending" at scale → Count-Min Sketch + heap per time window, merged in a stream processor.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-two-sum', 'LeetCode 1 — Two Sum', 'coding', 'coding', 'easy', '["hash-map","array"]', 'Brute force checks every pair, which is O of n squared. Better: walk the array once with a hash map from value to index. For each number, compute the complement, target minus the number. If the complement is already in the map, I''ve found the pair and return both indices. Otherwise I put the current number and index into the map. That''s one pass, O of n time and O of n space. I insert after checking so I don''t use the same element twice. If the array were sorted, I''d use two pointers instead for O of one extra space.', 'https://leetcode.com/problems/two-sum/', 'O(n) time · O(n) space', 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given an integer array `nums` and an integer `target`, return the indices of the two numbers that add up to `target`. Exactly one solution exists; an element can''t be used twice.

## Approach
One pass with `HashMap<value, index>`: for each `x`, look up `target - x` before inserting `x`.

```java
class Solution {
    public int[] twoSum(int[] nums, int target) {
        Map<Integer, Integer> seen = new HashMap<>();
        for (int i = 0; i < nums.length; i++) {
            Integer j = seen.get(target - nums[i]);
            if (j != null) return new int[]{j, i};
            seen.put(nums[i], i);
        }
        throw new IllegalArgumentException("no solution");
    }
}
```

**Complexity:** O(n) time, O(n) space.

**Follow-ups:** sorted input → two pointers O(1) space; return all unique pairs (3Sum style) → sort + skip duplicates; stream of numbers → keep the map as state.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-valid-parentheses', 'LeetCode 20 — Valid Parentheses', 'coding', 'coding', 'easy', '["stack","string"]', 'I use a stack. For each opening bracket, I push the closing bracket I expect. For each closing bracket, the stack must not be empty and its top must equal this character, otherwise the string is invalid. At the end the stack must be empty. Pushing the expected closer avoids a separate mapping lookup. In Java I use ArrayDeque rather than the legacy Stack class, which is synchronized and extends Vector. It''s O of n time and space, and an early exit when the length is odd is a small optimization.', 'https://leetcode.com/problems/valid-parentheses/', 'O(n) time · O(n) space', 5, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Given a string containing only `()[]{}`, decide if brackets are closed in the correct order and type.

```java
class Solution {
    public boolean isValid(String s) {
        if ((s.length() & 1) == 1) return false;
        Deque<Character> stack = new ArrayDeque<>();
        for (char c : s.toCharArray()) {
            switch (c) {
                case ''('' -> stack.push('')'');
                case ''['' -> stack.push('']'');
                case ''{'' -> stack.push(''}'');
                default -> {
                    if (stack.isEmpty() || stack.pop() != c) return false;
                }
            }
        }
        return stack.isEmpty();
    }
}
```

**Java note:** prefer `ArrayDeque` over `java.util.Stack` (synchronized, legacy `Vector`).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('lc-validate-bst', 'LeetCode 98 — Validate Binary Search Tree', 'coding', 'coding', 'medium', '["tree","dfs","recursion"]', 'The common mistake is only comparing each node with its direct children; a node deep in the left subtree must still be smaller than every ancestor where we went left. So I pass down a valid range: each node must be strictly between a lower and an upper bound. Going left, the upper bound becomes the current value; going right, the lower bound becomes the current value. I use long or nullable bounds so values equal to Integer min or max work. That''s O of n time and O of h stack for the recursion. An alternative is an in-order traversal, which must produce strictly increasing values.', 'https://leetcode.com/problems/validate-binary-search-tree/', 'O(n) time · O(h) space', 160, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Problem
Determine whether a binary tree is a valid BST: left subtree < node < right subtree, recursively, strictly.

```java
class Solution {
    public boolean isValidBST(TreeNode root) {
        return valid(root, Long.MIN_VALUE, Long.MAX_VALUE);
    }

    private boolean valid(TreeNode node, long low, long high) {
        if (node == null) return true;
        if (node.val <= low || node.val >= high) return false;
        return valid(node.left, low, node.val) && valid(node.right, node.val, high);
    }
}
```

**Alternative:** iterative in-order traversal tracking the previous value (must strictly increase). **Deep trees:** iterative version avoids `StackOverflowError`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-2pc-vs-saga', 'Distributed transactions — why not two-phase commit (2PC), and what do you use instead?', 'microservices', 'concept', 'medium', '["2pc","xa","saga","distributed-transactions"]', 'Two-phase commit has a coordinator ask every participant to prepare, which means locking resources and promising to commit, and then tells them all to commit or abort. It gives atomicity, but it''s a blocking protocol: participants hold locks for the whole round trip, throughput drops, and if the coordinator dies after prepare, participants stay blocked until it recovers. Many modern components, like Kafka, most NoSQL stores and third-party APIs, don''t support XA at all, and it couples services'' availability together. So in microservices I use sagas: a sequence of local transactions with compensating actions, plus the outbox for reliable messaging and idempotent steps. Other tools are reservations with try-confirm-cancel, which looks like 2PC at the business level with timeouts, and simply redesigning boundaries so the data that must change atomically lives in one service.', NULL, NULL, 130, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | 2PC / XA | Saga | TCC (Try-Confirm-Cancel) |
|---|---|---|---|
| Atomicity | yes (all or nothing) | eventual, via compensations | business-level reservation |
| Isolation | locks held during protocol | none (intermediate states visible) | reserved state |
| Availability | blocked if coordinator fails | high | high (timeouts release) |
| Latency | high | low per step | medium |
| Support | RDBMS, JMS; not Kafka/HTTP APIs | any | needs Try/Confirm/Cancel APIs |

## When 2PC is still OK
Two XA resources in one service on a reliable network (e.g. DB + JMS in a legacy app server), low throughput.

## Better first move
Redesign so the atomic unit lives in **one** service — the cheapest distributed transaction is the one you don''t need.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-consistency-models', 'Strong vs eventual consistency — how do you ensure data consistency across microservices?', 'microservices', 'concept', 'hard', '["consistency","cap","eventual-consistency"]', 'Inside one service and one database I get strong consistency with ACID transactions, and I keep invariants that must never break inside one aggregate and one transaction. Across services there''s no shared transaction, so I accept eventual consistency and make it safe: changes are published reliably with the outbox, consumers are idempotent and handle out-of-order events using versions or timestamps, and multi-step business processes use sagas with compensation. The user experience has to reflect it, for example showing an order as pending until payment confirms. Where the business truly needs strong guarantees, like not overselling the last item or double-spending, I keep that decision in a single owner service, use conditional updates or reservations, or route the check synchronously to the owner. And I run reconciliation jobs to detect and repair drift, because eventually consistent systems need a safety net.', NULL, NULL, 120, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Toolkit

| Need | Technique |
|---|---|
| Invariant must always hold | keep it in **one aggregate / one service / one tx** |
| Propagate changes reliably | transactional outbox + CDC |
| Duplicates & retries | idempotent consumers (event id, upserts) |
| Out-of-order events | version numbers, `updated_at` comparisons, per-key partitioning |
| Multi-service business process | saga (orchestration) + compensations |
| Concurrency on shared resource | reservations, conditional updates, optimistic locking |
| Drift detection | reconciliation jobs, audits, dashboards |
| UX | explicit states: `PENDING → CONFIRMED`, "processing" screens |

## Consistency spectrum
Linearizable → sequential → causal → read-your-writes → monotonic reads → eventual. Mention that many UIs only need **read-your-writes** (route the user''s reads to the primary or wait for a projection version).

**CAP/PACELC in one line:** during a network partition choose availability or consistency; otherwise trade latency vs consistency.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-distributed-locks', 'How do you implement a distributed lock, and why are Redis locks risky without fencing tokens?', 'microservices', 'concept', 'hard', '["distributed-lock","redis","fencing-token","zookeeper"]', 'The simple version is Redis SET with NX and an expiry, plus a unique value so only the owner can release it with a compare-and-delete Lua script. The danger is that a lock with a timeout isn''t safe on its own: if the holder pauses, for a long GC or a network stall, the lock expires, another process acquires it, and now two processes think they own it. The fix is fencing tokens: the lock service hands out a monotonically increasing number with each lock, and the protected resource, like the database, rejects writes with an older token. Redis Redlock improves availability but still doesn''t give fencing, so for correctness-critical cases I prefer ZooKeeper or etcd, or better, avoid the distributed lock entirely by using the database: a unique constraint, a conditional update, or SELECT FOR UPDATE SKIP LOCKED.', NULL, NULL, 140, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```text
SET lock:order:42 <uuid> NX PX 30000          # acquire with TTL
-- release only if we still own it
if redis.call("GET", KEYS[1]) == ARGV[1] then return redis.call("DEL", KEYS[1]) else return 0 end
```

## Why TTL locks break

```mermaid
sequenceDiagram
  participant C1 as Client 1
  participant L as Lock (TTL 30s)
  participant C2 as Client 2
  participant DB as Storage
  C1->>L: acquire (token 33)
  Note over C1: GC pause 40s…
  L-->>L: TTL expires
  C2->>L: acquire (token 34)
  C2->>DB: write (token 34) ✓
  C1->>DB: write (token 33) ✗ rejected by fencing
```

| Option | Use when |
|---|---|
| DB constraint / conditional `UPDATE` | the protected resource is the DB — usually best |
| `SELECT … FOR UPDATE SKIP LOCKED` | job queues in DB |
| Redis `SET NX PX` (Redisson) | efficiency locks (avoid duplicate work), not correctness |
| ZooKeeper / etcd (+ fencing) | correctness-critical coordination, leader election |
| ShedLock | scheduled jobs across replicas |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-kafka-delivery-semantics', 'Explain Kafka delivery semantics, consumer groups and how you avoid duplicate processing.', 'messaging', 'concept', 'hard', '["kafka","messaging","idempotency"]', 'A topic is split into partitions; ordering is guaranteed only within a partition, so I choose the key, like order id, to keep related events ordered. In a consumer group each partition is assigned to one consumer, so parallelism is bounded by the partition count. Delivery is at least once by default: if a consumer processes a message and crashes before committing the offset, it gets reprocessed. At most once happens if you commit before processing. Exactly once exists within Kafka using idempotent producers and transactions for read-process-write between topics, but once you touch an external database it''s back to at least once, so consumers must be idempotent, using a processed-events table or upserts. On the producer I set acks all, idempotence enabled, and handle poison messages with a retry topic and a dead letter topic so one bad message doesn''t block the partition.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Core concepts
- **Partition** = unit of ordering and parallelism. Key → partition (murmur2 hash).
- **Consumer group**: each partition → exactly one consumer in the group. Consumers > partitions → idle.
- **Offsets** committed per partition; rebalancing on join/leave (cooperative sticky assignor reduces stop-the-world).

## Semantics

| Mode | How | Risk |
|---|---|---|
| At most once | commit before processing | data loss |
| **At least once** (default practice) | process then commit | duplicates → idempotent consumer |
| Exactly once (Kafka→Kafka) | `enable.idempotence=true` + transactions + `read_committed` | only inside Kafka |

## Producer settings
```properties
acks=all
enable.idempotence=true
max.in.flight.requests.per.connection=5
min.insync.replicas=2   # topic/broker, with replication.factor=3
```

## Consumer practices
- Idempotency: `INSERT … ON CONFLICT DO NOTHING` on event id, or natural upserts.
- Poison pills: Spring Kafka `DefaultErrorHandler` + `DeadLetterPublishingRecoverer`, non-blocking retry topics.
- Lag monitoring (Burrow / consumer lag metrics), scale by partitions.
- Long processing → tune `max.poll.interval.ms` / `max.poll.records` to avoid rebalance loops.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-observability', 'How do you make a distributed system observable? Logs, metrics, traces in practice.', 'observability-security', 'concept', 'medium', '["observability","opentelemetry","sre"]', 'I use the three signals together. Metrics for alerting and dashboards, especially the RED metrics, rate, errors and duration percentiles per endpoint, plus saturation like pool usage and consumer lag, exposed with Micrometer to Prometheus. Distributed traces with OpenTelemetry, propagating the trace context over HTTP and Kafka headers, so I can see where latency comes from across services. Structured JSON logs that include the trace id, so I can jump from a trace to its logs. Alerts are based on SLOs and error budgets, burn-rate alerts on user-facing symptoms, not on CPU, to avoid alert fatigue. Every alert links to a runbook. And I watch cardinality: user ids in metric labels will blow up Prometheus.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Signal | Tooling | Use |
|---|---|---|
| Metrics | Micrometer → Prometheus/Grafana | RED/USE dashboards, SLO alerts |
| Traces | OpenTelemetry (agent or Micrometer Tracing) → Tempo/Jaeger | cross-service latency, dependencies |
| Logs | JSON (Logback encoder) → Loki/ELK | details, with `traceId`/`spanId` in MDC |
| Profiles | JFR / Pyroscope | CPU & allocation hot spots |

## SLO-based alerting
- SLI: % requests < 300 ms and non-5xx. SLO: 99.9 % / 30 days → error budget 43 min.
- Multi-window burn-rate alerts (e.g. 14.4× over 1h & 5m) → page; slow burns → ticket.

## Practices
- Propagate context through async boundaries (Kafka headers, `@Async` executors, virtual threads).
- Avoid high-cardinality labels (user id, raw URL) in metrics → use exemplars to link to traces.
- Spring Boot 3: `management.tracing.sampling.probability`, `/actuator/prometheus`, `@Observed`.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-outbox-pattern', 'What problem does the Transactional Outbox pattern solve, and how do you implement it?', 'microservices', 'concept', 'medium', '["outbox","kafka","consistency","cdc"]', 'It solves the dual-write problem: a service needs to update its database and publish an event, and if I do both separately, one can succeed while the other fails, so other services miss the event or see an event for a change that was rolled back. With the outbox, I write the business change and an outbox row in the same local transaction. A separate relay then publishes outbox rows to Kafka, either a poller, or better, change data capture with Debezium reading the database log. Delivery is at least once, so consumers must be idempotent, for example by storing processed event ids. I also keep events ordered per aggregate by using the aggregate id as the Kafka partition key, and clean up old outbox rows.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## The dual-write problem
```java
orderRepo.save(order);          // commits
kafka.send("orders", event);    // fails → nobody knows the order exists
```

## Outbox

```sql
CREATE TABLE outbox (
  id UUID PRIMARY KEY,
  aggregate_type TEXT, aggregate_id TEXT,
  type TEXT, payload JSONB,
  created_at TIMESTAMPTZ DEFAULT now()
);
```

```java
@Transactional
public void place(Order o) {
    orders.save(o);
    outbox.save(OutboxEvent.of("Order", o.id(), "OrderPlaced", toJson(o)));  // same tx
}
```

| Relay option | Pros | Cons |
|---|---|---|
| Polling publisher (`SELECT … FOR UPDATE SKIP LOCKED`) | simple | latency, DB load |
| **CDC (Debezium outbox event router)** | low latency, no polling | infra (Kafka Connect) |

## Consumer side (Inbox / idempotent consumer)
- `processed_events(event_id PK)` inserted in the same tx as the side effect → duplicates ignored.
- Partition key = aggregate id → per-aggregate ordering.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-resilience-patterns', 'How do you keep a microservice resilient when a downstream dependency is slow or failing?', 'resilience', 'concept', 'medium', '["resilience4j","circuit-breaker","timeouts"]', 'The first rule is timeouts on every remote call, both connect and read, because a slow dependency is worse than a dead one: it ties up threads and cascades. Then retries, but only for idempotent operations, with exponential backoff and jitter and a small max, plus a retry budget so we don''t amplify an outage. A circuit breaker opens after a failure rate threshold and fails fast, then lets a few test calls through in half-open state. Bulkheads, separate thread pools or semaphores per dependency, contain the damage. And fallbacks: cached data, default values, or graceful degradation of that feature. In Spring I use Resilience4j for this, and I monitor breaker state and latency percentiles, and test it with fault injection or chaos experiments.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Pattern | Purpose | Typical config |
|---|---|---|
| **Timeout** | bound waiting | connect 1s, read = p99 of dependency × ~1.5 |
| **Retry** | transient failures | 2–3 attempts, exp. backoff + jitter, idempotent only |
| **Circuit breaker** | fail fast, give downstream room | 50% failure over 20 calls → open 30s |
| **Bulkhead** | isolate resources | semaphore / pool per dependency |
| **Rate limiter** | protect downstream | per-client quotas |
| **Fallback** | degrade gracefully | cache, default, queue for later |

```java
@CircuitBreaker(name = "pricing", fallbackMethod = "cachedPrice")
@Retry(name = "pricing")
@TimeLimiter(name = "pricing")
public CompletableFuture<Price> price(String sku) { ... }

private CompletableFuture<Price> cachedPrice(String sku, Throwable t) {
    return CompletableFuture.completedFuture(priceCache.getOrDefault(sku, Price.unavailable()));
}
```

**Retry storm math:** 3 layers × 3 retries = 27× load on the failing service → retry at one layer only, use retry budgets.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-saga-pattern', 'Orchestration vs choreography sagas — how do you choose?', 'microservices', 'concept', 'hard', '["saga","distributed-transactions"]', 'A saga is a sequence of local transactions with compensating actions instead of a distributed two-phase commit. In choreography, each service listens to events and reacts, so there''s no central coordinator, which is loosely coupled and works well for simple flows with few steps. But as the flow grows it becomes hard to see and debug, with cyclic event dependencies. In orchestration, a central orchestrator, often a state machine or a workflow engine like Temporal or Camunda, tells each service what to do and handles timeouts and compensations. I use orchestration for core, multi-step business flows like checkout or onboarding where visibility matters, and choreography for side effects like notifications or analytics. Either way, steps must be idempotent and compensations must be designed up front, including semantic ones like issuing a refund rather than deleting a record.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Choreography | Orchestration |
|---|---|---|
| Control | distributed, event-driven | central orchestrator |
| Coupling | services know events | orchestrator knows services |
| Visibility | low (need tracing) | high (state per instance) |
| Complexity growth | explodes with steps | linear |
| Tools | Kafka events | Temporal, Camunda, AWS Step Functions, custom state machine |

## Design rules
- Every step **idempotent**; every forward step has a **compensation** (semantic undo: refund, release, cancel).
- Pivot transaction: after it, only forward recovery (retry until success).
- Timeouts per step; saga state persisted.
- Isolation is lacking → countermeasures: semantic locks (`PENDING` status), commutative updates, re-reading values.

```java
// Temporal-style orchestration (sketch)
public void checkout(Order o) {
    var saga = new Saga(new Saga.Options.Builder().build());
    try {
        inventory.reserve(o);    saga.addCompensation(inventory::release, o);
        payment.authorize(o);    saga.addCompensation(payment::voidAuth, o);
        orders.confirm(o);
    } catch (ActivityFailure e) {
        saga.compensate();
        throw e;
    }
}
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-scaling-tradeoffs', 'How do you scale a microservice system? Discuss the trade-offs.', 'microservices', 'concept', 'medium', '["scaling","stateless","partitioning","trade-offs"]', 'First I find the actual bottleneck with metrics, because scaling the wrong tier just moves the problem. Stateless services scale horizontally behind a load balancer with autoscaling, so I keep session and state out of the instances, in Redis or the database. Then the data tier, which is usually the real limit: caching, read replicas, connection pooling, and eventually partitioning or sharding by a key. Asynchronous processing with queues smooths spikes and lets workers scale on queue depth. Each step has trade-offs: caches and replicas bring staleness, sharding makes cross-shard queries and transactions hard, async adds eventual consistency and operational complexity, and more instances mean more connections hitting the database. I also consider cost and vertical scaling, which is underrated: a bigger database instance is often cheaper than a sharding project.', NULL, NULL, 150, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Scaling levers & trade-offs

| Lever | Gain | Trade-off |
|---|---|---|
| Horizontal scale of stateless services | linear-ish throughput | needs externalized state; more DB connections |
| Vertical scale | zero code change | ceiling, cost, single point |
| Caching (CDN, Redis, local) | huge read offload | staleness, invalidation |
| Read replicas | read scaling | replication lag |
| Queues / async workers | absorb spikes, decouple | eventual consistency, ops |
| Partitioning / sharding | write scaling | cross-shard queries, rebalancing |
| CQRS read models | fast queries | duplication, lag |
| Bulkheads / rate limits | protect under overload | rejected requests |

## Scale cube
- **X-axis**: clone instances.
- **Y-axis**: split by function (services).
- **Z-axis**: split by data (shards, tenants, regions).

**Senior signal:** quote numbers (RPS per pod, p99 budget, DB connections × replicas) and load-test before and after.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('ms-service-boundaries', 'How do you decide service boundaries? When is a monolith the better choice?', 'microservices', 'concept', 'medium', '["ddd","architecture","modular-monolith"]', 'I draw boundaries around business capabilities and bounded contexts from domain-driven design, where a team can own the data and change it independently. Signals of a good boundary: high cohesion inside, few synchronous calls across, and its own database. Signs of a bad split are chatty calls, shared databases, and features that always need coordinated deploys across services, which is a distributed monolith. For a new product or a small team I''d start with a modular monolith: clear modules with enforced boundaries, for example with Spring Modulith or ArchUnit, one deployable, simple transactions. Then extract a service when there''s a real reason: independent scaling, a different release cadence, team autonomy, or fault isolation. Microservices trade code complexity for operational complexity, so the organization needs the platform maturity to support them.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Heuristics for boundaries
- Bounded contexts (ubiquitous language changes → boundary), business capabilities.
- **Data ownership**: one service owns writes; others get events / read models.
- Conway''s law: align with team structure (team topologies).
- Minimize synchronous chains; prefer async events across contexts.

## Distributed monolith smells
Shared DB schema · lock-step deployments · long synchronous call chains · shared domain libraries with business logic.

## Modular monolith first

| Modular monolith | Microservices |
|---|---|
| one deploy, local transactions | independent deploy/scale |
| cheap refactoring across modules | strong isolation, polyglot |
| needs discipline (ArchUnit, Spring Modulith) | needs platform: CI/CD, observability, service mesh, on-call |

**Strangler fig** to migrate: route traffic via gateway, extract one capability at a time, sync data with CDC until cut-over.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('msg-cdc-debezium', 'What is Change Data Capture (CDC)? How does Debezium work and what are its pitfalls?', 'messaging', 'concept', 'hard', '["cdc","debezium","kafka-connect","outbox"]', 'Change data capture streams every committed insert, update and delete from a database as events, by reading the database''s transaction log, the Postgres WAL or MySQL binlog, rather than polling tables. Debezium is a set of Kafka Connect source connectors that do this: they take an initial snapshot, then tail the log and publish change events with before and after images to Kafka topics, tracking their position so they resume after restarts. Uses: the outbox pattern without polling, feeding search indexes, caches and data warehouses, and migrating from a monolith. Pitfalls: you couple consumers to your table schema unless you use the outbox event router, schema changes need care, replication slots can fill the disk if the connector is down, delivery is at least once so consumers must be idempotent, and ordering is only guaranteed per key.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart LR
  APP[Service] -->|tx: business row + outbox row| PG[(Postgres)]
  PG -->|WAL / logical replication slot| DBZ[Debezium connector · Kafka Connect]
  DBZ --> K[[Kafka topics]]
  K --> ES[Search indexer] & CACHE[Cache updater] & DWH[Data warehouse] & SVC[Other services]
```

## Change event (simplified)
```json
{ "op": "u", "before": {"id": 42, "status": "PENDING"}, "after": {"id": 42, "status": "PAID"},
  "source": {"lsn": 2370384, "table": "orders"}, "ts_ms": 1765600000000 }
```

## Pitfalls & mitigations
| Pitfall | Mitigation |
|---|---|
| Leaking internal schema to consumers | Outbox + `EventRouter` SMT → publish domain events, not rows |
| Replication slot growth when connector is down (Postgres) | monitor slot lag; heartbeat; alert |
| Duplicates after restart | idempotent consumers (event id / LSN) |
| Big initial snapshot | incremental snapshots |
| Schema evolution | Avro/Protobuf + schema registry |
| Deletes | tombstones for compacted topics |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('msg-event-sourcing-cqrs', 'Event Sourcing and CQRS — what are they, and when are they worth the complexity?', 'messaging', 'concept', 'hard', '["event-sourcing","cqrs","read-models"]', 'CQRS separates the write model, which enforces business rules, from one or more read models optimized for queries, like a denormalized table or a search index updated from events. Event sourcing goes further: instead of storing current state, you store the sequence of events, like AccountOpened, MoneyDeposited, and rebuild state by replaying them, often with snapshots for speed. You get a full audit log, temporal queries, and the ability to build new read models from history. The costs are real: eventual consistency between write and read sides, event schema versioning forever, harder queries, and a learning curve. I''d use CQRS alone quite often, for example for reporting across services. Full event sourcing I''d reserve for domains where history is the business, like ledgers, payments or compliance-heavy workflows.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart LR
  CMD[Command: Withdraw] --> AGG[Account aggregate]
  AGG -->|append| ES[(Event store)]
  ES -->|MoneyWithdrawn| PROJ[Projections]
  PROJ --> RM1[(Balance view)]
  PROJ --> RM2[(Statement / search index)]
  Q[Queries] --> RM1 & RM2
```

| | CQRS only | CQRS + Event Sourcing |
|---|---|---|
| Source of truth | current-state tables | event log |
| Audit/history | extra work | built in |
| Rebuild read models | from DB/CDC | replay events |
| Complexity | moderate | high (versioning, snapshots, upcasters) |
| Good fit | reporting, cross-service views, heavy reads | ledgers, payments, compliance, collaborative domains |

## Pitfalls
- Read-your-own-writes: return the new state from the command or wait for projection version.
- Event versioning: never edit past events; upcast old versions.
- Don''t use the event store as a message bus for other services; publish integration events separately.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('msg-in-memory-events', 'In-memory events (Spring ApplicationEvent) vs a message broker — when is each appropriate?', 'messaging', 'concept', 'medium', '["spring-events","transactional-event-listener","modular-monolith"]', 'Spring application events are in-process: publishing calls the listeners in the same JVM, synchronously by default, or asynchronously with Async. They''re great for decoupling modules inside one service or a modular monolith, like sending a welcome email after registration without the user module knowing about the email module. The key detail is TransactionalEventListener with phase after commit, so listeners only run if the transaction actually committed. But in-memory events are lost if the process crashes after commit and before the listener runs, and other services can''t see them. When I need durability, cross-service delivery or replay, I persist the event, either with Spring Modulith''s event publication registry or an outbox table, and then forward it to Kafka or RabbitMQ.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | In-memory (Spring events) | Broker (Kafka/RabbitMQ) |
|---|---|---|
| Scope | same JVM | across services |
| Durability | lost on crash | persisted |
| Latency | µs | ms |
| Ops cost | none | cluster to run |
| Replay | no | Kafka: yes |
| Good for | module decoupling, side effects inside a service | integration between services |

```java
@Transactional
public void register(SignUp cmd) {
    var user = users.save(User.from(cmd));
    events.publishEvent(new UserRegistered(user.id(), user.email()));
}

@Component
class WelcomeEmail {
    @Async
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)   // only if the tx committed
    void on(UserRegistered e) { mailer.sendWelcome(e.email()); }
}
```

**Make it durable:** Spring Modulith `@ApplicationModuleListener` + event publication registry (stores incomplete publications, resubmits on restart) or an outbox → externalize to Kafka.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('msg-rabbitmq-internals', 'Explain RabbitMQ exchanges, acknowledgements, prefetch and dead-letter exchanges.', 'messaging', 'concept', 'medium', '["rabbitmq","amqp","dlq"]', 'Producers never write to queues directly; they publish to an exchange with a routing key. A direct exchange routes on exact key, topic on patterns like order dot star, fanout to all bound queues, and headers on message headers. Consumers should use manual acknowledgements: ack after successful processing, nack or reject on failure. Unacked messages are redelivered if the consumer dies, so processing must be idempotent. Prefetch, the basic QoS setting, limits how many unacked messages a consumer holds, which balances load across consumers and protects memory. Messages that are rejected without requeue, expire by TTL, or overflow a queue go to a dead-letter exchange, which I use for retries with delay and for parking poison messages. For durability: durable quorum queues, persistent messages and publisher confirms.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart LR
  P[Producer] -->|routing key order.created| X{{topic exchange}}
  X -->|order.*| Q1[(order-service queue)]
  X -->|#| Q2[(audit queue)]
  Q1 --> C[Consumer · manual ack · prefetch 20]
  Q1 -. reject / TTL / overflow .-> DLX{{dead-letter exchange}} --> DLQ[(order.dlq)]
```

| Concept | Guidance |
|---|---|
| Acks | manual ack after processing; `requeue=false` on permanent errors |
| Prefetch (`basic.qos`) | 10–50 typical; 1 for long, uneven jobs |
| Durability | quorum queues + persistent messages + **publisher confirms** |
| Retry | DLX + TTL "wait queue" → back to main queue (exponential delays) |
| Poison message | max retries via `x-death` header → parking lot queue |
| Ordering | single active consumer if strict ordering matters |

```java
@RabbitListener(queues = "order.created", ackMode = "MANUAL")
void onMessage(OrderCreated evt, Channel ch, @Header(AmqpHeaders.DELIVERY_TAG) long tag) throws IOException {
    try { handler.handle(evt); ch.basicAck(tag, false); }
    catch (PermanentFailure e) { ch.basicReject(tag, false); }      // → DLX
}
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('msg-rabbitmq-vs-kafka', 'RabbitMQ vs Kafka — how do they differ and when would you choose each?', 'messaging', 'concept', 'medium', '["rabbitmq","kafka","amqp","messaging"]', 'RabbitMQ is a message broker with smart routing: producers publish to exchanges, which route to queues by binding rules, and once a consumer acknowledges a message it''s gone. It''s great for task queues, request-reply, per-message routing, priorities, and delayed or dead-lettered messages, with low latency at moderate throughput. Kafka is a distributed append-only log: messages are retained for a configured time regardless of consumption, consumers track their own offsets, and ordering is per partition. That makes it ideal for event streaming, very high throughput, replaying history, event sourcing and feeding many independent consumers like analytics or search indexing. My rule: if I need a work queue with flexible routing, RabbitMQ; if events are a shared source of truth that many teams consume and replay, Kafka.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | RabbitMQ | Kafka |
|---|---|---|
| Model | broker: exchanges → queues | distributed commit log: topics → partitions |
| Message after consume | removed (acked) | retained (time/size), re-readable |
| Consumer state | broker tracks acks | consumer tracks offsets |
| Ordering | per queue (with 1 consumer) | per partition (by key) |
| Routing | direct, topic, fanout, headers exchanges | by key → partition; consumers filter |
| Throughput | 10k–100k msg/s per node | millions msg/s (batching, sequential IO) |
| Replay | no (streams plugin: yes) | yes, reset offsets |
| Extras | priorities, TTL, DLX, delayed msgs, RPC | compaction, Kafka Streams, Connect, exactly-once (Kafka-to-Kafka) |
| Typical use | job queues, commands, RPC, routing | event streaming, CDC, analytics, event sourcing |

**Answering well:** both deliver at-least-once in practice → idempotent consumers either way. Mention operational cost: Kafka (KRaft, partitions, rebalancing) vs RabbitMQ (queue mirroring → quorum queues).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-cache-invalidation-race', 'Distributed cache invalidation: you update the DB and delete the Redis key, yet stale data ends up cached under high concurrency. Why, and how do you prevent it?', 'system-design', 'concept', 'hard', '["scenario","caching","redis","race-condition"]', 'It''s a race in cache-aside. Thread A has a cache miss and reads the old value from the database. Before A writes it to Redis, thread B updates the database and deletes the cache key. Then A finally writes the stale value into the cache, and it stays there until the TTL expires. Replication lag makes it worse if A read from a replica. Fixes, from simple to strong: always set a TTL so staleness is bounded; delayed double delete, where B deletes the key again a short time after the commit, longer than a typical read; versioned writes, where the cache only accepts a value with a newer version, for example using a Lua script comparing versions; or drive invalidation from CDC on the database log, so deletes happen after the commit in order. For hot keys I also add single-flight loading so only one thread repopulates.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## The race (cache-aside)

```mermaid
sequenceDiagram
  participant A as Thread A (reader)
  participant B as Thread B (writer)
  participant DB
  participant R as Redis
  A->>R: GET user:1 (miss)
  A->>DB: SELECT → v1 (old)
  B->>DB: UPDATE → v2, commit
  B->>R: DEL user:1
  A->>R: SET user:1 = v1   ⚠ stale until TTL
```

## Mitigations

| Technique | How | Trade-off |
|---|---|---|
| TTL (+ jitter) | bounds staleness | still stale for TTL |
| Delayed double delete | `DEL` after commit, then again after ~500 ms | heuristic; extra ops |
| Versioned values | store `version`; Lua: only `SET` if newer | needs version column |
| CDC-driven invalidation | Debezium → consumer deletes/updates key in commit order | infra, small lag |
| Read from primary on miss | avoids replica-lag variant | more primary load |
| Lease / single-flight | only the lease holder may populate | complexity (Facebook "leases" idea) |

```lua
-- SET only if incoming version is newer
local cur = redis.call(''HGET'', KEYS[1], ''v'')
if (not cur) or tonumber(ARGV[1]) > tonumber(cur) then
  redis.call(''HSET'', KEYS[1], ''v'', ARGV[1], ''data'', ARGV[2])
  redis.call(''PEXPIRE'', KEYS[1], ARGV[3])
  return 1
end
return 0
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-circuit-breaker-half-open', 'Circuit Breaker Half-Open Trap: the breaker goes HALF-OPEN and 100 concurrent threads hit it in the same millisecond. What happens?', 'resilience', 'concept', 'hard', '["scenario","circuit-breaker","resilience4j"]', 'If the implementation doesn''t strictly limit half-open traffic, all hundred threads see the state change and send their requests together, so a downstream service that just started recovering gets a burst, falls over again, and the breaker trips back to open. That can flap forever. A correct half-open state admits only a single probe, or a small fixed number of trial calls, using an atomic permit counter, while every other caller is rejected immediately or served a fallback. Only when the probes succeed above the threshold does the breaker close, and ideally traffic then ramps up gradually rather than all at once. In Resilience4j that''s permittedNumberOfCallsInHalfOpenState, set to a small value. I''d also combine it with a bulkhead and jittered wait durations across instances, so a whole fleet of clients doesn''t probe at the same instant.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## States
`CLOSED` (normal) → failure rate ≥ threshold → `OPEN` (fail fast) → wait duration → `HALF_OPEN` (limited trial calls) → success → `CLOSED` / failure → `OPEN`.

## The trap
Naive half-open = "let calls through" → thundering herd on a fragile service → immediate re-trip → flapping.

## Correct behavior
- **Fixed permits** in half-open (1–10), acquired atomically (CAS); others get `CallNotPermittedException` → fallback.
- Close only after the trial calls meet the success threshold.
- **Gradual ramp-up** after closing (client-side slow start, or a rate limiter in front).
- Randomize `waitDurationInOpenState` per instance so 50 pods don''t probe simultaneously.

```yaml
resilience4j.circuitbreaker.instances.payment:
  slidingWindowType: COUNT_BASED
  slidingWindowSize: 50
  failureRateThreshold: 50
  slowCallDurationThreshold: 2s
  slowCallRateThreshold: 60
  waitDurationInOpenState: 20s
  permittedNumberOfCallsInHalfOpenState: 3        # ← the key setting
  automaticTransitionFromOpenToHalfOpenEnabled: true
```

**Bonus:** count *slow calls* as failures — a hanging dependency is more dangerous than one returning errors.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-distributed-monolith', 'The Distributed Monolith: 40 microservices with separate repos and pipelines, yet 12 must deploy together for every feature. What went wrong and how do you untangle it?', 'microservices', 'concept', 'hard', '["scenario","distributed-monolith","ddd","coupling"]', 'The services were probably sliced by technical layer or by database table, like a customer service, an address service and a validation service, rather than by business capability. So every feature cuts across many of them, they call each other synchronously in long chains, share data models or libraries with business logic, and maybe even share a database. That''s all the costs of distribution with none of the independence. To untangle it, I''d first measure the coupling: which services change together in commits and releases, and the synchronous call graph from tracing. Then redraw boundaries around bounded contexts and merge overly granular services that always change together. Replace chatty synchronous calls with asynchronous events and local read models, make contracts backward compatible with consumer-driven contract tests so services can deploy independently, and give each team ownership of a whole capability.', NULL, NULL, 90, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Symptoms → root causes

| Symptom | Likely cause |
|---|---|
| lock-step deployments | breaking API changes, shared DTO libraries, no versioning |
| long sync call chains (A→B→C→D) | entity/CRUD services instead of capabilities |
| one feature = 6 teams | boundaries by layer/table, not by domain |
| shared database | hidden coupling via schema |
| cascading outages | sync coupling, no bulkheads |

## Untangling plan
1. **Measure**: change coupling from Git (files/services that change together), call graph & fan-out from traces.
2. **Redraw boundaries** with event storming → bounded contexts; **merge** nano-services that always change together.
3. **Async integration**: domain events + local read models instead of runtime lookups.
4. **Independent deployability**: backward-compatible contracts, Pact contract tests in CI, versioning policy.
5. **Remove shared business libraries** (keep only technical ones: logging, tracing).
6. **Team topology**: one team owns one capability end-to-end.

**Mature answer:** fewer, well-bounded services (or a modular monolith) often beat 40 tiny ones.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-dual-write-problem', 'The Dual-Write Problem: a service commits to its DB, then crashes before publishing to Kafka. How do you fix it without 2PC?', 'microservices', 'concept', 'hard', '["scenario","outbox","cdc","idempotency","consistency"]', 'The root problem is two writes to two systems with no shared transaction: the database and Kafka. If I commit and crash before publishing, the event is lost; if I publish first and the transaction rolls back, I''ve announced something that never happened. Two-phase commit would fix it but is slow, blocks on the coordinator, and Kafka doesn''t really participate in XA anyway. The standard answer is the transactional outbox: in the same local transaction I write the business change and an event row into an outbox table, so they''re atomic. A separate relay publishes the outbox rows, ideally Debezium reading the write-ahead log, or a polling publisher with skip locked. That gives at-least-once delivery, so consumers must be idempotent, using an inbox table of processed event ids or natural upserts, and I key events by aggregate id to keep per-entity ordering.', NULL, NULL, 70, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Why naive approaches fail

| Approach | Failure |
|---|---|
| commit DB → send Kafka | crash in between → **lost event** |
| send Kafka → commit DB | rollback → **phantom event** |
| send inside `@Transactional` | Kafka send isn''t rolled back with the DB |
| 2PC / XA | slow, coordinator SPOF, poor broker support |

## Solution: Outbox + relay + idempotent consumer

```java
@Transactional
public void pay(PayCommand cmd) {
    var payment = payments.save(Payment.from(cmd));
    outbox.save(new OutboxEvent(UUID.randomUUID(), "Payment", payment.id(),
                                "PaymentCompleted", json(payment)));   // same tx = atomic
}
```

- **Relay**: Debezium outbox event router (reads WAL, low latency) or a poller:
  `SELECT … FROM outbox ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED`.
- **Kafka key** = aggregate id → ordering per payment.
- **Consumer**: insert `event_id` into `processed_events` in the same tx as the side effect; duplicate key → skip.
- **Housekeeping**: delete/partition old outbox rows; monitor relay lag.

**Follow-up they may ask:** "Can Kafka transactions solve it?" Only for Kafka→Kafka (read-process-write). With an external DB you''re back to outbox/inbox.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-phantom-latency', 'Debugging Phantom Latency: tracing shows A''s call to B took 500 ms, but B''s own span is only 15 ms. Where did 485 ms go?', 'observability-security', 'concept', 'hard', '["scenario","tracing","latency","gc"]', 'The gap is everything that happens outside B''s instrumented code. On the client side: waiting for a free connection in A''s HTTP pool, DNS resolution, a new TCP and TLS handshake when keep-alive or pooling isn''t working, and request serialization. On the network: queueing in load balancers, sidecars or the service mesh, retries hidden inside the client library, and cross-zone hops. On B''s side before the span starts: the request waiting in the server''s accept queue or for a worker thread, or a stop-the-world GC pause on either JVM. To find it, I add finer spans or metrics for connection pool acquire time, DNS and TLS timing, compare the client span with the load balancer and sidecar access logs, check GC logs and thread pool queue metrics at that timestamp, and look at whether only some pods or the first request after idle are slow.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Where the time hides

| Location | Cause | How to confirm |
|---|---|---|
| A: HTTP client | waiting for pooled connection | pool `pending`/acquire-time metrics |
| A: connection setup | DNS lookup, TCP + **TLS handshake** (no keep-alive) | client timing events, `ssl handshake` spans |
| A: hidden retries | client-level retry on timeout | client logs/metrics, retry spans |
| Network / mesh | LB queueing, Envoy sidecar, cross-AZ | Envoy access logs (`upstream_service_time`) |
| B: before span | accept backlog, Tomcat/worker queue, thread starvation | server queue metrics, `server.tomcat.threads.busy` |
| Either JVM | **GC pause** / safepoint | GC logs at that timestamp |
| Either | CPU throttling (k8s CPU limit) | `container_cpu_cfs_throttled_seconds` |
| Clock | span clock skew | compare durations, not timestamps |

## Fixes
Connection pooling + keep-alive, warm pools, DNS caching, larger/right-sized pools, remove CPU limits causing throttling, GC tuning, retry at one layer, and instrument pool-acquire & queue time as their own spans.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-retry-storm', 'The Retry Storm: A retries B 3×, B retries C 3×, and B is CPU-exhausted. Why can this take down the whole cluster, and how do you stop it?', 'resilience', 'concept', 'hard', '["scenario","retries","backoff","retry-budget"]', 'Retries multiply across layers. If A retries three times and B also retries three times to C, one user request becomes up to nine calls to C, and with more layers it grows exponentially. When B is already slow because its CPU is exhausted, every timeout triggers more retries, adding load exactly when the system can least handle it, so B never recovers and the failure spreads to everything that shares resources. To stop it: retry at one layer only, usually the edge or the caller closest to the user; use exponential backoff with jitter so retries don''t synchronize; cap retries with a retry budget, for example retries may not exceed ten percent of normal traffic; only retry idempotent, transient failures; respect Retry-After and 429 or 503 signals; and pair it with circuit breakers and load shedding on B so it rejects excess work fast instead of queueing it.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Amplification

```text
1 request → A (3 tries) → B (3 tries each) → C
calls to C per user request = 3 × 3 = 9      (4 layers × 3 = 81)
```

## Countermeasures

| Measure | Effect |
|---|---|
| Retry at **one** layer | removes multiplication |
| Exponential backoff + **full jitter** | spreads retries over time |
| **Retry budget** (e.g. ≤ 10 % of requests) | caps extra load globally |
| Retry only idempotent + transient errors | no retries on 4xx/validation |
| Honor `429`/`503` + `Retry-After` | cooperative backoff |
| Circuit breaker | stops calls to a failing dependency |
| Load shedding / admission control on B | fast `503` instead of slow timeouts |
| Deadline propagation (gRPC deadlines, timeout headers) | don''t work on requests the caller abandoned |

```java
RetryConfig cfg = RetryConfig.custom()
    .maxAttempts(3)
    .intervalFunction(IntervalFunction.ofExponentialRandomBackoff(100, 2.0, 0.5))   // jitter
    .retryOnException(e -> e instanceof ConnectException || e instanceof Http503Exception)
    .build();
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-saga-compensation-failure', 'Saga Rollback Failures: what happens if a compensating transaction itself fails or times out?', 'microservices', 'concept', 'hard', '["scenario","saga","compensation","dlq"]', 'You can''t roll back a compensation, so compensations must be designed to eventually succeed. That means they''re idempotent, so retrying is safe, and retriable with exponential backoff, because most failures are transient, like a timeout. The saga state is persisted by the orchestrator, so a crash resumes where it left off. Timeouts are tricky: a timed-out call may have actually succeeded, so I query the status or rely on idempotency keys before retrying. If retries are exhausted, the saga moves to a failed-compensation state, the message goes to a dead letter queue, and an alert triggers manual intervention with a runbook or an ops tool. I also design to reduce the need for compensation: put risky steps that can fail before the pivot transaction, use semantic locks like a pending status, and after the pivot only allow forward recovery with steps that are retried until they succeed.', NULL, NULL, 80, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Principles
1. **Compensations are idempotent** (`refund(paymentId)` twice = one refund) — use idempotency keys downstream.
2. **Retry with backoff + jitter**; persist saga state (orchestrator / workflow engine like Temporal) so retries survive restarts.
3. **Timeout ≠ failure**: check the real outcome (status query) before compensating again.
4. **Exhausted retries → DLQ + `COMPENSATION_FAILED` state + alert** → human resolves via runbook/back-office tool.
5. **Order steps around a pivot**: compensatable steps → pivot (point of no return) → retriable-only steps (forward recovery).
6. **Semantic locks**: mark records `PENDING`/`RESERVED` so others don''t act on half-finished state.

```mermaid
stateDiagram-v2
  [*] --> Running
  Running --> Compensating: step failed
  Compensating --> Compensating: retry w/ backoff
  Compensating --> Cancelled: all compensations done
  Compensating --> CompensationFailed: retries exhausted
  CompensationFailed --> ManualReview: DLQ + alert
  Running --> Completed
```

**Example:** payment authorized, inventory reservation failed → compensation `voidAuthorization`. PSP times out → query PSP by idempotency key → if still authorized, retry void; after N attempts, ticket to finance ops (auth will also auto-expire — a natural safety net worth mentioning).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-shared-database-joins', 'Shared Database vs Joins: after splitting the monolith, developers can''t JOIN across domains for reports and complex API responses. How do you aggregate cross-service data?', 'microservices', 'concept', 'hard', '["scenario","cqrs","api-composition","shared-database"]', 'Going back to a shared database would recouple the services, because any schema change breaks someone else, so I''d avoid it. There are two main patterns. For lightweight lookups, API composition: a BFF, gateway or aggregator calls the owning services in parallel and joins in memory, which is simple but adds latency and partial-failure handling. For complex queries, reporting or anything that needs filtering and sorting across domains, CQRS with a read model: each service publishes domain events, or I use CDC, and a dedicated query service builds a denormalized materialized view, in Postgres, Elasticsearch or a warehouse, optimized for exactly those queries. It''s eventually consistent, so I''d agree on acceptable staleness with the business. For analytics, a data platform fed by CDC into a warehouse is the cleanest separation from operational services.', NULL, NULL, 100, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Options

| Approach | How | Good for | Cost |
|---|---|---|---|
| ~~Shared DB~~ | services read others'' tables | — | schema coupling, no autonomy |
| **API composition** | aggregator/BFF calls services in parallel, joins in memory | detail pages, small result sets | latency, partial failures, N+1 calls |
| **CQRS read model** | events/CDC → denormalized view | search, lists with filters, dashboards | eventual consistency, extra storage |
| Data warehouse / lake | CDC → BigQuery/Snowflake/ClickHouse | BI & reporting | not real-time |
| Data duplication (local copies) | service keeps a projection of what it needs | frequent lookups | sync logic |

```mermaid
flowchart LR
  O[Order svc] -- OrderPlaced --> K[[Kafka]]
  C[Customer svc] -- CustomerUpdated --> K
  P[Payment svc] -- PaymentCaptured --> K
  K --> Q[Order-view projector] --> V[(order_view: denormalized)]
  API[Reporting API] --> V
```

**Talking point:** make staleness explicit ("dashboard is up to 5 s behind") and expose projection lag as a metric.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-thread-pool-exhaustion-bulkhead', 'Cascading latency: Service A calls B (healthy) and C (hanging). Endpoints that only use B start timing out. Why?', 'resilience', 'concept', 'hard', '["scenario","bulkhead","thread-pool","timeouts"]', 'Because the resources are shared. A''s request threads, or its HTTP client connection pool, are a single pool. Calls to C hang, each one holding a thread or a connection until a long timeout, or forever if there is none. Under traffic, all threads end up waiting on C, so requests that only need B can''t even get a thread, and they time out too. The failure of one dependency has spread to unrelated endpoints. The fix is the bulkhead pattern: isolate resources per dependency, separate thread pools or semaphores and separate connection pools for C and for B, so C can only exhaust its own compartment. Add strict timeouts based on C''s normal latency, a circuit breaker so calls to C fail fast once it''s clearly broken, and load shedding at the edge. With virtual threads, threads are cheap, but connection pools and downstream capacity still need bulkheads.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart LR
  subgraph Before[Shared pool: 200 threads]
    direction LR
    R1[/orders/b-only] --> P1((pool))
    R2[/reports/c/] --> P1
    P1 -->|all 200 stuck| C1[C hanging]
  end
```

## Fix: compartments

| Resource | Bulkhead |
|---|---|
| Threads | separate executor or `Semaphore` per dependency (Resilience4j `Bulkhead` / `ThreadPoolBulkhead`) |
| HTTP connections | separate `HttpClient`/connection pool per downstream, `maxConnPerRoute` |
| DB | separate pools for OLTP vs reporting queries |
| Infra | separate deployments for critical vs batch traffic |

```yaml
resilience4j.bulkhead.instances.serviceC:
  maxConcurrentCalls: 20         # C can never take more than 20 concurrent slots
  maxWaitDuration: 0             # reject immediately when full
resilience4j.timelimiter.instances.serviceC:
  timeoutDuration: 800ms         # ~ p99 of C × 1.5
```

**Also:** timeouts on *every* client (connect, read, pool-acquire), circuit breaker counting slow calls, and dashboards for pool saturation per dependency.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-zero-downtime-api-evolution', 'Zero-Downtime Schema & API Evolution: rename a required field in an event/REST payload used by 15 downstream services you don''t control.', 'microservices', 'concept', 'hard', '["scenario","expand-contract","versioning","schema-registry"]', 'You never rename in place. I use expand and contract, also called parallel change. First expand: add the new field and keep populating the old one with the same value, so every existing consumer keeps working and new consumers can switch. The schema change is backward compatible and validated by the schema registry or contract tests. Then migrate: announce the deprecation with a deadline, mark the field deprecated in the OpenAPI or Avro schema, and track who still reads the old field, through telemetry, consumer-driven contracts or by asking teams to register. Only when usage is zero, I contract: stop writing the old field and remove it, which for events may mean a new topic version since old events in the log still contain it. If I can''t track consumers, I keep both fields much longer or publish a v2 alongside v1.', NULL, NULL, 110, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Expand → Migrate → Contract

| Phase | Producer | Consumers |
|---|---|---|
| 1. Expand | writes **both** `customerId` and `buyerId` | unchanged |
| 2. Migrate | still both; field marked `deprecated` | move to `buyerId` at their pace |
| 3. Verify | telemetry/contract tests show 0 readers of old field | — |
| 4. Contract | stop writing `customerId`; remove from schema | — |

```json
{ "orderId": "o-1", "customerId": "c-9", "buyerId": "c-9" }
```

## Tooling
- **Events**: Avro/Protobuf + Schema Registry with `BACKWARD`/`FULL` compatibility; new fields with defaults; never reuse Protobuf field numbers.
- **REST**: OpenAPI `deprecated: true`, `Deprecation`/`Sunset` headers, `oasdiff` breaking-change check in CI.
- **Consumers you don''t control**: long deprecation windows, changelog, or a `v2` endpoint/topic run in parallel.
- **Consumer side**: tolerant reader — ignore unknown fields.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('scn-zero-trust-east-west', 'Zero-Trust East-West Traffic: an attacker compromises a low-privilege service inside Kubernetes. How do you stop it calling admin endpoints on the Payment Service?', 'observability-security', 'concept', 'hard', '["scenario","mtls","service-mesh","authorization","zero-trust"]', 'Perimeter security assumes everything inside the cluster is trusted, which is exactly what fails here. I''d give every workload a cryptographic identity with mutual TLS, usually through a service mesh like Istio or Linkerd using SPIFFE identities tied to Kubernetes service accounts. Then authorization policies at the payment service: only the checkout and refund services may call these paths, and admin endpoints are only reachable from the admin backend, everything else is denied by default. Network policies add a second layer at L3 and L4. On top of service identity, I propagate the end user''s identity, a signed token with scopes, so the payment service checks both who is calling and on whose behalf, using OPA or Spring Security. Admin endpoints should be on a separate port or deployment, not exposed through the mesh at all, and least-privilege service accounts plus audit logs complete it.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Layers of defense

| Layer | Control |
|---|---|
| Identity | mTLS everywhere (mesh, SPIFFE IDs bound to service accounts) |
| Network (L3/4) | Kubernetes `NetworkPolicy` default-deny; allow only known callers |
| Service authz (L7) | mesh `AuthorizationPolicy` per path/method/caller identity |
| User authz | propagate end-user JWT (token exchange); check scopes/ownership in the service (OPA, `@PreAuthorize`) |
| Surface reduction | admin API on separate port/deployment, not routable from app namespace |
| Secrets | short-lived credentials (Vault, workload identity), no shared static keys |
| Detection | audit logs, anomaly alerts on unexpected caller→callee edges |

```yaml
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: { name: payment-admin, namespace: payments }
spec:
  selector: { matchLabels: { app: payment } }
  action: ALLOW
  rules:
    - from: [{ source: { principals: ["cluster.local/ns/backoffice/sa/admin-api"] } }]
      to:   [{ operation: { paths: ["/admin/*"] } }]
    - from: [{ source: { principals: ["cluster.local/ns/shop/sa/checkout"] } }]
      to:   [{ operation: { methods: ["POST"], paths: ["/payments"] } }]
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-caching-strategy', 'How do you design a caching layer? Discuss strategies, invalidation and failure modes.', 'system-design', 'concept', 'medium', '["caching","redis","consistency"]', 'The default pattern is cache-aside: read from Redis, on a miss read the database and populate the cache with a TTL. On writes I update the database and then delete the cache key rather than updating it, which avoids races that leave stale values. Write-through and write-behind exist, but write-behind risks data loss. The hard parts are failure modes. Cache stampede, when a hot key expires and thousands of requests hit the database at once: I use request coalescing or a lock per key, and early probabilistic refresh. Cache penetration, requests for keys that don''t exist: cache the null result briefly or use a bloom filter. Avalanche, many keys expiring together: add jitter to TTLs. And I always decide explicitly how stale data is allowed to be, since a cache trades consistency for latency.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Patterns

| Pattern | Read | Write | Note |
|---|---|---|---|
| **Cache-aside** | app checks cache → DB on miss | write DB → **delete** key | default |
| Read-through | cache loads from DB | — | library-managed |
| Write-through | — | write cache + DB synchronously | consistent, slower writes |
| Write-behind | — | write cache, flush async | fast, risk of loss |

## Failure modes

| Problem | Mitigation |
|---|---|
| **Stampede** (hot key expires) | single-flight / per-key lock, stale-while-revalidate, probabilistic early expiry |
| **Penetration** (non-existent keys) | cache negative results short TTL, bloom filter |
| **Avalanche** (mass expiry / Redis down) | TTL jitter, multi-level cache (Caffeine L1 + Redis L2), circuit breaker |
| Hot key | local L1 cache, key replication |
| Inconsistency | delete-after-write, CDC-driven invalidation (Debezium), versioned keys |

```java
@Cacheable(cacheNames = "product", key = "#id", sync = true)  // sync=true → single-flight per key
public ProductView get(long id) { ... }
```

**Senior signal:** state the staleness budget per data type (prices: seconds; catalog: minutes) and measure hit ratio.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-design-ecommerce-checkout', 'Design the checkout flow of an e-commerce platform (order, payment, inventory).', 'system-design', 'concept', 'hard', '["saga","payments","idempotency","consistency"]', 'Checkout spans order, inventory and payment services, so I can''t use one database transaction. I''d use a saga. The order service creates the order in pending state, then inventory reserves stock with a time-limited reservation, then payment authorizes the card through the payment provider. If everything succeeds, the order is confirmed and payment is captured later at shipping. If a step fails, compensating actions run, like releasing the reservation or voiding the authorization. Every call carries an idempotency key, because clients and the payment provider retry. Events are published with the transactional outbox so state changes and messages can''t diverge. I''d use orchestration for checkout because the flow is business-critical and easier to observe in one place, and a reconciliation job compares our payment records with the provider''s daily.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
sequenceDiagram
  participant C as Client
  participant O as Order (orchestrator)
  participant I as Inventory
  participant P as Payment
  C->>O: POST /checkout (Idempotency-Key)
  O->>O: create order PENDING (+ outbox)
  O->>I: reserve items (TTL 15 min)
  I-->>O: reserved
  O->>P: authorize amount
  alt authorized
    P-->>O: ok
    O->>O: CONFIRMED
  else declined / timeout
    P-->>O: fail
    O->>I: release reservation (compensate)
    O->>O: CANCELLED
  end
```

## Key points
- **Idempotency-Key** header persisted with response → safe client retries; pass idempotency keys to PSP.
- **Outbox** + CDC/poller → exactly-once *effect* with at-least-once delivery; consumers dedupe.
- **Inventory**: reservation with expiry; atomic conditional decrement; oversell guard.
- **Payment**: authorize → capture; handle "unknown" outcome (timeout) by querying PSP status, never blindly retry a charge.
- **Orchestration vs choreography**: orchestration for core checkout (visibility, timeouts), choreography for side effects (email, loyalty).
- **Reconciliation** job vs PSP settlement reports.
- Observability: trace id across services; state machine per order.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-notification-system', 'Design a notification system (email, SMS, push) that sends millions of messages per day.', 'system-design', 'concept', 'medium', '["queues","kafka","idempotency"]', 'Producers like the order service call a notification API or publish an event. The notification service validates the request, checks user preferences and opt-outs, renders a template, and puts a message on a per-channel queue, for example Kafka topics for email, SMS and push. Channel workers consume and call third-party providers like SES, Twilio or FCM, with retries and exponential backoff, a dead letter queue for permanent failures, and circuit breakers per provider with failover to a backup provider. Each notification has an idempotency key so retries don''t send duplicates, and we store status for tracking and delivery receipts. Rate limiting per user prevents spamming, and priority queues keep OTP codes fast even when a marketing campaign is flooding the system.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```mermaid
flowchart LR
  S[Services] -->|event / API| N[Notification service]
  N --> P[(Preferences & templates)]
  N --> Q1[[email topic]] & Q2[[sms topic]] & Q3[[push topic]]
  Q1 --> W1[Email workers] --> SES
  Q2 --> W2[SMS workers] --> Twilio
  Q3 --> W3[Push workers] --> FCM/APNs
  W1 & W2 & W3 --> L[(Delivery log)]
  W1 & W2 & W3 -. failures .-> DLQ[[DLQ]]
```

## Key decisions
- **Priority separation**: transactional (OTP, receipts) vs marketing on different topics/consumer groups.
- **Idempotency**: `notificationId` dedupe store (Redis `SET NX` with TTL) → at-least-once delivery without duplicates.
- **Retries**: exponential backoff + jitter; retry topics; DLQ + replay tooling.
- **Provider resilience**: circuit breaker per provider, failover, provider rate limits.
- **User experience**: preferences, quiet hours, per-user rate limits, unsubscribe compliance.
- **Scale**: stateless workers scale with partitions; template rendering cached.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-rate-limiter', 'Design a distributed rate limiter for an API gateway.', 'system-design', 'concept', 'hard', '["rate-limiting","redis","gateway"]', 'I''d first agree on what to limit: per user, per API key or per IP, and per endpoint, with limits like a hundred requests per minute. For the algorithm I usually pick token bucket, because it allows short bursts while enforcing an average rate, or sliding window counter for smoother limits. For a distributed setup with many gateway instances, the state lives in Redis, and I update it atomically with a Lua script so read and write happen in one step. Keys have a TTL so memory stays bounded. When over the limit I return 429 with Retry-After and rate limit headers. For resilience, if Redis is down I fail open with a local in-memory limiter, so the limiter never takes the whole API down. For very high traffic I can do local pre-aggregation and sync to Redis periodically, trading a bit of accuracy for latency.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Algorithms

| Algorithm | Pros | Cons |
|---|---|---|
| Fixed window counter | simple | 2× burst at window edges |
| Sliding window log | exact | memory per request |
| **Sliding window counter** | smooth, O(1) memory | approximate |
| **Token bucket** | allows bursts, simple | 2 values per key |
| Leaky bucket | smooth output | adds queueing latency |

## Token bucket in Redis (atomic Lua)

```lua
-- KEYS[1]=bucket, ARGV: capacity, refill_per_sec, now_ms
local b = redis.call(''HMGET'', KEYS[1], ''tokens'', ''ts'')
local cap, rate, now = tonumber(ARGV[1]), tonumber(ARGV[2]), tonumber(ARGV[3])
local tokens = tonumber(b[1]) or cap
local ts = tonumber(b[2]) or now
tokens = math.min(cap, tokens + (now - ts) / 1000 * rate)
local allowed = tokens >= 1
if allowed then tokens = tokens - 1 end
redis.call(''HSET'', KEYS[1], ''tokens'', tokens, ''ts'', now)
redis.call(''PEXPIRE'', KEYS[1], math.ceil(cap / rate * 1000))
return allowed and 1 or 0
```

## Design points
- Placement: API gateway / sidecar; key = `tenant:{id}:{route}`.
- Response: `429` + `Retry-After`, `RateLimit-Limit/Remaining/Reset` headers.
- Redis Cluster: hash tags to keep a key on one shard; ~1 ms hop.
- Failure: **fail open** with local limiter (Bucket4j / Resilience4j) + alert.
- Multi-region: per-region limits or async global sync (accept small overshoot).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sd-url-shortener', 'Design a URL shortener (like bit.ly) handling 100M new URLs per month.', 'system-design', 'concept', 'medium', '["system-design","hashing","caching"]', 'I''d clarify requirements first: create short links, redirect with low latency, optional custom aliases and expiry, and analytics. A hundred million writes a month is about forty writes a second, and reads are maybe a hundred times more, so around four thousand redirects per second, read-heavy. For the key, I''d generate a unique sixty-four-bit ID, from a range allocator or a Snowflake-style generator, and base62 encode it, which gives seven characters and avoids collision checks. Storage is a simple key-value lookup, so DynamoDB, Cassandra, or a sharded Postgres works. Redirects go through a CDN and a Redis cache since popular links are hot. I''d return 302 if we need analytics, and publish click events to Kafka asynchronously so the redirect path stays fast.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## 1. Requirements & estimates
- Functional: shorten, redirect, custom alias, expiry, click analytics.
- Writes: 100M/month ≈ **40/s** (peak ×10). Reads 100:1 ≈ **4k/s**.
- Storage: 100M × 12 months × 5 yrs × ~500 B ≈ **3 TB**.
- Key space: base62, 7 chars = 62⁷ ≈ 3.5 trillion.

## 2. Key generation

| Option | Notes |
|---|---|
| Hash(URL) + truncate | collisions → check & retry; same URL → same code |
| **Counter/ID + base62** | no collisions; use range allocation per node (ZooKeeper/DB sequence blocks) or Snowflake |
| Pre-generated key service | fast; must avoid double hand-out |

## 3. Architecture

```mermaid
flowchart LR
  C[Client] --> CDN --> LB[Load balancer] --> API[Shortener service]
  API --> R[(Redis cache)]
  API --> DB[(KV store: code → url)]
  API -- click events --> K[[Kafka]] --> A[Analytics consumers] --> OLAP[(ClickHouse)]
```

- Redirect: cache-aside in Redis (LRU), CDN for hottest links.
- **301 vs 302**: 301 is cached by browsers (less load, lose analytics); 302 keeps analytics.
- Abuse: rate limit creation, malware URL scanning.
- Expiry: TTL attribute in store + lazy check on read.
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('sec-owasp-api-security', 'What are the most important API security risks (OWASP API Top 10) and how do you prevent them in Spring?', 'observability-security', 'concept', 'medium', '["security","owasp","authorization","api"]', 'The number one risk is broken object-level authorization: an endpoint like get order by id that only checks the user is logged in, not that the order belongs to them, so changing the id leaks other people''s data. I prevent it by checking ownership in every query, for example find by id and owner id, or method security. Next are broken authentication, weak token handling; broken property-level authorization, like mass assignment where a client sets isAdmin in a JSON body, so I use explicit request DTOs; unrestricted resource consumption, solved with rate limits, pagination caps and payload limits; and server-side request forgery when the server fetches user-supplied URLs. Plus the basics: parameterized queries, validated input, secrets in a vault, dependency scanning, security headers, and not leaking stack traces in error responses.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| Risk (OWASP API 2023) | Prevention in a Spring service |
|---|---|
| **BOLA** (object-level authz) | `findByIdAndOwnerId(id, currentUser)`; `@PostAuthorize`; tests for cross-tenant access |
| Broken authentication | OAuth2 resource server, short-lived JWT, validate `iss/aud/exp`, MFA for admins |
| Property-level authz / mass assignment | separate request DTOs; never bind directly to entities; response DTOs hide fields |
| Unrestricted resource consumption | rate limiting, max page size, request size limits, timeouts |
| Function-level authz | deny by default; admin endpoints separate; role checks |
| Sensitive business flows | anti-automation, velocity limits (e.g. checkout, OTP) |
| SSRF | allow-list outbound hosts; block internal IP ranges/metadata endpoint |
| Misconfiguration | no stack traces, CORS allow-list, security headers, actuator locked down |
| Improper inventory | API catalog, retire old versions |
| Unsafe consumption of 3rd-party APIs | validate & time-out upstream responses |

```java
@GetMapping("/orders/{id}")
OrderView get(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    return orders.findByIdAndCustomerId(id, jwt.getSubject())       // ownership in the query
                 .map(OrderView::from)
                 .orElseThrow(() -> new ResponseStatusException(NOT_FOUND)); // 404, not 403: don''t reveal existence
}
```
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-bean-lifecycle-scopes', 'Describe the Spring bean lifecycle and scopes. How do you inject a prototype into a singleton?', 'spring', 'concept', 'medium', '["ioc","beans","lifecycle"]', 'Spring reads bean definitions, instantiates the bean, injects dependencies, calls aware callbacks, then BeanPostProcessors run before and after initialization, and that''s where proxies for transactions and AOP are created. Then init methods like PostConstruct run, and on shutdown PreDestroy. Scopes: singleton is the default, one per context; prototype is a new instance per lookup; and web scopes like request and session. If I inject a prototype into a singleton directly, I get only one instance at creation time. To get a fresh one each time I inject an ObjectProvider and call getObject, or use a lookup method or a scoped proxy. I prefer constructor injection: it makes dependencies explicit, final, and easy to test, and circular dependencies fail fast, which is a design smell anyway.', NULL, NULL, 20, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Lifecycle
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
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-boot-autoconfiguration', 'How does Spring Boot auto-configuration work? How would you write a custom starter?', 'spring', 'concept', 'medium', '["spring-boot","autoconfiguration","starter"]', 'At SpringBootApplication includes EnableAutoConfiguration, which loads the classes listed in the AutoConfiguration dot imports file of every jar on the classpath. Each auto-configuration class is guarded by conditions, like ConditionalOnClass, ConditionalOnMissingBean and ConditionalOnProperty, so it only creates beans when the library is present and I haven''t defined my own. That''s why defining my own DataSource bean makes Boot back off. To debug I run with dash dash debug to get the conditions evaluation report, or use the actuator conditions endpoint. A custom starter is an autoconfigure module with a configuration class, typed ConfigurationProperties, conditions and the imports file, plus a starter module that just pulls dependencies. We used this to standardize logging, tracing and HTTP client settings across forty services.', NULL, NULL, 30, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Mechanism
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
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-jpa-n-plus-one', 'What is the N+1 query problem in JPA/Hibernate and how do you fix it?', 'spring', 'concept', 'medium', '["jpa","hibernate","performance"]', 'N plus one happens when I load a list of N entities with one query, then touching a lazy association on each one triggers another query per entity. Like loading a hundred orders and then a hundred queries for their customers. I detect it with SQL logging or Hibernate statistics in tests, or with an APM tool counting queries per request. Fixes: a fetch join in JPQL, an EntityGraph on the repository method, or batch fetching with default batch fetch size so Hibernate loads associations in IN clauses. For read-heavy endpoints I often skip entities and use DTO projections that select exactly the columns I need. I keep associations lazy by default, because eager to-one mappings cause hidden N plus ones too, and I''m careful with fetch joins on collections plus pagination, since Hibernate paginates in memory.', NULL, NULL, 40, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```java
// ❌ 1 + N
List<Order> orders = orderRepo.findAll();
orders.forEach(o -> o.getCustomer().getName());  // lazy load per order

// ✅ fetch join
@Query("select o from Order o join fetch o.customer where o.status = :s")
List<Order> findWithCustomer(@Param("s") Status s);

// ✅ entity graph
@EntityGraph(attributePaths = {"customer", "lines"})
List<Order> findByStatus(Status s);

// ✅ DTO projection (best for read APIs)
@Query("select new com.acme.OrderView(o.id, c.name, o.total) from Order o join o.customer c")
List<OrderView> findViews();
```

```yaml
spring.jpa.properties.hibernate.default_batch_fetch_size: 50   # IN (...) batches
```

## Gotchas
- `join fetch` on a **collection** + `Pageable` → `HHH90003004: firstResult/maxResults specified with collection fetch; applying in memory`. Paginate IDs first, then fetch.
- Two bag (`List`) collections fetched together → `MultipleBagFetchException` → use `Set` or separate queries.
- `FetchType.EAGER` on `@ManyToOne` (default!) → set `LAZY` explicitly.
- Detect in tests: assert query count (e.g. datasource-proxy, Hypersistence utils).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-security-jwt', 'How would you secure a Spring Boot REST API with OAuth2 / JWT?', 'spring', 'concept', 'medium', '["security","jwt","oauth2"]', 'I''d make the service an OAuth2 resource server. Users authenticate with an identity provider like Keycloak or Auth0, which issues a signed JWT access token. Spring Security validates the signature using the provider''s JWKS endpoint, checks expiry, issuer and audience, and maps scopes or roles to authorities. Authorization is enforced with request matchers in the SecurityFilterChain and method security like PreAuthorize for business rules such as owning a resource. I keep access tokens short-lived, use refresh tokens on the client side only, never put sensitive data in the JWT since it''s only signed, not encrypted, and for service-to-service calls I use client credentials or mTLS. Revocation is the weakness of JWTs, so short expiry plus a denylist for critical cases.', NULL, NULL, 50, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://auth.example.com/realms/shop   # discovers JWKS
          audiences: orders-api
```

```java
@Bean
SecurityFilterChain api(HttpSecurity http) throws Exception {
    return http
        .csrf(AbstractHttpConfigurer::disable)            // stateless API, no cookies
        .sessionManagement(s -> s.sessionCreationPolicy(STATELESS))
        .authorizeHttpRequests(a -> a
            .requestMatchers("/actuator/health/**").permitAll()
            .requestMatchers(HttpMethod.POST, "/orders").hasAuthority("SCOPE_orders:write")
            .anyRequest().authenticated())
        .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))
        .build();
}

@PreAuthorize("@orderAccess.isOwner(#id, authentication)")
public Order get(UUID id) { ... }
```

| Concern | Practice |
|---|---|
| Token lifetime | access 5–15 min, refresh rotation |
| Algorithms | RS256/ES256 (asymmetric), reject `none` |
| Revocation | short TTL + denylist (`jti`) in Redis for critical flows |
| Service-to-service | client credentials grant or mTLS (service mesh) |
| Common OWASP | IDOR (check ownership!), mass assignment, rate limiting |
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-transactional-pitfalls', 'How does @Transactional work, and what are its most common pitfalls?', 'spring', 'concept', 'hard', '["transactions","aop","proxy"]', 'At Transactional is implemented with an AOP proxy: when a call goes through the proxy, Spring opens a transaction through the transaction manager, binds the connection to the thread, and commits or rolls back when the method returns. The pitfalls follow from that. Self-invocation, calling a transactional method from another method in the same class, bypasses the proxy, so no transaction. It only works on public methods by default. It rolls back only on unchecked exceptions unless I set rollbackFor. Propagation REQUIRED joins the existing transaction, while REQUIRES_NEW suspends it and uses a second connection, which can exhaust the pool. And long transactions that call remote APIs hold DB connections and locks, so I keep HTTP calls outside the transaction and use the outbox pattern for events.', NULL, NULL, 10, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '## Mechanism
Proxy (JDK dynamic or CGLIB) → `TransactionInterceptor` → `PlatformTransactionManager.getTransaction()` → connection bound to `ThreadLocal` → method → commit/rollback.

## Pitfalls

| Pitfall | Why | Fix |
|---|---|---|
| `this.save()` inside same bean | bypasses proxy | move to another bean / self-inject |
| `private`/`final` methods | can''t be proxied | public method on Spring bean |
| Checked exception → commit | default rollback = `RuntimeException` + `Error` | `@Transactional(rollbackFor = Exception.class)` |
| Catch & swallow inside | tx marked rollback-only → `UnexpectedRollbackException` | rethrow or handle at boundary |
| `REQUIRES_NEW` in a loop | second connection per call → pool exhaustion | batch or redesign |
| Remote calls inside tx | holds connection & row locks | call outside; outbox for events |
| `@Async` / new thread | tx is thread-bound | open tx inside the async method |
| `readOnly = true` misunderstood | hint only (flush mode, replica routing) | |

```java
@Transactional
public void placeOrder(Cmd cmd) {
    orderRepo.save(order);
    outboxRepo.save(OrderPlaced.from(order)); // same tx → reliable publish later
}
```

**Isolation:** default = DB default (Postgres READ COMMITTED, MySQL REPEATABLE READ).
');
INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES ('spring-webflux-vs-mvc', 'Spring MVC vs WebFlux — when would you choose reactive?', 'spring', 'concept', 'medium', '["webflux","reactive","mvc"]', 'Spring MVC is thread-per-request on a servlet container: simple, easy to debug, works with JDBC and JPA. WebFlux is non-blocking on Netty with a few event-loop threads and Reactor types, Mono and Flux. It shines when you have very high concurrency with lots of waiting on IO, streaming like server-sent events, or a gateway that fans out to many services, and when the whole stack is non-blocking, including R2DBC or reactive clients. The cost is complexity: harder debugging, stack traces, context propagation, and one blocking call on the event loop hurts everyone. Since Java 21, virtual threads with Spring MVC give most of the scalability benefits with simple blocking code, so today I''d default to MVC plus virtual threads and pick WebFlux for streaming or gateway-style workloads.', NULL, NULL, 60, '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z', '| | Spring MVC | Spring WebFlux |
|---|---|---|
| Model | thread-per-request (blocking) | event loop (non-blocking) |
| Server | Tomcat/Jetty/Undertow | Netty (or servlet 3.1+) |
| Data access | JDBC/JPA | R2DBC, reactive Mongo/Redis |
| Debuggability | simple stack traces | needs `checkpoint()`, Hooks, BlockHound |
| Backpressure | n/a | built-in (Reactive Streams) |
| Best for | CRUD services, most business apps | gateways, streaming/SSE, massive fan-out |

## With Java 21
`spring.threads.virtual.enabled=true` → MVC handles thousands of concurrent blocking requests cheaply. Remaining reasons for WebFlux: streaming, backpressure, already-reactive ecosystem (Spring Cloud Gateway).

```java
// never do this on the event loop
Mono.fromCallable(() -> jdbcTemplate.query(...))
    .subscribeOn(Schedulers.boundedElastic());   // if you must wrap blocking code
```
');
