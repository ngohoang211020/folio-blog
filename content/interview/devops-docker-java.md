---
title: How do you build a production-ready Docker image for a Spring Boot app?
topic: devops
kind: concept
difficulty: easy
tags: [docker, containers, jvm, spring-boot, buildpacks, security, kubernetes]
order: 10
spokenAnswer: >-
  I use a multi-stage build. The first stage uses a full JDK image to run Maven or Gradle and produce the jar.
  Dependency resolution runs in its own step, so the cache survives code changes. The final stage copies only what is
  needed into a small runtime image, like an Eclipse Temurin JRE or a distroless Java image. So there is no compiler,
  no build tool, and fewer packages for attackers or CVE scanners to find. Spring Boot's layered jar support lets me
  put dependencies, the loader, snapshot dependencies, and my app code into separate Docker layers. So a code change
  only rebuilds and pushes a few hundred kilobytes, not the whole dependency layer. The container runs as a non-root
  user. It uses the exec form of ENTRYPOINT, so the JVM is PID 1 and gets SIGTERM for a graceful shutdown. It sizes
  memory with MaxRAMPercentage instead of a fixed Xmx, so it follows the container limit. I pin the base image by
  version or digest. I scan the image for CVEs in CI. And I never bake secrets into the image. They come from the
  orchestrator at runtime. For health, I use the Spring Boot Actuator liveness and readiness endpoints, wired into
  Kubernetes probes. If the team does not want to maintain a Dockerfile, Cloud Native Buildpacks with spring boot
  build image do most of this for you, including layering and memory calculation.
createdAt: 2026-12-13T00:00:00.000Z
updatedAt: 2026-12-13T17:00:00.000Z
---

## TL;DR

A production image is **small, layered, reproducible, non-root, signal-aware, memory-aware, and scanned**. In practice, that means: a multi-stage build, a JRE or distroless runtime, Spring Boot layered jar extraction, an exec-form entrypoint, `MaxRAMPercentage`, pinned base images, CVE scanning in CI, and no secrets inside. Add graceful shutdown and Actuator probes on top. Buildpacks are a solid alternative to a hand-written Dockerfile.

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

A few details:

- `-Djarmode=tools ... extract --layers --launcher` is the Spring Boot 3.3+ syntax. Older 3.x versions used `-Djarmode=layertools -jar app.jar extract`. Without `--launcher`, you get a plain extracted layout that you start with `java -jar app.jar`. That layout also works with CDS.
- `org.springframework.boot.loader.launch.JarLauncher` is the class name since Spring Boot 3.2. It moved from `org.springframework.boot.loader.JarLauncher`.
- Cache mounts (`RUN --mount=type=cache`) need BuildKit. BuildKit is the default in modern Docker.
- Run the tests in the CI pipeline before the image build, or in a separate stage. Don't just skip them forever without anyone noticing.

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

Docker caches and registries deduplicate by layer digest. Now say you copy a fat jar as one layer. Then every commit makes a new 100+ MB layer. You must build it, push it, store it, and pull it on every node. With layered extraction, a typical commit changes only the top layer. So pushes and node pulls take seconds, and registry storage stays flat.

## Runtime concerns, one by one

### PID 1 and signals

```dockerfile
ENTRYPOINT ["java", "-jar", "app.jar"]      # exec form: java is PID 1, receives SIGTERM
ENTRYPOINT java -jar app.jar                 # shell form: /bin/sh is PID 1, may not forward SIGTERM
```

With the shell form, the SIGTERM from Kubernetes goes to the shell. After `terminationGracePeriodSeconds` (30 s by default), the pod gets SIGKILL, and in-flight requests are cut off. If you need a wrapper script, end it with `exec java ...`. Then add Spring's graceful shutdown:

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

Endpoint removal and SIGTERM happen at the same time. So add a short `preStop` sleep (5-10 s). It stops requests from arriving at a pod that is already shutting down.

### Memory and CPU

- The JVM is container-aware (cgroup v1 and v2 since JDK 15 / 11.0.16 / 8u372). But the default max heap is only 25% of the limit. Set `MaxRAMPercentage` (70-75%) or an explicit `-Xmx`.
- Leave room for metaspace, thread stacks, direct buffers, and the code cache. Never set the heap equal to the container limit.
- `ExitOnOutOfMemoryError` makes the pod restart cleanly, instead of limping along in a broken state.
- With CPU limits below 2 cores, the JVM picks Serial GC and a tiny common pool. Set the GC explicitly. And consider `-XX:ActiveProcessorCount` if limits and requests differ.

### Security

| Practice | Why | How |
|---|---|---|
| Non-root user | a container escape or RCE gets fewer privileges | `USER 1001`, Kubernetes `runAsNonRoot: true` |
| Read-only root FS | attackers cannot drop binaries | `readOnlyRootFilesystem: true`, mount `/tmp` as `emptyDir` |
| Minimal base (JRE, distroless, or a jlink custom runtime) | fewer packages = fewer CVEs | `gcr.io/distroless/java21-debian12`, or `jlink --add-modules ...` |
| Pinned versions / digests | reproducible builds, no surprise updates | `image@sha256:...`, with Renovate/Dependabot to bump them |
| CVE scanning | catch vulnerable OS packages and jars | Trivy or Grype in CI, fail on high/critical when a fix exists |
| No secrets in the image | layers live forever; anyone with pull access can read them | env vars or mounted secrets from Vault / Kubernetes Secrets at runtime; BuildKit `--mount=type=secret` for build-time tokens |
| SBOM and signing | supply-chain traceability | `syft`, `cosign sign`, CycloneDX Maven plugin |
| `.dockerignore` | keep `.git`, `target/`, and local `.env` out of the build context | an explicit ignore list |

The trade-off of distroless: there is no shell. So for debugging, `kubectl exec` won't help, and you need `kubectl debug` with an ephemeral container. For that reason, many teams use a JRE image on Ubuntu and accept a slightly larger attack surface.

## Alternative: Buildpacks

```bash
./mvnw spring-boot:build-image -Dspring-boot.build-image.imageName=registry.example.com/orders:1.4.2
```

Paketo buildpacks produce a layered, non-root image. It comes with a **memory calculator**. At startup, it sets `-Xmx`, metaspace, thread stack, and direct memory from the container limit. You also get optional CDS and native image support.

| | Hand-written Dockerfile | Buildpacks |
|---|---|---|
| Control | full | opinionated, configurable via env |
| Effort | you maintain the best practices | the platform team maintains the builder |
| Base image patching | rebuild each app | `rebase` swaps the OS layer without a rebuild |
| Learning curve | needs Docker knowledge | low |
| Exotic needs (native libs, custom agents) | easy | possible via extra buildpacks |

## Startup and size options

| Option | Image size | Startup | Trade-off |
|---|---|---|---|
| JRE image + layered jar | ~200-300 MB | seconds | the default, and the simplest |
| `jlink` custom runtime | ~100-150 MB | seconds | you must list the modules (`jdeps` helps) |
| CDS / AOT cache baked into the image | + archive size | noticeably faster | needs a training run during the build, and the same JDK at runtime |
| GraalVM native image | ~70-150 MB | tens of ms | long builds, reflection config, lower peak throughput |

## Production story

A team's CI built a 380 MB fat-jar image on `openjdk:17` for every commit. That tag was deprecated and unpinned. Deploys across 40 nodes took several minutes, because each node pulled a new 150 MB layer. A security audit flagged hundreds of OS CVEs from the full JDK image. They also used a shell-form `ENTRYPOINT`, so every rollout cut off ~1% of requests mid-flight. Here is what they changed. A multi-stage build with `eclipse-temurin:21-jre`. Layered extraction. A pinned digest that Renovate bumps. An exec-form entrypoint. Graceful shutdown and a `preStop` sleep. The results: pushed data per commit fell to under 1 MB. Deploy time dropped by about two thirds. The error spike during rollouts went away. And critical CVEs dropped to zero.

## Common follow-ups

- **"Alpine images?"** Alpine uses musl libc. Temurin ships Alpine builds, but some native libraries and profilers behave differently. Smaller is not always worth the debugging cost.
- **"How do you pass JVM options?"** Use `JAVA_TOOL_OPTIONS`, which the JVM picks up automatically and logs. Or use `JDK_JAVA_OPTIONS`, which only the `java` launcher reads. Avoid baking environment-specific values into the image.
- **"Should the image run tests?"** CI should. The Dockerfile should build an artifact that already passed. Testcontainers-based tests need Docker access, which build stages usually don't have.
- **"Jib?"** Google's Jib builds layered images from Maven/Gradle without a Docker daemon. It is a good option for CI without Docker-in-Docker.
- **"How do you debug inside distroless?"** Run `kubectl debug -it <pod> --image=eclipse-temurin:21-jdk --target=app`. Then run `jcmd` against the shared process namespace.

## Pitfalls

- A single-stage build that ships Maven, the JDK, and the source code.
- Copying the fat jar as one layer.
- A shell-form entrypoint without `exec`.
- `-Xmx` equal to the container memory limit, or no memory setting at all (the 25% default).
- `latest` tags and unpinned base images.
- Secrets in `ENV`, `ARG`, or copied config files.
- Running as root because "it is just a container".
