---
title: "Modern Frontend Engineering (Part 1): Browser Rendering Pipeline & JS Event Loop"
excerpt: "How browsers turn HTML, CSS, and JavaScript into 60fps frames (DOM, CSSOM, Layout, Paint, Compositing) and how the Event Loop schedules microtasks vs macrotasks."
category: "frontend"
tags:
  - browser-internals
  - event-loop
  - dom
  - web-performance
status: "published"
series: "Modern Frontend Engineering"
part: 1
createdAt: "2026-12-03T03:00:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Every visual update runs through `DOM + CSSOM -> Render Tree -> Layout -> Paint -> Composite`. Keeping animations on GPU-composited properties (`transform`, `opacity`) and keeping JS tasks under 50ms keeps frames smooth.

## The Critical Rendering Path

1. **DOM & CSSOM**: HTML parses incrementally into the DOM, while `<link rel="stylesheet">` is **render-blocking** until the CSSOM completes. `<script>` tags without `defer` or `async` pause HTML parsing.
2. **Render Tree**: Combines visible DOM nodes with computed styles (skipping `display: none`).
3. **Layout (Reflow)**: Computes exact `(x, y, width, height)` boxes.
4. **Paint & Composite**: Rasterizes layers and hands them to the GPU compositor. Animating `top`/`left` forces expensive **Layout + Paint** on every frame; animating `transform` and `opacity` runs purely on the **compositor thread**.

```mermaid
flowchart LR
    HTML["HTML -> DOM"] --> Tree["Render Tree"]
    CSS["CSS -> CSSOM"] --> Tree
    Tree --> Layout["Layout (Geometry)"]
    Layout --> Paint["Paint (Pixels / Layers)"]
    Paint --> Comp["GPU Composite"]
```

## JavaScript Event Loop: Microtasks vs Macrotasks

JavaScript executes synchronously on a single Call Stack. When the stack empties, the Event Loop drains **all** queued **Microtasks** (`Promise.then`, `queueMicrotask`, `MutationObserver`) before executing the next **Macrotask** (`setTimeout`, click handlers, I/O callbacks) or rendering a browser frame (`requestAnimationFrame`).

```typescript
console.log("1: sync start");
setTimeout(() => console.log("4: macrotask (setTimeout)"), 0);
Promise.resolve().then(() => console.log("3: microtask (Promise)"));
console.log("2: sync end");
// Output order: 1 -> 2 -> 3 -> 4
```

## Key Pitfalls & Takeaways

- **Layout Thrashing**: Reading `el.offsetHeight` immediately after mutating `el.style.width` inside a loop forces synchronous forced reflows—batch DOM reads before writes.
- **Long Tasks (> 50ms)**: Heavy synchronous JS blocks paint and input handling; break large work using `requestAnimationFrame` or `scheduler.yield()`.

## Recommended Sources

- [Google web.dev — Critical Rendering Path](https://web.dev/articles/critical-rendering-path/render-tree-construction)
- [MDN Web Docs — Event Loop & Concurrency](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Event_loop)
