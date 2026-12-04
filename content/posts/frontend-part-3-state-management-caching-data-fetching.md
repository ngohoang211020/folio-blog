---
title: "Modern Frontend Engineering (Part 3): State Management, Caching & Data Fetching"
excerpt: "Separating client UI state from server cache state, TanStack Query stale-while-revalidate, avoiding Context re-render storms, and optimistic updates."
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
> **TL;DR:** Most frontend state is actually **remote server cache**, not local UI state. Let specialized cache libraries (TanStack Query / SWR) handle deduplication, retries, and stale-while-revalidate instead of hand-rolling `useEffect` + Redux boilerplate.

## Four Distinct Types of Frontend State

1. **URL State**: Search filters, pagination, active tab—belongs in URL query params (`useSearchParams`) so links are shareable and survive refresh.
2. **Local UI State**: Modal open/closed, controlled input values—keep close to the component via `useState` / `useReducer`.
3. **Global Client State**: Theme preference, multi-step wizard—use lightweight selector stores (`Zustand`) rather than monolithic Context providers that re-render every consumer on any field change.
4. **Server Cache State**: Data owned by the backend API—requires caching, background refresh, request deduplication, and invalidation.

```mermaid
flowchart LR
    Comp["UI Component"] --> Cache{"TanStack Query Cache"}
    Cache -- "Fresh" --> Instant["Return Immediately"]
    Cache -- "Stale" --> StaleUI["Render Stale Data + Background Refetch"]
    StaleUI --> API["GET /api/posts"]
    API -->|Update Cache| Comp
```

## Practical Pattern: Optimistic Updates with Rollback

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

- **Pitfall:** Fetching data in `useEffect` without an `AbortController` causes race conditions when fast user clicks resolve out of order.
- **Pitfall:** Storing derived values (`filteredItems`) in `useState` creates sync bugs—compute derived state inline or with `useMemo` when genuinely expensive.

## Recommended Sources

- [React Official Docs — Managing State](https://react.dev/learn/managing-state)
- [TanStack Query Documentation](https://tanstack.com/query/latest/docs/framework/react/overview)
