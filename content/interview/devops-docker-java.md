---
title: How do you build a production-ready Docker image for a Spring Boot app?
topic: devops
kind: concept
difficulty: easy
tags: [docker, containers, jvm, spring-boot, buildpacks, security, kubernetes]
order: 10
spokenAnswer: >-
  I use a multi-stage build. The first stage uses a full JDK image to run Maven or Gradle and produce the jar, with
  dependency resolution in its own step so the cache survives code changes. The final stage copies only what is needed
  into a small runtime image, like an Eclipse Temurin JRE or a distroless Java image, so there is no compiler, no
  build tool and fewer packages for attackers or CVE scanners to find. Spring Boot's layered jar support lets me
  extract dependencies, the loader, snapshot dependencies and my application code into separate Docker layers, so a
  code change only rebuilds and pushes a few hundred kilobytes instead of the whole dependency layer. The container
  runs as a non-root user, uses the exec form of ENTRYPOINT so the JVM is PID 1 and receives SIGTERM for graceful
  shutdown, and sizes memory with MaxRAMPercentage instead of a fixed Xmx so it follows the container limit. I pin
  the base image by version or digest, scan the image for CVEs in CI, and never bake secrets into the image; they come
  from the orchestrator at runtime. For health I rely on Spring Boot Actuator liveness and readiness endpoints wired
  into Kubernetes probes. If the team does not want to maintain a Dockerfile, Cloud Native Buildpacks with
  spring-boot build-image do most of this automatically, including layering and memory calculation.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A production image is **small, layered, reproducible, non-root, signal-aware, memory-aware and scanned**. Concretely: multi-stage build, JRE or distroless runtime, Spring Boot layered jar extraction, exec-form entrypoint, `MaxRAMPercentage`, pinned base images, CVE scanning in CI, no secrets inside, plus graceful shutdown and Actuator probes. Buildpacks are a solid alternative to a hand-written Dockerfile.

## The Dockerfile

```dockerfile
# syntax=docker/dockerfile:1.7
# ---------- build stage ----------
FROM eclipse-temurin:21-jdk AS build
WORKDIR /src

# 1) Resolve dependencies first: this layer is cached until pom.xml changes
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN --mount=type=cache,target=/root/.m2 ./mvnw -q dependency:go-offline

# 2) Then compile the code
COPY src/ src/
RUN --mount=type=cache,target=/root/.m2 ./mvnw -q -DskipTests package \
 && cp target/*.jar app.jar \
 && java -Djarmode=tools -jar app.jar extract --layers --launcher --destination /layers

# ---------- runtime stage ----------
FROM eclipse-temurin:21-jre-noble
# (pin by digest in real pipelines: eclipse-temurin:21-jre-noble@sha256:...)
RUN groupadd --system --gid 1001 app && useradd --system --uid 1001 --gid app app
WORKDIR /app

# Least-frequently-changing layers first
COPY --from=build /layers/dependencies/ ./
COPY --from=build /layers/spring-boot-loader/ ./
COPY --from=build /layers/snapshot-dependencies/ ./
COPY --from=build /layers/application/ ./

USER 1001:1001
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError -XX:+UseG1GC"
EXPOSE 8080
ENTRYPOINT ["java", "org.springframework.boot.loader.launch.JarLauncher"]
```

Notes on details:

- `-Djarmode=tools ... extract --layers --launcher` is the Spring Boot 3.3+ syntax. Older 3.x used `-Djarmode=layertools -jar app.jar extract`. Without `--launcher` you get a plain extracted layout started with `java -jar app.jar`, which also works with CDS.
- `org.springframework.boot.loader.launch.JarLauncher` is the Spring Boot 3.2+ class name (it moved from `org.springframework.boot.loader.JarLauncher`).
- Cache mounts (`RUN --mount=type=cache`) need BuildKit, which is the default in modern Docker.
- Run tests in the CI pipeline before the image build, or in a separate stage, not silently skipped forever.

## Why layers matter

```mermaid
flowchart TB
    subgraph Image["Runtime image layers (bottom = most stable)"]
        B["Base: OS + JRE ~ 80-200 MB, changes monthly"]
        D["dependencies ~ 50-150 MB, changes when pom changes"]
        L["spring-boot-loader ~ 0.5 MB"]
        S["snapshot-dependencies, internal SNAPSHOT libs"]
        A["application: your classes and resources, under a few MB, changes every commit"]
    end
    B --> D --> L --> S --> A
```

Docker caches and registries deduplicate by layer digest. With a fat jar copied as one layer, every commit produces a new 100+ MB layer to build, push, store and pull on every node. With layered extraction, a typical commit changes only the top layer, so pushes and node pulls take seconds and registry storage stays flat.

## Runtime concerns, one by one

### PID 1 and signals

```dockerfile
ENTRYPOINT ["java", "-jar", "app.jar"]      # exec form: java is PID 1, receives SIGTERM
ENTRYPOINT java -jar app.jar                 # shell form: /bin/sh is PID 1, may not forward SIGTERM
```

With shell form, Kubernetes' SIGTERM goes to the shell; after `terminationGracePeriodSeconds` (30 s default) the pod gets SIGKILL and in-flight requests are cut. If you need a wrapper script, end it with `exec java ...`. Add Spring's graceful shutdown:

```yaml
server:
  shutdown: graceful                    # default since Spring Boot 3.4; explicit for older versions
spring:
  lifecycle:
    timeout-per-shutdown-phase: 20s     # keep below the pod's termination grace period
management:
  endpoint:
    health:
      probes:
        enabled: true                   # /actuator/health/liveness and /readiness
```

```mermaid
sequenceDiagram
    participant K as Kubernetes
    participant P as Pod (JVM PID 1)
    participant LB as Service endpoints
    K->>LB: remove pod from endpoints
    K->>P: SIGTERM (after preStop, if any)
    P->>P: readiness DOWN, stop accepting new requests
    P->>P: finish in-flight requests (up to 20s)
    P->>P: close pools, flush Kafka producer, exit 0
    Note over K,P: SIGKILL only if still alive after terminationGracePeriodSeconds
```

Because endpoint removal and SIGTERM happen in parallel, a short `preStop` sleep (5-10 s) avoids requests arriving at a pod that is already shutting down.

### Memory and CPU

- The JVM is container-aware (cgroup v1 and v2 since JDK 15 / 11.0.16 / 8u372). Default max heap is only 25% of the limit; set `MaxRAMPercentage` (70-75%) or explicit `-Xmx`.
- Leave room for metaspace, thread stacks, direct buffers, code cache: never set heap equal to the container limit.
- `ExitOnOutOfMemoryError` makes the pod restart cleanly rather than limp along in a broken state.
- CPU limits below 2 cores make the JVM choose Serial GC and a tiny common pool; set the GC explicitly and consider `-XX:ActiveProcessorCount` if limits and requests differ.

### Security

| Practice | Why | How |
|---|---|---|
| Non-root user | Container escape or RCE gets fewer privileges | `USER 1001`, Kubernetes `runAsNonRoot: true` |
| Read-only root FS | Attackers cannot drop binaries | `readOnlyRootFilesystem: true`, mount `/tmp` as `emptyDir` |
| Minimal base (JRE, distroless, or jlink custom runtime) | Fewer packages = fewer CVEs | `gcr.io/distroless/java21-debian12`, or `jlink --add-modules ...` |
| Pinned versions / digests | Reproducible builds, no surprise updates | `image@sha256:...`, Renovate/Dependabot to bump |
| CVE scanning | Catch vulnerable OS packages and jars | Trivy or Grype in CI, fail on high/critical with a fix available |
| No secrets in image | Layers are forever; anyone with pull access can read them | env vars or mounted secrets from Vault / Kubernetes Secrets at runtime; BuildKit `--mount=type=secret` for build-time tokens |
| SBOM and signing | Supply-chain traceability | `syft`, `cosign sign`, CycloneDX Maven plugin |
| `.dockerignore` | Keep `.git`, `target/`, local `.env` out of the context | explicit ignore list |

Trade-off of distroless: no shell, so `kubectl exec` debugging needs `kubectl debug` with an ephemeral container. Many teams use a JRE image on Ubuntu for that reason and accept a slightly larger attack surface.

## Alternative: Buildpacks

```bash
./mvnw spring-boot:build-image -Dspring-boot.build-image.imageName=registry.example.com/orders:1.4.2
```

Paketo buildpacks produce a layered, non-root image with a **memory calculator** that sets `-Xmx`, metaspace, thread stack and direct memory from the container limit at startup, plus optional CDS and native image support.

| | Hand-written Dockerfile | Buildpacks |
|---|---|---|
| Control | full | opinionated, configurable via env |
| Effort | you maintain best practices | platform team maintains builder |
| Base image patching | rebuild per app | `rebase` swaps the OS layer without rebuilding |
| Learning curve | Docker knowledge | low |
| Exotic needs (native libs, custom agents) | easy | possible via extra buildpacks |

## Startup and size options

| Option | Image size | Startup | Trade-off |
|---|---|---|---|
| JRE image + layered jar | ~200-300 MB | seconds | default, simplest |
| `jlink` custom runtime | ~100-150 MB | seconds | must list modules (`jdeps` helps) |
| CDS / AOT cache baked into image | + archive size | noticeably faster | training run during build, same JDK at runtime |
| GraalVM native image | ~70-150 MB | tens of ms | long builds, reflection config, lower peak throughput |

## Production story

A team's CI built a 380 MB fat-jar image on `openjdk:17` (a deprecated, unpinned tag) for every commit. Deploys across 40 nodes took several minutes because each node pulled a new 150 MB layer, and a security audit flagged hundreds of OS CVEs from the full JDK image. They also had shell-form `ENTRYPOINT`, so every rollout cut ~1% of requests mid-flight. Switching to a multi-stage build with `eclipse-temurin:21-jre`, layered extraction, a pinned digest bumped by Renovate, exec-form entrypoint, graceful shutdown and a `preStop` sleep reduced per-commit pushed data to under 1 MB, cut deploy time by about two thirds, removed the error spike during rollouts, and dropped critical CVEs to zero.

## Common follow-ups

- **"Alpine images?"** Alpine uses musl libc; Temurin ships Alpine builds, but some native libraries and profilers behave differently. Smaller is not always worth the debugging cost.
- **"How do you pass JVM options?"** `JAVA_TOOL_OPTIONS` (picked up by the JVM automatically and logged), or `JDK_JAVA_OPTIONS` for the `java` launcher only. Avoid baking environment-specific values into the image.
- **"Should the image run tests?"** CI should; the Dockerfile should build an artifact that already passed. Testcontainers-based tests need Docker access that build stages usually lack.
- **"Jib?"** Google's Jib builds layered images from Maven/Gradle without a Docker daemon, a good option for CI without Docker-in-Docker.
- **"How do you debug inside distroless?"** `kubectl debug -it <pod> --image=eclipse-temurin:21-jdk --target=app` and run `jcmd` against the shared process namespace.

## Pitfalls

- Single-stage build shipping Maven, the JDK and source code.
- Copying the fat jar as one layer.
- Shell-form entrypoint without `exec`.
- `-Xmx` equal to the container memory limit, or no memory setting at all (25% default).
- `latest` tags and unpinned bases.
- Secrets in `ENV`, `ARG` or copied config files.
- Running as root because "it is just a container".
