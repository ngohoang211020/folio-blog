---
title: What happens to MongoDB writes when the primary dies
excerpt: >-
  I killed a MongoDB primary mid-write with SIGKILL and measured a write outage
  of roughly 10.4 seconds across three trials, while asking the same primary to
  step down gracefully pro
category: database
tags:
  - radar
  - mongodb
  - database
  - devops
  - performance
status: published
lang: en
sourceUrl: >-
  https://dev.to/alexgeorgiev17/what-happens-to-mongodb-writes-when-the-primary-dies-4c9g
sourceName: Dev.to · Database
autoFetched: true
createdAt: '2026-12-05T18:28:25.913Z'
updatedAt: '2026-12-05T18:28:25.913Z'
---
> [!NOTE]
> **Source:** [Dev.to · Database](https://dev.to/alexgeorgiev17/what-happens-to-mongodb-writes-when-the-primary-dies-4c9g) · **Topic:** `Database` · **Published:** Dec 5, 2026 · **Author:** Alex Georgiev

## Overview

I killed a MongoDB primary mid-write with SIGKILL and measured a write outage of roughly 10.4 seconds across three trials, while asking the same primary to step down gracefully produced no failed writes at all.

## Key Metadata

- **Focus Area:** Database
- **Detected Tags:** `mongodb`, `database`, `devops`, `performance`
- **Origin Link:** [Read full article on Dev.to · Database](https://dev.to/alexgeorgiev17/what-happens-to-mongodb-writes-when-the-primary-dies-4c9g)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
