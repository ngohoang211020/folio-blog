---
title: When would you choose AWS Lambda over ECS/EKS for a Java workload?
topic: aws
kind: concept
difficulty: medium
tags: [aws, serverless, lambda]
order: 30
spokenAnswer: >-
  Lambda fits event-driven, spiky or low-volume workloads: S3 triggers, SQS consumers, scheduled jobs, webhooks. You pay
  per invocation, scale to zero, and don't manage servers. The trade-offs for Java are cold starts, which I reduce with
  SnapStart, a small dependency footprint or GraalVM native images; a fifteen-minute limit; and concurrency that can
  overwhelm a relational database, so I'd use RDS Proxy. For steady, high-throughput APIs with long-lived connections,
  connection pools, or heavy frameworks like full Spring, containers on ECS or EKS are cheaper and more predictable. In
  practice I often mix them: the core API on containers, and Lambdas for glue code, async processing and scheduled tasks.
createdAt: 2026-12-13T00:00:00.000Z
---

| | Lambda | ECS Fargate / EKS |
|---|---|---|
| Scaling | per request, to zero | tasks/pods, min ≥ 1 |
| Cost model | per invocation × duration | per vCPU/GB-hour |
| Max duration | 15 min | unlimited |
| Java cold start | 1–5 s (SnapStart / native → ~200 ms) | none after warm-up |
| DB connections | bursty → **RDS Proxy** | stable pools |
| Best for | events, glue, spiky/low traffic | steady APIs, long-running, heavy frameworks |

**Break-even:** above sustained moderate traffic, containers are usually cheaper. Watch Lambda concurrency limits and reserved concurrency to protect downstreams.
