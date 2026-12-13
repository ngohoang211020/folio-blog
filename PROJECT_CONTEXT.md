# Project Context: Folio (`folio-tech-blog`)

## 1. Overview
**Folio** is a personal bilingual (English/Vietnamese) engineering notebook, GitBook-style multi-chapter book shelf, Web-Comic PDF reader, media library, and automated tech-news aggregator ("Topic Radar").

- **Stack:** Next.js 16.5 (App Router), React 19.3, TypeScript 5.8, Tailwind CSS v4, Markdown (`react-markdown`, `gray-matter`, `remark-gfm`, `remark-math`, `rehype-katex`, `rehype-raw`, `rehype-slug`), `shiki`, `mermaid`, `pdfjs-dist`, `lucide-react`.
- **Dual Runtime & Deployment:**
  1. **Local / Node.js:** Standard Next.js (`npm run dev` / `npm run build` / `npm start`), reading/writing local files under `content/`.
  2. **Cloudflare Workers (Production):** Built with Vite 8 + `vinext` + `@cloudflare/vite-plugin` (`vite.config.ts`, `cloudflare.config.ts`, `worker/index.ts`), backed by **Cloudflare D1** (`folio-blog-db`) and static assets (`ASSETS`), with a 6-hour Cron Trigger (`0 */6 * * *`) for Topic Radar.

## 2. Core Architecture (Dual Storage Layer)
The codebase transparently supports **both** local filesystem storage and Cloudflare D1:

- `src/lib/cf-env.ts` detects the Cloudflare Workers runtime (`navigator.userAgent === "Cloudflare-Workers"`) and exposes `getD1()` / `getCfEnvVar()`.
- `src/lib/content-fs.ts` is the unified data access layer: when D1 is bound, calls delegate to `src/lib/content-d1.ts`; otherwise they read/write `content/`.
- `src/lib/accounts.ts` and `src/lib/radar-engine.ts` follow the same dual FS/D1 pattern.
- **Database Schema:** `migrations/0001_init.sql` defines `categories`, `posts`, `books`, `book_chapters`, `media_items`, `users`, `radar_state`, and `app_meta`. Seed SQL (`migrations/0002_seed.sql`) is generated from `content/` via `scripts/generate-d1-seed.mjs`.
- **Worker Bundle Optimization (`vite.config.ts`):** `shiki`, `mermaid`, and `pdfjs-dist` are strictly client-only (loaded inside `useEffect`) and stubbed in Vite `ssr`/`rsc` environments to stay under the 3 MB Cloudflare Workers Free limit.

## 3. Repository Structure
- `src/app/` — App Router pages & API routes:
  - **Pages:** `/`, `/posts/[slug]`, `/write`, `/edit/[slug]`, `/books`, `/books/[bookSlug]`, `/books/[bookSlug]/[chapterSlug]`, `/books/[bookSlug]/write`, `/books/[bookSlug]/edit/[chapterSlug]`, `/categories`, `/categories/[slug]`, `/library`, `/library/read/[filename]`, `/radar`, `/offline`.
  - **APIs (`/api/*`):** `posts`, `posts/[slug]`, `books`, `books/[bookSlug]`, `books/[bookSlug]/chapters`, `books/[bookSlug]/chapters/[chapterSlug]`, `categories`, `categories/[slug]`, `media`, `media/[...path]`, `upload`, `search`, `config`, `preferences`, `progress`, `auth/{login,logout,me,register}`, `radar`, `radar/run`, `radar/sources`.
- `src/components/` — UI & feature modules:
  - **Markdown (`components/markdown/`):** `MarkdownRenderer`, `CodeBlock` (Shiki), `MermaidDiagram`, `ImageLightbox`, `PdfEmbed`, `VideoEmbed`.
  - **Editor (`components/editor/`):** `StudioEditor`, `MediaDrawer`, `diagramTemplates`.
  - **PDF Reader (`components/pdf/`):** `PdfBookReader`, `PdfPageCanvas` (Web-Comic vertical scroll reader via `pdfjs-dist`).
  - **App Shell & UX:** `Navbar`, `MobileBottomNav`, `CommandSearch`, `HomeFeed`, `BooksGrid`, `BookSidebar`, `BookOverviewClient`, `BookManagerDrawer`, `NewBookModal`, `CategoryManager`, `LibraryClient`, `RadarClient`, `AppearanceMenu`, `ArticleReaderControls`, `ReadingProgressBar`, `TableOfContents`, `WeatherOverlay`, `PwaManager`, `ThemeProvider`, `LocaleProvider`, `AccountProvider`.
- `src/lib/` — Domain logic:
  - `types.ts` (all TypeScript interfaces), `site-config.ts` (site metadata + 12 default categories), `content-fs.ts`, `content-d1.ts`, `cf-env.ts`, `accounts.ts`, `radar-engine.ts`, `radar-scheduler.ts`, `reader-themes.ts`, `i18n.ts`, `slugify.ts`, `api-utils.ts`.
- `src/instrumentation.ts` — Starts `radar-scheduler.ts` automatically in Node.js runtime (skipped on Cloudflare Workers, which uses `worker/index.ts` `scheduled()`).
- `content/` — Local content store (~95 Markdown posts, 2 multi-chapter books: `java-backend-handbook` & `system-design-field-guide`, `categories.json`, `radar.json`, `media/`, `accounts/`).
- `worker/index.ts` — Cloudflare Workers entrypoint wrapping `vinext/server/fetch-handler` and `scheduled()` Radar cron.
- `scripts/` — `generate-d1-seed.mjs` (content -> D1 seed), `fetch-radar.mjs` (CLI trigger for `/api/radar/run`), `generate-pwa-icons.mjs`.
- `public/` — `sw.js` (PWA Service Worker), `pdf.worker.min.mjs` (copied via `postinstall`), PWA icons, and static media.

## 4. Key Features
1. **Bilingual Technical Blog (EN/VI):** Markdown with frontmatter (`gray-matter`), series/part grouping, `translationSlug` linking, auto-detected badges (`Diagram`, `Video`, `Math`, `Code`, `PDF`), reading time estimation, KaTeX math, Mermaid diagrams, and Shiki code highlighting.
2. **Multi-Chapter Books:** GitBook-style layout with sidebar TOC, parts, chapter ordering, and in-app chapter editor.
3. **Media Library & Web-Comic PDF Reader:** Upload/manage images, videos, and PDFs; inline edit title/category; full-screen PDF reading at `/library/read/[filename]`.
4. **Topic Radar:** Automated ingestion from RSS, Dev.to, and Hacker News feeds with URL deduplication (`seenUrls`), topic filtering, auto-publish/draft mode, and run logs.
5. **Accounts, Preferences & Reading Progress:** Username/password auth (`scrypt` + HMAC-signed `folio_session` cookie, 30-day TTL) syncing reader settings and per-post/per-chapter reading progress (0–100% + manual read/unread).
6. **13 Themes + Seasonal Weather Effects:** `oat`, `paper`, `sepia`, `sage`, `dusk`, `espresso`, `amoled`, plus `spring`, `summer`, `autumn`, `winter`, `rainy`, `christmas` with canvas/CSS weather overlays (`petals`, `sunbeams`, `leaves`, `snow`, `rain`, `christmas`), warm filter, font family (`serif`/`sans`), font size, and line height controls.
7. **PWA Support:** Web manifest (`src/app/manifest.ts`), Service Worker (`public/sw.js`), `/offline` fallback page, and mobile bottom navigation.

## 5. Commands
- `npm run dev` — Local Next.js dev server (FS mode)
- `npm run dev:vinext` — Local Vite/Cloudflare Workers dev server (port 3001)
- `npm run build` / `npm run build:vinext` — Production builds
- `npm run deploy:vinext` — Deploy to Cloudflare Workers
- `npm run typecheck` / `npm run lint` — TypeScript & ESLint checks
- `npm run radar:fetch` — Trigger Topic Radar via CLI
- `node scripts/generate-d1-seed.mjs` — Regenerate `migrations/0002_seed.sql` from `content/`

## 6. Important Conventions & Gotchas for AI Contributors
- **Keep FS and D1 in parity:** Any schema or data-layer change must update `src/lib/content-fs.ts`, `src/lib/content-d1.ts`, `migrations/0001_init.sql`, and `scripts/generate-d1-seed.mjs`.
- **Keep heavy libs client-only:** Never import `shiki`, `mermaid`, or `pdfjs-dist` in Server Components or SSR-executed module scopes (breaks Workers bundle size / stubbing).
- **Read-only mode awareness:** Storage writes check `isReadOnlyMode()` and throw `ReadOnlyModeError`.
- **Font/Theme hydration:** `src/app/layout.tsx` injects an inline `themeInitScript` in `<head>` to prevent FOUC across the 13 themes.
