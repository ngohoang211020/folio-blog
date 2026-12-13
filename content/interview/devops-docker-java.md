---
title: How do you build a production-ready Docker image for a Spring Boot app?
topic: devops
kind: concept
difficulty: easy
tags: [docker, containers, jvm]
order: 10
spokenAnswer: >-
  I use a multi-stage build: compile with Maven or Gradle in a JDK image, then copy only the artifact into a slim JRE
  runtime image, like Eclipse Temurin JRE or a distroless Java image. Spring Boot's layered jars let me copy dependencies,
  snapshot dependencies and application code as separate layers, so a code change doesn't invalidate the large dependency
  layer and pushes are fast. The container runs as a non-root user, uses exec-form entrypoint so the JVM gets SIGTERM, and
  sets memory with MaxRAMPercentage instead of a fixed Xmx. I pin base image versions, scan images for CVEs in CI, and add
  no secrets to the image. Buildpacks with spring-boot build-image are a good alternative that does most of this for you.
createdAt: 2026-12-13T00:00:00.000Z
---

```dockerfile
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
