---
title: "Cloud & Kubernetes Infrastructure (Part 4): Cloud Security, VPCs, IAM, Secrets & DR"
excerpt: "Defense-in-depth for cloud infrastructure: VPC public/private subnet segmentation, least-privilege IAM, Vault/KMS secret rotation, and RPO/RTO planning."
category: "infra"
tags:
  - cloud-security
  - vpc
  - iam
  - disaster-recovery
status: "published"
series: "Cloud & Kubernetes Infrastructure"
part: 4
createdAt: "2026-12-03T05:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Place databases and compute pods inside **private subnets**, eliminate static long-lived API keys via workload IAM identity (IRSA / Workload Identity), and test backups against concrete **RPO** and **RTO** targets.

## Network Segmentation & Least-Privilege Identity

- **VPC Subnet Tiering**: Only Edge Load Balancers and NAT Gateways sit in **public subnets**. Application Kubernetes nodes sit in **private subnets**, and managed databases sit in **isolated subnets** with zero direct internet ingress.
- **Workload Identity over Static Keys**: On EKS/GKE, bind Kubernetes `ServiceAccount` tokens directly to scoped cloud IAM roles (AWS IRSA / GCP Workload Identity Federation) instead of storing `AWS_SECRET_ACCESS_KEY` inside `.env` files.
- **Secrets Management**: Store credentials in AWS Secrets Manager / GCP Secret Manager / HashiCorp Vault and sync into pods via External Secrets Operator or CSI drivers—never commit secrets to Git.

```mermaid
flowchart LR
    Internet["Internet"] --> Pub["Public Subnet: ALB / NAT Gateway"]
    Pub --> Priv["Private Subnet: App Pods (IAM Role)"]
    Priv --> Iso["Isolated Subnet: PostgreSQL / Redis (KMS Encrypted)"]
```

## Disaster Recovery: RPO vs RTO

| Metric | Question Answered | Typical Pattern |
| :--- | :--- | :--- |
| **RPO (Recovery Point Objective)** | How much recent data can we afford to lose? | Sync Multi-AZ replication (`RPO ~ 0`), cross-region async WAL + snapshots (`RPO < 5m`) |
| **RTO (Recovery Time Objective)** | How fast must service restore after a region fails? | Active-Passive warm standby vs Active-Active multi-region DNS failover |

## Key Pitfalls & Takeaways

- **Untested backups are not backups**: Automate periodic restore drills into an isolated staging VPC to verify real RTO and schema integrity.

## Recommended Sources

- [AWS Well-Architected — Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [Google Cloud Architecture Framework — Reliability & DR](https://cloud.google.com/architecture/framework/reliability)
