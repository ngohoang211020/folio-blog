---
title: Design a highly available Spring Boot service on AWS.
topic: aws
kind: concept
difficulty: medium
tags: [aws, high-availability, architecture]
order: 10
spokenAnswer: >-
  I'd deploy across at least three availability zones in one region. Traffic enters through Route 53 and CloudFront if
  there's cacheable content, then an Application Load Balancer with AWS WAF. The service runs as containers on ECS
  Fargate or EKS, in private subnets, with tasks spread across zones and autoscaling on CPU or request count. Data lives in
  RDS or Aurora with Multi-AZ for automatic failover, read replicas for reads, and ElastiCache Redis in cluster mode.
  Async work goes through SQS or MSK. Secrets come from Secrets Manager, config from Parameter Store, and IAM roles per
  task instead of access keys. Observability with CloudWatch or OpenTelemetry to a managed backend. For disaster recovery
  I'd define RTO and RPO first, then choose backups, pilot light, or a warm standby in a second region.
createdAt: 2026-12-13T00:00:00.000Z
---

```mermaid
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
