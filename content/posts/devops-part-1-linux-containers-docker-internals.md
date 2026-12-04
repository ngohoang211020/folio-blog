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
> **TL;DR:** Containers are isolated Linux processes—not mini-VMs—powered by **namespaces** (what a process sees), **cgroups** (how much CPU/RAM it can use), and **OverlayFS** layered images.

## What Actually Makes a Container?

Unlike Virtual Machines that run a full guest OS kernel over a hypervisor, containers share the host Linux kernel:
- **Linux Namespaces** isolate visibility (`PID`, `NET`, `MNT`, `IPC`, `UTS`, `USER`).
- **Control Groups (cgroups v2)** enforce resource ceilings (`memory.max`, CPU quotas).
- **OverlayFS (Union Filesystem)** stacks immutable read-only image layers beneath one thin writable container layer.

```mermaid
flowchart LR
    Code["Source + Maven/NPM"] --> Stage1["Stage 1: Builder Image (JDK / Toolchain)"]
    Stage1 -->|"Copy compiled JAR only"| Stage2["Stage 2: Distroless / JRE Alpine Runtime"]
    Stage2 --> User["Run as Non-Root UID 1001"]
```

## Production Multi-Stage Dockerfile (Java Spring Boot)

Layer dependencies before application bytecode so CI builds reuse cached layers, and drop compilers/shells from the final image:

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

- **Never run as `root` inside containers**: Use `USER nonroot` (or UID `1000+`) to cut blast radius on container escapes.
- **Keep `.dockerignore` clean**: Exclude `.git`, `node_modules`, and `target/` so build contexts stay tiny.
- **Avoid `:latest` tags**: Pin explicit base digests or version tags for reproducible rollbacks.

## Recommended Sources

- [Docker Docs — Multi-Stage Builds & Best Practices](https://docs.docker.com/build/building/multi-stage/)
- [GoogleContainerTools — Distroless Images](https://github.com/GoogleContainerTools/distroless)
