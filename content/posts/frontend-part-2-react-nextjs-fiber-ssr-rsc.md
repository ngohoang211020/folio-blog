---
title: "Modern Frontend Engineering (Part 2): React Fiber, Hydration, SSR & Server Components"
excerpt: "How React Fiber reconciles UI trees, why hydration mismatches happen, and how the Next.js App Router mixes Streaming SSR with React Server Components."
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
> **TL;DR:** React Fiber schedules UI reconciliation in a way that can be interrupted. Streaming SSR sends HTML right away, before the JS loads. React Server Components (RSC) keep non-interactive data-fetching code out of the client bundle completely.

## Rendering Architectures Compared

| Strategy | Where HTML Builds | JS Sent to Browser | Best For |
| :--- | :--- | :--- | :--- |
| **CSR (SPA)** | In the client browser, after JS loads | The whole app plus deps | Heavy tools or canvases behind a login |
| **SSR + Hydration** | On the server, per request | The interactive component tree | Dynamic SEO pages, personalized feeds |
| **SSG / ISR** | At build time, or by revalidating in the background | The interactive component tree | Blogs, docs, marketing landing pages |
| **RSC + Streaming (Next.js App Router)** | Server Components on the server; `'use client'` on the client | Only the `'use client'` islands | Mixes of content and app (cuts bundle size a lot) |

```mermaid
flowchart LR
    Req["Browser Request"] --> Server["Next.js Server (RSC)"]
    Server -->|"Stream HTML + Suspense Chunks"| Browser["Instant First Paint (LCP)"]
    Server -->|"Zero JS for Server Components"| Bundle["Small Client JS ('use client' only)"]
    Bundle --> Hydrate["Selective Hydration"]
```

## React Fiber & Hydration Hygiene

- **Fiber & Keys**: React's Fiber reconciler splits rendering into small units of work. It diffs lists by `key`. If you use array indices as `key` on a list that gets reordered, state can get mixed up in subtle ways. Always use stable IDs from your data.
- **Hydration Mismatch**: This happens when the HTML from the server is different from the first client render. Common causes: reading `window.innerWidth`, `Date.now()`, or `Math.random()` directly during render. Another one is nesting a `<div>` inside a `<p>`. Move browser-only reads into `useEffect`.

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

- Keep your `'use client'` boundaries as small as you can. Put them close to the interactive leaves of the tree.
- Wrap slow async data in `<Suspense fallback={<Skeleton />}>`. Then the fast UI above the fold streams to the user right away.

## Recommended Sources

- [React Official Docs — Server Components & Rendering](https://react.dev/reference/rsc/server-components)
- [Next.js Docs — Rendering & Composition Patterns](https://nextjs.org/docs/app/building-your-application/rendering)
