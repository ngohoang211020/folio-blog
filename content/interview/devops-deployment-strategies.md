---
title: Compare rolling, blue-green and canary deployments. How do you design a CI/CD pipeline?
topic: devops
kind: concept
difficulty: medium
tags: [cicd, deployment, canary, blue-green, rolling-update, argo-rollouts, gitops, feature-flags, flyway]
order: 30
spokenAnswer: >-
  A rolling update replaces instances step by step, a few pods at a time. It is the Kubernetes Deployment default, and
  it costs almost nothing extra. But both versions serve traffic during the rollout, and a rollback is just another
  rollout. Blue green runs a complete second environment. I deploy and test green while blue serves users. Then I
  switch the router or service selector in one step. Rollback is instant, because blue is still warm. But I pay for
  double capacity during the switch. And the database still has to work with both versions. Canary sends a small slice
  of real traffic, say five percent, to the new version. It compares the error rate and latency against the stable
  version. Then it promotes in steps, or rolls back automatically. For high traffic services, that is the safest
  option. I build it with Argo Rollouts or Flagger, on top of a service mesh or ingress that can split traffic by
  weight. My pipeline looks like this. On every pull request, I build and run unit tests, integration tests with
  Testcontainers, static analysis, and dependency and secret scanning. On merge, I build one immutable, signed image. I
  promote that same artifact through staging and production using GitOps. Staging runs smoke and contract tests.
  Production uses a canary with automated analysis. Database migrations follow expand and contract, so they are
  backward compatible. And feature flags separate deploying code from releasing a feature.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

| Strategy | How it works | Rollback | Extra cost | Blast radius | Mixed versions live? |
|---|---|---|---|---|---|
| Recreate | stop all old pods, start all new ones | redeploy the old one (downtime) | none | 100%, plus downtime | no |
| Rolling | replace N pods at a time | another rolling update | ~`maxSurge` pods | grows step by step, not measured | yes |
| Blue-green | a full parallel env, switch all traffic at once | flip back, in seconds | up to 2x during the switch | 100% at the switch | briefly, during the switch |
| Canary | a small % of traffic first, steps gated by metrics | automatic abort, in seconds | small | 1-5% first | yes, by design |
| Shadow / dark launch | mirror traffic to the new version, throw away its responses | n/a | a full copy of the load | 0% user impact | yes, but invisible |

The deployment strategy limits **how much** damage a bad release can do, and **how fast** you recover. The pipeline decides **how likely** a bad release is in the first place. Interviewers want to hear about both.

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

How it works: the Deployment controller creates a new ReplicaSet. It scales the new one up while it scales the old one down. **Readiness probes** gate each step. The defaults are 25% surge and 25% unavailable. `kubectl rollout undo` scales the previous ReplicaSet back up.

The weak spots: there is no traffic-based analysis. A pod that is "ready" but returns 500s still moves forward. Rollback is as slow as rollout. And both versions serve users the whole time. Graceful shutdown matters here. Turn on `server.shutdown=graceful` in Spring Boot, and add a short `preStop` sleep. That way, the endpoint leaves the load balancers before the JVM stops accepting requests.

## Blue-green

```mermaid
flowchart LR
  U[Users] --> LB["Router / Service selector"]
  LB -->|100%| B["Blue v1 (live)"]
  LB -. after switch .-> G["Green v2 (tested, warm)"]
  B --> DB[(Shared database)]
  G --> DB
```

The steps: deploy green next to blue. Run smoke tests against green's internal URL. Warm up caches and the JIT. Switch the selector or the load-balancer target group. Keep blue idle for a rollback window. Then tear it down.

The strengths: rollback is instant and well understood. And you fully test the exact production stack before any user sees it. The weaknesses: you double capacity during the window. All users hit v2 at once. Long-lived connections (WebSockets, gRPC streams) need draining. And the **shared database** must work with both versions. Common ways to build it: two Kubernetes Deployments behind one Service whose selector changes, AWS CodeDeploy with ALB target groups, or the Argo Rollouts `blueGreen` strategy with `activeService` and `previewService`.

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

The key design choices:

- **Traffic splitting**: with a mesh (Istio, Linkerd), Gateway API, or a capable ingress, the weights are exact. Without one, the canary share equals the pod ratio, which is coarse.
- **Metrics**: error rate, p95/p99 latency, saturation, and a **business metric** (checkout success, payment approval rate). Compare the canary against the stable baseline over the same time window. Don't rely only on a fixed threshold.
- **Statistical power**: 5% of 20 requests per second is one request per second. Ten minutes gives you about 600 samples. That is enough for error-rate checks, but weak for rare failures. Low-traffic services need longer steps or synthetic traffic.
- **Sticky routing**: routing by header or cookie keeps a user on one version. This avoids a UI that flips back and forth, and session issues.

## The database is the hard part

With every strategy except recreate, v1 and v2 run against the same schema. So use **expand and contract** (also called parallel change):

| Phase | Schema | App versions live |
|---|---|---|
| 1. Expand | add a new nullable column `email_normalized` | v1 |
| 2. Deploy v2 | v2 writes both columns, reads the new one with a fallback | v1 + v2 |
| 3. Backfill | a batch job fills the old rows | v2 |
| 4. Switch reads | v3 reads only the new column | v2 + v3 |
| 5. Contract | drop the old column in a later release | v3 |

Flyway or Liquibase migrations run as a separate job (or an init step) **before** the rollout. Every migration must be backward compatible with the version that is running right now. Never rename or drop a column in the same release that stops using it. The same rule applies to Kafka event schemas (backward-compatible Avro/Protobuf evolution via a schema registry) and to REST contracts.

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

- Compile and run unit tests. Add mutation tests on critical modules if you can afford them.
- Run integration tests with **Testcontainers** (real PostgreSQL, Kafka, Redis) instead of H2 or mocks.
- Use consumer-driven contract tests (Pact or Spring Cloud Contract) for APIs between services.
- Run static analysis (Error Prone, Sonar), a formatting check, and ArchUnit rules.
- Security: SAST, dependency scanning (OWASP Dependency-Check, Snyk, GitHub Dependabot), secret scanning, and Dockerfile and IaC linting.
- Cache dependencies (Gradle build cache, Maven repo cache) to keep feedback fast.

### Continuous delivery (on merge)

- **Build once, promote the same artifact.** The image is built from one commit, tagged with the commit SHA, and deployed by **digest**. If you rebuild per environment, you lose traceability.
- Generate an **SBOM**, sign the image (Sigstore cosign), and check the signature at admission (Kyverno or similar).
- **GitOps** with Argo CD or Flux: the desired state of each environment lives in Git. Promotion is a pull request that changes an image digest. Rollback is a revert, with an audit trail.
- Environment config comes from ConfigMaps and a secret manager. Never bake it into the image.

### Release (decoupled from deploy)

- **Feature flags** (OpenFeature with a provider such as Unleash or LaunchDarkly) let you merge unfinished work in a hidden state. Then you release it to internal users, then to a percentage of customers. And you can kill a feature without a deploy.
- Clean up flags after the rollout. If you don't, they become permanent complexity.

### Metrics that tell you the pipeline is healthy

The four DORA metrics are deployment frequency, lead time for changes, change failure rate, and time to restore service. A canary strategy mainly reduces the impact of failed changes and the time to restore. Trunk-based development and fast CI improve lead time.

## Production story

A payments API used plain rolling updates. One release had a config typo that changed the timeout on a downstream fraud call from 2 seconds to 200 ms. The readiness probes passed. So the rollout finished in four minutes. Payment approvals then dropped by a noticeable percentage across all traffic for about 25 minutes, until someone linked it to the deploy.

As a follow-up, the team introduced Argo Rollouts with a 5% canary step. They added an analysis template that checked not just HTTP 5xx, but also the **payment approval rate** compared to the stable version. Two months later, a similar regression was aborted automatically at the 5% step, after the second failed measurement. The total customer impact was a few minutes, on a small slice of traffic. The team also added a config schema validation step to CI, so this kind of typo would fail earlier.

## Common follow-ups

- **"Which would you choose?"** Canary for high-traffic, customer-facing services with good metrics. Blue-green when you need a clean cutover (for example, a major runtime change), or a full pre-production check on prod infrastructure. Rolling for internal and low-risk services.
- **"How do you roll back a database migration?"** Usually you don't. You roll **forward**. Backward-compatible migrations mean the old app version keeps working. So an app rollback is safe without touching the schema.
- **"Canary on a Kafka consumer?"** Traffic weights do not apply here. Use a separate consumer group on a mirrored topic (shadow), or route a subset of keys or tenants. Then compare the processing results.
- **"How do you stop a bad image from reaching prod?"** Signed images, admission policies, required checks, and environment protection rules with approvals for production.
- **"Monorepo pipelines?"** Build only the affected modules (Gradle configuration cache, Nx/Bazel-style affected graphs). But still promote immutable artifacts.

## Pitfalls

- Rebuilding the image per environment (then "works in staging" means nothing).
- Canary analysis on combined metrics, where 5% of errors gets lost in the noise of the other 95%.
- Liveness/readiness probes that stay green while the app returns errors.
- Breaking schema changes deployed together with the code that needs them.
- Using `latest` tags, which makes rollback and auditing impossible.
- Feature flags that never get removed.
- Manual production steps that are not in the pipeline and not in Git.
