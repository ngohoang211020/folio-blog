# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Folio: a personal, bilingual (English–Vietnamese) engineering notebook. It has blog posts, multi-chapter books, a PDF library with a web-comic style reader, an Interview Prep bank (Senior Java Backend), a "Radar" that auto-fetches new articles, accounts with reading progress, a PWA, and seasonal themes. Next.js 16 (App Router) + React 19 + TypeScript + Tailwind v4. UI copy is mostly Vietnamese; see `src/lib/i18n.ts` and `src/components/interview/interview-i18n.ts`.

## Commands

```bash
npm run dev            # Next.js dev server (Node runtime, filesystem storage)
npm run build          # Next.js production build
npm run lint           # ESLint
npm run typecheck      # tsc --noEmit

npm run dev:vinext     # vinext (Vite) dev on :3001, the Cloudflare Workers build
npm run build:vinext
npm run deploy:vinext  # deploy to Cloudflare Workers

node scripts/generate-d1-seed.mjs   # regenerate migrations/0002_seed.sql + 0004_interview_seed.sql from content/
npm run radar:fetch                 # POST /api/radar/run (FOLIO_URL, RADAR_CRON_SECRET)
```

There is no test suite. Verify changes with `npm run typecheck` and `npm run lint`, then run the app.

`postinstall` copies `pdf.worker.min.mjs` from `pdfjs-dist` into `public/`. If you upgrade `pdfjs-dist`, re-run the install.

## Architecture: one codebase, two runtimes

Everything follows this split:

| | Node (`next dev` / `next start`) | Cloudflare Workers (vinext) |
|---|---|---|
| Entry | Next.js | `worker/index.ts` → `vinext/server/fetch-handler` |
| Storage | Files under `content/` | D1 database (`DB` binding, schema in `migrations/`) |
| Scheduled jobs | `src/instrumentation.ts` → `radar-scheduler.ts` (`setInterval`) | `scheduled()` cron in `worker/index.ts` (`0 */6 * * *`, `cloudflare.config.ts`) |
| Secrets/env | `process.env` | Worker env via `cloudflare:workers` |

Key pieces:

- **`src/lib/cf-env.ts`** detects Workers (`navigator.userAgent === "Cloudflare-Workers"`), dynamically imports `cloudflare:workers`, and exposes `getD1()` and `getCfEnvVar()`. `getCfEnvVar()` falls back to `process.env`. Read env and secrets through `getCfEnvVar`, not through `process.env` directly, so they also work on Workers.
- **Storage dispatch:** the public functions in `src/lib/content-fs.ts` (posts, books/chapters, categories, media, search) and `src/lib/interview-store.ts` call `getD1()` first. If D1 is bound they delegate to `content-d1.ts` / `interview-d1.ts`; otherwise they read and write Markdown and JSON in `content/`. **When you add or change a storage operation, implement both paths** and keep the row ↔ type mapping in the `*-d1.ts` files consistent with `src/lib/types.ts`.
- **Read-only mode:** `isReadOnlyMode()` is on when `BLOG_READ_ONLY=true` or `content/` is not writable (it is never on for Workers). Writes throw `ReadOnlyModeError`. API routes wrap handlers with `handleApiError` (`src/lib/api-utils.ts`), which maps `ReadOnlyModeError`/`ValidationError`/`NotFoundError` to 403/400/404.
- **Worker bundle size:** `vite.config.ts` stubs `shiki`, `mermaid` and `pdfjs-dist` in the `ssr`/`rsc` environments so the Worker stays under the 3 MB free-tier limit. These libraries must only be loaded client-side (inside `useEffect`/client components). Importing them from server code silently yields stubs on Workers.

## Content model (`content/`)

- `posts/*.md` use gray-matter frontmatter (`title`, `excerpt`, `category`, `tags`, `status`, `featured`, `createdAt`, `updatedAt`, plus optional `series`/`part`, `lang`/`translationSlug` for EN↔VI pairs, `sourceUrl`/`sourceName`/`autoFetched` for Radar posts). Reading time, excerpt and badges (Diagram/Video/Math/Code/PDF) are derived in `src/lib/slugify.ts`. The same logic is duplicated in `scripts/generate-d1-seed.mjs`, so keep them in sync.
- `books/<slug>/book.json` + `NN-chapter.md`.
- `interview/*.md` holds interview questions. Filename prefixes (`java-`, `conc-`, `lc-`, `sd-`, `scn-`…) map to topics in `src/lib/interview-topics.ts`.
- `media/` + `media/library.json` hold the library metadata. Files are served through `/api/media/[...path]` (path-safe via `resolveSafeMediaPath`), and copies of shipped media also live in `public/media/`.
- `categories.json`.
- Git-ignored runtime state: `content/accounts/` (users + auth secret), `content/radar.json`, `content/interview-radar.json`.

**After editing content that must reach production, regenerate the D1 seed** with `node scripts/generate-d1-seed.mjs`. The seed is `INSERT OR IGNORE`, so rows that already exist in D1 are not updated by re-seeding.

Markdown rendering (`src/components/markdown/`) supports GFM, KaTeX math, raw HTML, Mermaid, Shiki code blocks, video and PDF embeds.

## Radars

- **Topic Radar** (`src/lib/radar-engine.ts`) fetches external articles into posts. Its config/state lives in D1 `radar_state` (row `id='default'`) or in `content/radar.json`. `/api/radar/run` checks `RADAR_CRON_SECRET` when that variable is set.
- **Interview Radar** (`src/lib/interview-radar.ts`) turns articles into draft interview questions that are reviewed at `/interview/inbox`. The AI provider is chosen in `interview-radar-ai.ts`: Claude (`ANTHROPIC_API_KEY`, `INTERVIEW_RADAR_MODEL`) or Gemini (`GEMINI_API_KEY`, `GEMINI_MODEL`, `interview-radar-gemini.ts`), with `INTERVIEW_RADAR_PROVIDER` to force one. Without a key it creates a template draft (question stub + feed excerpt + answer outline). Its state is stored in D1 `radar_state` (row `id='interview'`) or in `content/interview-radar.json`.

## Auth

`src/lib/accounts.ts` uses an HMAC-signed session cookie (`folio_session`). The secret comes from `FOLIO_AUTH_SECRET` or is generated into `content/accounts/.auth-secret`. Users are stored in D1 or in `content/accounts/users.json`.

## Conventions

- Path alias `@/*` → `src/*`.
- Slugs must match `^[a-z0-9][a-z0-9-_]*$` (enforced by `assertValidSlug`).
- `next dev` may auto-generate an `AGENTS.md`. It was deliberately removed, so don't commit it.
- `public/sw.js` is the PWA service worker. It skips caching on localhost; keep it that way to avoid stale assets in dev.
