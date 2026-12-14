---
title: "Modern Frontend Engineering (Part 1): Browser Rendering Pipeline & JS Event Loop"
excerpt: "How browsers turn HTML, CSS, and JavaScript into 60fps frames (DOM, CSSOM, Layout, Paint, Compositing), and how the Event Loop schedules microtasks and macrotasks."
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
> **TL;DR:** Every visual update goes through `DOM + CSSOM -> Render Tree -> Layout -> Paint -> Composite`. Want smooth frames? Animate only properties the GPU can composite (`transform`, `opacity`). And keep each JS task under 50ms.

## The Critical Rendering Path

1. **DOM & CSSOM**: The browser parses HTML into the DOM piece by piece. But a `<link rel="stylesheet">` is **render-blocking**. Nothing renders until the CSSOM is complete. A `<script>` tag without `defer` or `async` pauses HTML parsing.
2. **Render Tree**: The browser combines the visible DOM nodes with their computed styles. It skips anything with `display: none`.
3. **Layout (Reflow)**: The browser computes the exact `(x, y, width, height)` box for each element.
4. **Paint & Composite**: The browser rasterizes the layers and hands them to the GPU compositor. If you animate `top` or `left`, the browser must redo **Layout + Paint** on every frame. That is expensive. If you animate `transform` and `opacity`, the work runs only on the **compositor thread**.

```mermaid
flowchart LR
    HTML["HTML -> DOM"] --> Tree["Render Tree"]
    CSS["CSS -> CSSOM"] --> Tree
    Tree --> Layout["Layout (Geometry)"]
    Layout --> Paint["Paint (Pixels / Layers)"]
    Paint --> Comp["GPU Composite"]
```

## JavaScript Event Loop: Microtasks vs Macrotasks

JavaScript runs synchronously on a single Call Stack. When the stack is empty, the Event Loop runs **all** queued **Microtasks** (`Promise.then`, `queueMicrotask`, `MutationObserver`). Only after that does it run the next **Macrotask** (`setTimeout`, click handlers, I/O callbacks) or render a browser frame (`requestAnimationFrame`). Here's a quick test:

```typescript
console.log("1: sync start");
setTimeout(() => console.log("4: macrotask (setTimeout)"), 0);
Promise.resolve().then(() => console.log("3: microtask (Promise)"));
console.log("2: sync end");
// Output order: 1 -> 2 -> 3 -> 4
```

## Key Pitfalls & Takeaways

- **Layout Thrashing**: Say you change `el.style.width` and then read `el.offsetHeight` right away, inside a loop. Each read forces a synchronous reflow. Batch your DOM reads first, then do your writes.
- **Long Tasks (> 50ms)**: Heavy synchronous JS blocks painting and input handling. Break big work into pieces with `requestAnimationFrame` or `scheduler.yield()`.

## Recommended Sources

- [Google web.dev — Critical Rendering Path](https://web.dev/articles/critical-rendering-path/render-tree-construction)
- [MDN Web Docs — Event Loop & Concurrency](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Event_loop)
