---
title: How Netflix Turns Low-Fidelity Media into Production-Grade HDR with GlowNet
excerpt: >-
  GlowNet is a Netflix model that turns compressed, low-fidelity SDR media into
  high-fidelity, scene-referred images ready for HDR production work.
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

Leo Isikdogan , Adam Davis, Francesco Luigi Giardiello, Benjamin Babcock, Carolyn Soo, Ananya Poddar, Nagendra Kamath, Patrick Hulce, Dao Mi, Pablo Delgado, Joseph McCormick, Paul Debevec

 People often judge image quality by one number: resolution. But in professional media production, more pixels are only a small part of the story. Resolution is just one way to improve an image. Each pixel also needs enough bit depth, dynamic range, and color information. Without that, it cannot survive compositing, color grading, and HDR finishing.

 GlowNet is an image and video enhancement model. Netflix uses it to meet these real production needs. It takes SDR media that is compressed, low-fidelity, and display-referred. Then it rebuilds an uncompressed, high-fidelity, scene-referred version. All of this happens in a single workflow. It cleans up compression artifacts. It raises bit depth from 8-bit to 16-bit. It expands the dynamic range and the color gamut. And it upscales... (the excerpt stops here; read the full article for the rest).

## Key Metadata

- **Focus Area:** Infra
- **Detected Tags:** `generative-ai`, `image-processing`, `machine-learning`, `computer-vision`, `media`
- **Origin Link:** [Read full article on Netflix TechBlog](https://netflixtechblog.com/how-netflix-turns-low-fidelity-media-into-production-grade-hdr-with-glownet-a13b8b1ae8da?source=rss----2615bd06b42e---4)

## Personal Study Notes

_Write down your architecture takeaways and trade-offs here. You can also translate this note into Vietnamese from the Editor at any time._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
