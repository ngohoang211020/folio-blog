---
title: Compare rolling, blue-green and canary deployments. How do you design a CI/CD pipeline?
topic: devops
kind: concept
difficulty: medium
tags: [cicd, deployment, canary, blue-green, rolling-update, argo-rollouts, gitops, feature-flags, flyway]
order: 30
spokenAnswer: >-
  A rolling update replaces instances gradually, a few pods at a time, it is the Kubernetes Deployment default and costs
  almost nothing extra, but both versions serve traffic during the rollout and rolling back is just another rollout.
  Blue green runs a complete second environment, I deploy and test green while blue serves users, then switch the router
  or service selector in one step. Rollback is instant because blue is still warm, but I pay for double capacity during
  the switch, and the database still has to work with both versions. Canary sends a small slice of real traffic, say five
  percent, to the new version, compares its error rate and latency against the stable version, and promotes in steps or
  rolls back automatically. For high traffic services that is the safest option, and I implement it with Argo Rollouts or
  Flagger on top of a service mesh or ingress that can split traffic by weight. My pipeline looks like this. On every pull
  request I build, run unit tests, integration tests with Testcontainers, static analysis and dependency and secret
  scanning. On merge I build one immutable, signed image and promote that same artifact through staging and production
  using GitOps. Staging runs smoke and contract tests, production uses a canary with automated analysis. Database
  migrations follow expand and contract so they are backward compatible, and feature flags separate deploying code from
  releasing a feature.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| Strategy | How it works | Rollback | Extra cost | Blast radius | Mixed versions live? |
|---|---|---|---|---|---|
| Recreate | stop all old, start all new | redeploy old (downtime) | none | 100%, plus downtime | no |
| Rolling | replace N pods at a time | another rolling update | ~`maxSurge` pods | grows gradually, unmeasured | yes |
| Blue-green | full parallel env, switch traffic at once | flip back, seconds | up to 2x during switch | 100% at switch | briefly, during switch |
| Canary | small % of traffic first, metric-gated steps | automated abort, seconds | small | 1-5% first | yes, by design |
| Shadow / dark launch | mirror traffic to new version, discard responses | n/a | full copy of load | 0% user impact | yes, invisible |

Deployment strategy limits **how much** damage a bad release can do and **how fast** you recover. The pipeline decides **how likely** a bad release is in the first place. Interviewers want both.

## Rolling update (Kubernetes default)

```yaml
apiVersion: apps/v1
kind: Deployment
spec:
  replicas: 10
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 25%          # up to 3 extra pods during rollout (rounded up)
      maxUnavailable: 0      # never drop below 10 ready pods
  minReadySeconds: 20        # pod must stay ready 20s before counting as available
  progressDeadlineSeconds: 600
```

Mechanics: the Deployment controller creates a new ReplicaSet and scales it up while scaling the old one down, gated by **readiness probes**. Defaults are 25% surge and 25% unavailable. `kubectl rollout undo` scales the previous ReplicaSet back up.

Weaknesses: no traffic-based analysis (a pod that is "ready" but returns 500s still proceeds), rollback is as slow as rollout, and both versions serve users throughout. Graceful shutdown matters: enable `server.shutdown=graceful` in Spring Boot and add a short `preStop` sleep so the endpoint is removed from load balancers before the JVM stops accepting requests.

## Blue-green

```mermaid
flowchart LR
  U[Users] --> LB["Router / Service selector"]
  LB -->|100%| B["Blue v1 (live)"]
  LB -. after switch .-> G["Green v2 (tested, warm)"]
  B --> DB[(Shared database)]
  G --> DB
```

Steps: deploy green alongside blue, run smoke tests against green's internal URL, warm caches and JIT, switch the selector or load-balancer target group, keep blue idle for a rollback window, then tear it down.

Strengths: instant, well-understood rollback; full testing of the exact production stack before exposure. Weaknesses: doubled capacity during the window, all users hit v2 at once, long-lived connections (WebSockets, gRPC streams) need draining, and the **shared database** must be compatible with both versions. Common implementations: two Kubernetes Deployments behind one Service whose selector changes, AWS CodeDeploy with ALB target groups, or Argo Rollouts' `blueGreen` strategy with `activeService` and `previewService`.

## Canary with automated analysis

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Rollout
metadata: { name: orders }
spec:
  replicas: 10
  strategy:
    canary:
      trafficRouting:
        istio: { virtualService: { name: orders-vs } }
      steps:
        - setWeight: 5
        - pause: { duration: 10m }
        - analysis: { templates: [ { templateName: success-rate } ] }
        - setWeight: 25
        - pause: { duration: 10m }
        - setWeight: 50
        - pause: { duration: 10m }
        # then 100%
---
apiVersion: argoproj.io/v1alpha1
kind: AnalysisTemplate
metadata: { name: success-rate }
spec:
  metrics:
    - name: success-rate
      interval: 1m
      failureLimit: 2
      successCondition: result[0] >= 0.99
      provider:
        prometheus:
          address: http://prometheus:9090
          query: |
            sum(rate(http_server_requests_seconds_count{app="orders",version="canary",status!~"5.."}[2m]))
            /
            sum(rate(http_server_requests_seconds_count{app="orders",version="canary"}[2m]))
```

Key design choices:

- **Traffic splitting**: with a mesh (Istio, Linkerd), Gateway API, or a capable ingress, weights are exact. Without one, the canary share equals the pod ratio, which is coarse.
- **Metrics**: error rate, p95/p99 latency, saturation, and a **business metric** (checkout success, payment approval rate). Compare canary against the stable baseline over the same window, not against a fixed threshold only.
- **Statistical power**: 5% of 20 requests per second is one request per second; ten minutes gives roughly 600 samples, which is enough for error-rate checks but weak for rare failures. Low-traffic services need longer steps or synthetic traffic.
- **Sticky routing**: header or cookie-based routing keeps a user on one version, avoiding flip-flopping UI or session issues.

## The database is the hard part

Every strategy except recreate has v1 and v2 running against the same schema. Use **expand and contract** (parallel change):

| Phase | Schema | App versions live |
|---|---|---|
| 1. Expand | add new column `email_normalized`, nullable | v1 |
| 2. Deploy v2 | v2 writes both columns, reads new with fallback | v1 + v2 |
| 3. Backfill | batch job fills old rows | v2 |
| 4. Switch reads | v3 reads only new column | v2 + v3 |
| 5. Contract | drop old column in a later release | v3 |

Flyway or Liquibase migrations run as a separate job (or init step) **before** the rollout, and every migration must be backward compatible with the currently running version. Never rename or drop a column in the same release that stops using it. The same rule applies to Kafka event schemas (backward-compatible Avro/Protobuf evolution via a schema registry) and REST contracts.

## Designing the CI/CD pipeline

```mermaid
flowchart LR
  PR[Pull request] --> CI["Build, unit tests, Testcontainers ITs, lint, SAST, SCA, secret scan"]
  CI --> REV[Code review + required checks]
  REV --> M[Merge to main]
  M --> IMG["Build image once, SBOM, sign, push by digest"]
  IMG --> GIT["GitOps: bump digest in env repo"]
  GIT --> STG["Staging: migrate, deploy, smoke + contract + e2e"]
  STG --> PROD["Production: migrate, canary 5-25-50-100 with analysis"]
  PROD --> OBS["Observe: SLOs, error budget, alerts"]
```

### Continuous integration (every PR, target under ~10 minutes)

- Compile, unit tests, mutation tests on critical modules if affordable.
- Integration tests with **Testcontainers** (real PostgreSQL, Kafka, Redis) rather than H2 or mocks.
- Consumer-driven contract tests (Pact or Spring Cloud Contract) for APIs between services.
- Static analysis (Error Prone, Sonar), formatting check, ArchUnit rules.
- Security: SAST, dependency scanning (OWASP Dependency-Check, Snyk, GitHub Dependabot), secret scanning, Dockerfile and IaC linting.
- Cache dependencies (Gradle build cache, Maven repo cache) to keep feedback fast.

### Continuous delivery (on merge)

- **Build once, promote the same artifact**. The image is built from one commit, tagged with the commit SHA, and deployed by **digest**. Rebuilding per environment breaks traceability.
- Generate an **SBOM**, sign the image (Sigstore cosign), and enforce signature verification at admission (Kyverno or similar).
- **GitOps** with Argo CD or Flux: the desired state of each environment lives in Git; promotion is a pull request that changes an image digest. Rollback is a revert with an audit trail.
- Environment config comes from ConfigMaps and a secret manager, never baked into the image.

### Release (decoupled from deploy)

- **Feature flags** (OpenFeature with a provider such as Unleash or LaunchDarkly) let you merge incomplete work dark, release to internal users, then a percentage of customers, and kill a feature without a deploy.
- Clean up flags after rollout, or they become permanent complexity.

### Metrics that tell you the pipeline is healthy

The four DORA metrics: deployment frequency, lead time for changes, change failure rate, and time to restore service. A canary strategy mainly improves change failure impact and time to restore; trunk-based development and fast CI improve lead time.

## Production story

A payments API used plain rolling updates. A release changed the timeout on a downstream fraud call from 2 seconds to 200 ms through a config typo. Readiness probes passed, so the rollout completed in four minutes and payment approvals dropped by a noticeable percentage across all traffic for about 25 minutes until someone correlated it with the deploy.

The follow-up introduced Argo Rollouts with a 5% canary step and an analysis template that checked not just HTTP 5xx but **payment approval rate** compared to the stable version. Two months later a similar regression was aborted automatically at the 5% step after the second failed measurement; total customer impact was a few minutes on a small slice of traffic. The team also added a config schema validation step to CI so the typo class would fail earlier.

## Common follow-ups

- **"Which would you choose?"** Canary for high-traffic, customer-facing services with good metrics; blue-green when you need a clean cutover (e.g. major runtime change) or a full pre-production verification on prod infrastructure; rolling for internal and low-risk services.
- **"How do you roll back a database migration?"** Usually you don't; you roll **forward**. Backward-compatible migrations mean the old app version keeps working, so app rollback is safe without touching the schema.
- **"Canary on a Kafka consumer?"** Traffic weights do not apply; use a separate consumer group on a mirrored topic (shadow), or route a subset of keys or tenants, and compare processing outcomes.
- **"How do you prevent a bad image reaching prod?"** Signed images, admission policies, required checks, environment protection rules with approvals for production.
- **"Monorepo pipelines?"** Build only affected modules (Gradle configuration cache, Nx/Bazel-style affected graphs), but still promote immutable artifacts.

## Pitfalls

- Rebuilding the image per environment ("works in staging" is meaningless then).
- Canary analysis on aggregate metrics where 5% of errors is lost in the noise of the 95%.
- Liveness/readiness probes that are green while the app returns errors.
- Breaking schema changes deployed together with the code that needs them.
- Using `latest` tags, which makes rollback and auditing impossible.
- Feature flags that never get removed.
- Manual production steps that are not in the pipeline and not in Git.
