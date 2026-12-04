---
title: "Modern Frontend Engineering (Part 4): Core Web Vitals, Bundling & Web Security"
excerpt: "Hitting Google's Core Web Vitals (LCP < 2.5s, INP < 200ms, CLS < 0.1), bundle tree-shaking, and defending against XSS, CSRF, and broken CSP headers."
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
> **TL;DR:** Measure real-user **LCP**, **INP**, and **CLS** (Google's Core Web Vitals), split heavy libraries lazily, and enforce `HttpOnly` cookies + strict Content Security Policy (CSP) + zero unsanitized `innerHTML`.

## Core Web Vitals (Google `web.dev` Benchmarks)

| Metric | Measures | Good Target (p75) | Top Fix |
| :--- | :--- | :--- | :--- |
| **LCP** (Largest Contentful Paint) | Main hero content load time | `< 2.5s` | SSR/RSC HTML, `fetchPriority="high"` on hero image, AVIF/WebP, low TTFB |
| **INP** (Interaction to Next Paint) | Input responsiveness across session | `< 200ms` | Shrink client JS, break up >50ms tasks, debounce heavy filters |
| **CLS** (Cumulative Layout Shift) | Unexpected visual jumps | `< 0.1` | Always reserve `width`/`height` or `aspect-ratio`, preload self-hosted fonts |

```mermaid
flowchart LR
    CWV["Core Web Vitals"] --> LCP["LCP < 2.5s (Preload Hero + SSR)"]
    CWV --> INP["INP < 200ms (No Long JS Tasks)"]
    CWV --> CLS["CLS < 0.1 (Fixed Image & Font Boxes)"]
```

## Bundling & Code Splitting

Use ES Modules (`import { x } from 'lib'`) so bundlers (**Turbopack / Vite / Rollup**) can **tree-shake** unused exports, and lazy-load heavy optional panels (`const DiagramModal = dynamic(() => import('./MermaidModal'))`) so initial page load stays tiny.

## Frontend Security Checklist

1. **XSS (Cross-Site Scripting)**: React escapes JSX text automatically, **unless** you pass untrusted input into `dangerouslySetInnerHTML` or `javascript:` URLs. Sanitize any raw HTML with DOMPurify and enforce a strict **Content Security Policy (CSP)** header.
2. **CSRF (Cross-Site Request Forgery)**: When authenticating via cookies, mark session cookies `HttpOnly; Secure; SameSite=Lax` (or `Strict`) and validate CSRF tokens on state-changing requests.
3. **Never Store Secrets in Client Bundles**: `NEXT_PUBLIC_*` variables are shipped in plaintext JavaScript—keep API keys strictly on the server.

## Recommended Sources

- [Google web.dev — Core Web Vitals](https://web.dev/explore/learn-core-web-vitals)
- [OWASP — Cross-Site Scripting (XSS) Prevention](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html)
