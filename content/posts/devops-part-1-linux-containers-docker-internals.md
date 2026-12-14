---
title: "DevOps & SRE Playbook (Part 1): Linux Containers & Multi-Stage Dockerfiles"
excerpt: "How Linux namespaces, cgroups, and OverlayFS power Docker containers, plus lean multi-stage Java/Node builds running as non-root."
category: "devops"
tags:
  - docker
  - containers
  - linux
  - security
status: "published"
series: "DevOps & SRE Playbook"
part: 1
createdAt: "2026-12-03T04:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Containers are not mini-VMs. They are isolated Linux processes. Three things power them: **namespaces** (what a process can see), **cgroups** (how much CPU and RAM it can use), and **OverlayFS** layered images.

## What Actually Makes a Container?

A Virtual Machine runs a full guest OS kernel on top of a hypervisor. Containers are different. They all share the host Linux kernel. Here is what keeps them apart:
- **Linux Namespaces** control what each process can see (`PID`, `NET`, `MNT`, `IPC`, `UTS`, `USER`).
- **Control Groups (cgroups v2)** set hard limits on resources (`memory.max`, CPU quotas).
- **OverlayFS (Union Filesystem)** stacks read-only image layers that never change. On top sits one thin writable layer for the container.

```mermaid
flowchart LR
    Code["Source + Maven/NPM"] --> Stage1["Stage 1: Builder Image (JDK / Toolchain)"]
    Stage1 -->|"Copy compiled JAR only"| Stage2["Stage 2: Distroless / JRE Alpine Runtime"]
    Stage2 --> User["Run as Non-Root UID 1001"]
```

## Production Multi-Stage Dockerfile (Java Spring Boot)

Put the dependency layers before your application bytecode. Dependencies change less often, so CI builds can reuse the cached layers. Also, leave compilers and shells out of the final image:

```dockerfile
# Stage 1: Build
FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /app
COPY pom.xml .
COPY .mvn .mvn
COPY mvnw .
RUN ./mvnw dependency:go-offline
COPY src src
RUN ./mvnw package -DskipTests

# Stage 2: Minimal Runtime
FROM gcr.io/distroless/java21-debian12:nonroot
WORKDIR /app
COPY --from=build /app/target/app.jar app.jar
EXPOSE 8080
USER nonroot
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-jar", "app.jar"]
```

## Key Pitfalls & Takeaways

- **Never run as `root` inside containers**: Use `USER nonroot` (or a UID of `1000+`). If someone escapes the container, this limits the damage (the blast radius).
- **Keep `.dockerignore` clean**: Leave out `.git`, `node_modules`, and `target/`. This keeps the build context small.
- **Avoid `:latest` tags**: Pin exact base image digests or version tags. Then your builds are reproducible, and rollbacks are safe.

## Recommended Sources

- [Docker Docs — Multi-Stage Builds & Best Practices](https://docs.docker.com/build/building/multi-stage/)
- [GoogleContainerTools — Distroless Images](https://github.com/GoogleContainerTools/distroless)
