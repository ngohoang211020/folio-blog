---
title: How Netflix Turns Low-Fidelity Media into Production-Grade HDR with GlowNet
excerpt: >-
  Leo Isikdogan , Adam Davis, Francesco Luigi Giardiello, Benjamin Babcock,
  Carolyn Soo, Ananya Poddar, Nagendra Kamath, Patrick Hulce, Dao Mi, Pablo
  Delgado, Joseph McCormick, Paul
category: infra
tags:
  - radar
  - generative-ai
  - image-processing
  - machine-learning
  - computer-vision
  - media
status: published
lang: en
sourceUrl: >-
  https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4
sourceName: Netflix TechBlog
autoFetched: true
createdAt: '2026-12-04T08:37:55.745Z'
updatedAt: '2026-12-04T08:37:55.745Z'
---
> [!NOTE]
> **Source:** [Netflix TechBlog](https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4) · **Topic:** `Infra` · **Published:** Dec 1, 2026 · **Author:** Netflix Technology Blog

## Overview

Leo Isikdogan , Adam Davis, Francesco Luigi Giardiello, Benjamin Babcock, Carolyn Soo, Ananya Poddar, Nagendra Kamath, Patrick Hulce, Dao Mi, Pablo Delgado, Joseph McCormick, Paul Debevec

 Image quality is often reduced to one number: resolution. But in professional media production, more pixels barely scratch the surface. It’s only one dimension of improving an image. Each pixel also needs enough bit depth, dynamic range, and color information to survive compositing, color grading, and HDR finishing.

 GlowNet is an image and video enhancement model that helps us meet those real production needs. It takes compressed, low-fidelity, display-referred SDR media and reconstructs an uncompressed, high-fidelity, scene-referred representation. Using a single workflow, it cleans up compression artifacts, increases bit depth from 8-bit to 16-bit, expands dynamic range and color gamut, and upscal

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `generative-ai`, `image-processing`, `machine-learning`, `computer-vision`, `media`
- **Origin Link:** [Read full article on Netflix TechBlog](https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4)

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
