---
title: "Cloud & Kubernetes Infrastructure (Part 4): Cloud Security, VPCs, IAM, Secrets & DR"
excerpt: "Layered defense for cloud infrastructure: public and private VPC subnets, least-privilege IAM, secret rotation with Vault or KMS, and RPO/RTO planning."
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
> **TL;DR:** Put databases and compute pods inside **private subnets**. Get rid of static, long-lived API keys by giving workloads their own IAM identity (IRSA / Workload Identity). And test your backups against concrete **RPO** and **RTO** targets.

## Network Segmentation & Least-Privilege Identity

- **VPC Subnet Tiering**: Only edge load balancers and NAT Gateways live in **public subnets**. Your app's Kubernetes nodes live in **private subnets**. Managed databases live in **isolated subnets**, with no direct traffic in from the internet.
- **Workload Identity over Static Keys**: On EKS or GKE, bind Kubernetes `ServiceAccount` tokens directly to scoped cloud IAM roles (AWS IRSA / GCP Workload Identity Federation). Don't store `AWS_SECRET_ACCESS_KEY` inside `.env` files.
- **Secrets Management**: Store credentials in AWS Secrets Manager, GCP Secret Manager, or HashiCorp Vault. Sync them into pods with the External Secrets Operator or CSI drivers. Never commit secrets to Git.

```mermaid
flowchart LR
    Internet["Internet"] --> Pub["Public Subnet: ALB / NAT Gateway"]
    Pub --> Priv["Private Subnet: App Pods (IAM Role)"]
    Priv --> Iso["Isolated Subnet: PostgreSQL / Redis (KMS Encrypted)"]
```

## Disaster Recovery: RPO vs RTO

| Metric | Question Answered | Typical Pattern |
| :--- | :--- | :--- |
| **RPO (Recovery Point Objective)** | How much recent data can we afford to lose? | Sync Multi-AZ replication (`RPO ~ 0`), or cross-region async WAL plus snapshots (`RPO < 5m`) |
| **RTO (Recovery Time Objective)** | How fast must the service come back after a region fails? | Active-Passive warm standby, or Active-Active multi-region DNS failover |

## Key Pitfalls & Takeaways

- **A backup you never tested is not a backup**: Automate regular restore drills into an isolated staging VPC. This checks your real RTO and confirms the schema is intact.

## Recommended Sources

- [AWS Well-Architected — Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [Google Cloud Architecture Framework — Reliability & DR](https://cloud.google.com/architecture/framework/reliability)
