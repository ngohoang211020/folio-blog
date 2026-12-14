---
title: 'AI coding agents on Amazon EC2 Mac: How Cognition scales Devin for macOS'
excerpt: >-
  Cognition gave its AI software engineer, Devin, a cloud Mac. Each Devin
  session gets a fresh macOS VM on Amazon EC2 Mac bare metal hosts, so Devin can
  build, run, and test iOS and
category: infra
tags:
  - radar
  - advanced (300)
  - amazon ec2 mac instances
  - compute
  - customer solutions
status: published
lang: en
sourceUrl: >-
  https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/
sourceName: AWS Architecture Blog
autoFetched: true
createdAt: '2026-12-04T08:39:41.093Z'
updatedAt: '2026-12-04T08:39:41.093Z'
---
> [!NOTE]
> **Source:** [AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/) · **Topic:** `Infra` · **Published:** Nov 20, 2026 · **Author:** Adam Hesch

## Overview

Cognition makes Devin, an AI software engineer. They gave Devin its own Mac in the cloud. Each Devin session gets a fresh macOS VM (virtual machine). These VMs run on Amazon EC2 Mac bare metal hosts. This lets Devin build, run, and test iOS and macOS apps.

The article shows how Cognition built this setup. It uses four main pieces: disk snapshots, a network gateway that runs in user space, prepared guest images, and control through the macOS accessibility features.

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `advanced (300)`, `amazon ec2 mac instances`, `compute`, `customer solutions`
- **Origin Link:** [Read full article on AWS Architecture Blog](https://aws.amazon.com/blogs/architecture/ai-coding-agents-on-amazon-ec2-mac-how-cognition-scales-devin-for-macos/)

## Personal Study Notes

_Write down your key architecture lessons and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
