---
title: "Cloud & Kubernetes Infrastructure (Part 3): Terraform IaC, State Locking, Modules & Drift"
excerpt: "Managing cloud infrastructure safely as versioned code using Terraform DAG planning, encrypted remote state locking, reusable modules, and drift checks."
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
> **TL;DR:** **Terraform** turns cloud infrastructure into reviewable pull requests: always store `.tfstate` remotely with encryption and locking, split state by blast radius, and review `terraform plan` before every apply.

## Declarative Dependency Graph & Remote State

Terraform compares your `.tf` HCL files against the recorded **state file** and live cloud APIs to build a Directed Acyclic Graph (DAG) execution plan (`terraform plan`).

```mermaid
flowchart LR
    HCL["Terraform Modules (.tf)"] --> Plan["terraform plan (Diff vs State + Cloud)"]
    Plan --> PR["PR Review & Approval"]
    PR --> Apply["terraform apply (Acquire Remote State Lock)"]
    Apply --> Cloud["Provision VPC / EKS / RDS"]
    Apply --> State[("Encrypted S3 / GCS State + Lock")]
```

## Production State & Module Rules

1. **Never commit `terraform.tfstate` to Git**: State contains resource IDs and sometimes sensitive attributes—store it in S3 (`use_lockfile = true` or DynamoDB lock), GCS, or Terraform Cloud with versioning and KMS encryption enabled.
2. **Isolate Blast Radius**: Split networking (`vpc/`), stateful databases (`rds/`), and Kubernetes clusters (`eks/`) into separate state workspaces so a routine cluster tweak never risks destroying a database.
3. **Reusable Versioned Modules**: Pin module versions (`?ref=v1.4.0`) and provider constraints (`required_version`, `~> 5.0`) so builds remain deterministic months later.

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

Manual edits inside the AWS/GCP console create **drift**. Schedule periodic `terraform plan -detailed-exitcode` CI checks to alert teams when live infrastructure diverges from Git.

## Recommended Sources

- [HashiCorp Terraform Docs — State & Locking](https://developer.hashicorp.com/terraform/language/state)
- [Google Cloud — Best Practices for Using Terraform](https://cloud.google.com/docs/terraform/best-practices-for-terraform)
