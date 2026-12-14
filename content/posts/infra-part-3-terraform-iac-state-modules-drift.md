---
title: "Cloud & Kubernetes Infrastructure (Part 3): Terraform IaC, State Locking, Modules & Drift"
excerpt: "How to manage cloud infrastructure safely as versioned code, with Terraform DAG planning, encrypted remote state locking, reusable modules, and drift checks."
category: "infra"
tags:
  - terraform
  - iac
  - cloud
  - devops
status: "published"
series: "Cloud & Kubernetes Infrastructure"
part: 3
createdAt: "2026-12-03T05:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** **Terraform** turns cloud infrastructure into pull requests that people can review. Always store `.tfstate` remotely, with encryption and locking. Split your state by blast radius. And review `terraform plan` before every apply.

## Declarative Dependency Graph & Remote State

Terraform compares three things: your `.tf` HCL files, the recorded **state file**, and the live cloud APIs. From that, it builds an execution plan as a Directed Acyclic Graph (DAG). This is what `terraform plan` shows you.

```mermaid
flowchart LR
    HCL["Terraform Modules (.tf)"] --> Plan["terraform plan (Diff vs State + Cloud)"]
    Plan --> PR["PR Review & Approval"]
    PR --> Apply["terraform apply (Acquire Remote State Lock)"]
    Apply --> Cloud["Provision VPC / EKS / RDS"]
    Apply --> State[("Encrypted S3 / GCS State + Lock")]
```

## Production State & Module Rules

1. **Never commit `terraform.tfstate` to Git**: State holds resource IDs, and sometimes sensitive attributes too. Store it in S3 (with `use_lockfile = true` or a DynamoDB lock), GCS, or Terraform Cloud. Turn on versioning and KMS encryption.
2. **Isolate Blast Radius**: Put networking (`vpc/`), stateful databases (`rds/`), and Kubernetes clusters (`eks/`) in separate state workspaces. Then a routine cluster change can never put a database at risk of being destroyed.
3. **Reusable Versioned Modules**: Pin module versions (`?ref=v1.4.0`) and provider constraints (`required_version`, `~> 5.0`). This way, builds give the same result months later.

```hcl
terraform {
  required_version = ">= 1.9"
  backend "s3" {
    bucket       = "folio-tf-state-prod"
    key          = "infra/eks/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

## Handling Configuration Drift

When someone edits things by hand in the AWS or GCP console, you get **drift**. The live setup no longer matches your code. Run `terraform plan -detailed-exitcode` as a scheduled CI check. It alerts your team when live infrastructure moves away from what is in Git.

## Recommended Sources

- [HashiCorp Terraform Docs — State & Locking](https://developer.hashicorp.com/terraform/language/state)
- [Google Cloud — Best Practices for Using Terraform](https://cloud.google.com/docs/terraform/best-practices-for-terraform)
