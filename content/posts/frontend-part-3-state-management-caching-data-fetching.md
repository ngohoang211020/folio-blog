---
title: "Modern Frontend Engineering (Part 3): State Management, Caching & Data Fetching"
excerpt: "Keep client UI state apart from server cache state, use TanStack Query stale-while-revalidate, avoid Context re-render storms, and do optimistic updates."
category: "frontend"
tags:
  - state-management
  - react-query
  - caching
  - react
status: "published"
series: "Modern Frontend Engineering"
part: 3
createdAt: "2026-12-03T03:20:00.000Z"
updatedAt: "2026-12-04T13:30:00.000Z"
---

> [!NOTE]
> **TL;DR:** Most frontend state is really a **remote server cache**, not local UI state. So don't hand-write `useEffect` plus Redux boilerplate. Let a cache library built for this (TanStack Query or SWR) handle deduplication, retries, and stale-while-revalidate.

## Four Distinct Types of Frontend State

1. **URL State**: Search filters, pagination, the active tab. This belongs in URL query params (`useSearchParams`). Then links can be shared, and the state survives a refresh.
2. **Local UI State**: Is a modal open or closed? What is in a controlled input? Keep this close to the component with `useState` or `useReducer`.
3. **Global Client State**: Theme preference, or a multi-step wizard. Use a small store with selectors (`Zustand`). Avoid one big Context provider. A Context re-renders every consumer whenever any field changes.
4. **Server Cache State**: Data that the backend API owns. It needs caching, background refresh, request deduplication, and invalidation.

```mermaid
flowchart LR
    Comp["UI Component"] --> Cache{"TanStack Query Cache"}
    Cache -- "Fresh" --> Instant["Return Immediately"]
    Cache -- "Stale" --> StaleUI["Render Stale Data + Background Refetch"]
    StaleUI --> API["GET /api/posts"]
    API -->|Update Cache| Comp
```

## Practical Pattern: Optimistic Updates with Rollback

With an optimistic update, you change the UI first and call the server second. If the call fails, you roll back to the saved snapshot:

```tsx
const mutation = useMutation({
  mutationFn: (newTitle: string) => updatePostTitle(postId, newTitle),
  onMutate: async (newTitle) => {
    await queryClient.cancelQueries({ queryKey: ["post", postId] });
    const previous = queryClient.getQueryData(["post", postId]);
    queryClient.setQueryData(["post", postId], (old: Post) => ({ ...old, title: newTitle }));
    return { previous }; // snapshot for rollback
  },
  onError: (_err, _vars, ctx) => {
    if (ctx?.previous) queryClient.setQueryData(["post", postId], ctx.previous);
  },
  onSettled: () => queryClient.invalidateQueries({ queryKey: ["post", postId] }),
});
```

## Key Pitfalls & Takeaways

- **Pitfall:** You fetch data in `useEffect` without an `AbortController`. The user clicks fast, and the responses come back out of order. Now you have a race condition.
- **Pitfall:** Storing derived values (`filteredItems`) in `useState` leads to sync bugs. Compute derived state inline. Use `useMemo` only when the work is really expensive.

## Recommended Sources

- [React Official Docs — Managing State](https://react.dev/learn/managing-state)
- [TanStack Query Documentation](https://tanstack.com/query/latest/docs/framework/react/overview)
