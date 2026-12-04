---
title: "Modern Frontend Engineering (Part 2): React Fiber, Hydration, SSR & Server Components"
excerpt: "How React Fiber reconciles UI trees, why hydration mismatches happen, and how Next.js App Router combines Streaming SSR with React Server Components."
category: "frontend"
tags:
  - react
  - nextjs
  - rsc
  - ssr
  - hydration
status: "published"
series: "Modern Frontend Engineering"
part: 2
createdAt: "2026-12-03T03:10:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** React Fiber schedules interruptible UI reconciliation, Streaming SSR sends instant HTML before JS loads, and React Server Components (RSC) keep non-interactive data-fetching code off the client bundle completely.

## Rendering Architectures Compared

| Strategy | Where HTML Builds | JS Sent to Browser | Best For |
| :--- | :--- | :--- | :--- |
| **CSR (SPA)** | Client browser after JS loads | Entire app + deps | Logged-in heavy tools / canvases |
| **SSR + Hydration** | Server per request | Interactive component tree | Dynamic SEO pages, personalized feeds |
| **SSG / ISR** | Build time / background revalidation | Interactive component tree | Blogs, docs, marketing landing pages |
| **RSC + Streaming (Next.js App Router)** | Server Components on server; `'use client'` on client | Only `'use client'` islands | Content + app hybrids (cuts bundle size sharply) |

```mermaid
flowchart LR
    Req["Browser Request"] --> Server["Next.js Server (RSC)"]
    Server -->|"Stream HTML + Suspense Chunks"| Browser["Instant First Paint (LCP)"]
    Server -->|"Zero JS for Server Components"| Bundle["Small Client JS ('use client' only)"]
    Bundle --> Hydrate["Selective Hydration"]
```

## React Fiber & Hydration Hygiene

- **Fiber & Keys**: React's Fiber reconciler breaks rendering into work units and diffs lists by `key`. Using array indices as `key` on reordered lists causes subtle state corruption—always use stable domain IDs.
- **Hydration Mismatch**: Occurs when server-rendered HTML differs from the initial client render (e.g., reading `window.innerWidth`, `Date.now()`, or `Math.random()` directly during render, or nesting `<div>` inside `<p>`). Push browser-only reads inside `useEffect`.

```tsx
// Next.js App Router: Server Component fetches data with 0 client bundle cost
export default async function ArticlePage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const article = await loadArticleFromDbOrFs(slug); // stays strictly on server

  return (
    <main>
      <h1>{article.title}</h1>
      <InteractiveLikeButton postId={article.id} /> {/* small 'use client' island */}
    </main>
  );
}
```

## Key Takeaways

- Keep `'use client'` boundaries as small and close to interactive leaves as possible.
- Wrap slow async data dependencies in `<Suspense fallback={<Skeleton />}>` so fast above-the-fold UI streams immediately.

## Recommended Sources

- [React Official Docs — Server Components & Rendering](https://react.dev/reference/rsc/server-components)
- [Next.js Docs — Rendering & Composition Patterns](https://nextjs.org/docs/app/building-your-application/rendering)
