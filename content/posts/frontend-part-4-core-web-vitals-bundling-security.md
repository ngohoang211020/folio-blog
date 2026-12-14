---
title: "Modern Frontend Engineering (Part 4): Core Web Vitals, Bundling & Web Security"
excerpt: "How to hit Google's Core Web Vitals (LCP < 2.5s, INP < 200ms, CLS < 0.1), tree-shake your bundles, and defend against XSS, CSRF, and broken CSP headers."
category: "frontend"
tags:
  - core-web-vitals
  - web-performance
  - web-security
  - xss
  - csrf
status: "published"
series: "Modern Frontend Engineering"
part: 4
createdAt: "2026-12-03T03:30:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Measure **LCP**, **INP**, and **CLS** (Google's Core Web Vitals) for real users. Load heavy libraries lazily, in separate chunks. Use `HttpOnly` cookies, a strict Content Security Policy (CSP), and never put unsanitized data into `innerHTML`.

## Core Web Vitals (Google `web.dev` Benchmarks)

| Metric | Measures | Good Target (p75) | Top Fix |
| :--- | :--- | :--- | :--- |
| **LCP** (Largest Contentful Paint) | How long the main hero content takes to load | `< 2.5s` | SSR/RSC HTML, `fetchPriority="high"` on the hero image, AVIF/WebP, low TTFB |
| **INP** (Interaction to Next Paint) | How fast the page responds to input, over the whole session | `< 200ms` | Ship less client JS, break up tasks over 50ms, debounce heavy filters |
| **CLS** (Cumulative Layout Shift) | Unexpected jumps in the layout | `< 0.1` | Always reserve `width`/`height` or `aspect-ratio`, preload self-hosted fonts |

```mermaid
flowchart LR
    CWV["Core Web Vitals"] --> LCP["LCP < 2.5s (Preload Hero + SSR)"]
    CWV --> INP["INP < 200ms (No Long JS Tasks)"]
    CWV --> CLS["CLS < 0.1 (Fixed Image & Font Boxes)"]
```

## Bundling & Code Splitting

Use ES Modules (`import { x } from 'lib'`). Then bundlers (**Turbopack / Vite / Rollup**) can **tree-shake**, which means they drop exports you never use. Also lazy-load heavy panels that users may never open (`const DiagramModal = dynamic(() => import('./MermaidModal'))`). This keeps the first page load tiny.

## Frontend Security Checklist

1. **XSS (Cross-Site Scripting)**: React escapes JSX text for you. The exception is when you pass untrusted input into `dangerouslySetInnerHTML` or `javascript:` URLs. Clean any raw HTML with DOMPurify. And send a strict **Content Security Policy (CSP)** header.
2. **CSRF (Cross-Site Request Forgery)**: If you authenticate with cookies, mark session cookies `HttpOnly; Secure; SameSite=Lax` (or `Strict`). Also check CSRF tokens on every request that changes state.
3. **Never Store Secrets in Client Bundles**: `NEXT_PUBLIC_*` variables ship as plain text inside your JavaScript. Anyone can read them. Keep API keys on the server only.

## Recommended Sources

- [Google web.dev — Core Web Vitals](https://web.dev/explore/learn-core-web-vitals)
- [OWASP — Cross-Site Scripting (XSS) Prevention](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html)
