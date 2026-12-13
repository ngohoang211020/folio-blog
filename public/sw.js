const CACHE_VERSION = "folio-pwa-v7";
const PAGE_CACHE = "folio-pages-v7";
const STATIC_CACHE = "folio-static-v7";
const API_CACHE = "folio-api-v7";
const IS_LOCAL_DEV = ["localhost", "127.0.0.1", "[::1]"].includes(self.location.hostname);

const PRECACHE_URLS = [
  "/",
  "/offline",
  "/books",
  "/categories",
  "/library",
  "/radar",
  "/manifest.webmanifest",
  "/icons/icon-192.png",
  "/icons/icon-512.png",
];

self.addEventListener("install", (event) => {
  event.waitUntil(
    caches.open(PAGE_CACHE).then((cache) =>
      Promise.allSettled(
        PRECACHE_URLS.map((url) =>
          fetch(url, { cache: "reload" })
            .then((res) => {
              if (res && res.ok) {
                return cache.put(url, res);
              }
              return undefined;
            })
            .catch(() => undefined)
        )
      )
    )
  );
  self.skipWaiting();
});

self.addEventListener("activate", (event) => {
  const validCaches = new Set([CACHE_VERSION, PAGE_CACHE, STATIC_CACHE, API_CACHE]);
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(
          keys
            .filter((k) => k.startsWith("folio-") && !validCaches.has(k))
            .map((k) => caches.delete(k))
        )
      )
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (event) => {
  const { request } = event;
  if (request.method !== "GET") return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  // Local dev: never cache. Turbopack reuses chunk filenames while their
  // contents change, so Cache-First would serve stale CSS/JS forever.
  if (IS_LOCAL_DEV) return;

  // Never intercept byte-range requests (critical for PDF & video streaming),
  // Next.js App Router RSC flight requests, uploads, or live radar trigger calls.
  if (request.headers.has("range")) return;
  if (request.headers.get("RSC") === "1" || url.searchParams.has("_rsc")) return;
  if (
    url.pathname.startsWith("/api/radar/run") ||
    url.pathname.startsWith("/api/upload") ||
    url.pathname.startsWith("/api/auth") ||
    url.pathname.startsWith("/api/progress") ||
    url.pathname.startsWith("/api/preferences")
  ) {
    return;
  }
  if (url.pathname === "/sw.js") return;

  // HTML page navigations -> Network-First with Offline fallback
  if (request.mode === "navigate") {
    event.respondWith(
      fetch(request)
        .then((response) => {
          if (response && response.ok && response.status === 200) {
            const copy = response.clone();
            caches.open(PAGE_CACHE).then((cache) => cache.put(request, copy));
          }
          return response;
        })
        .catch(async () => {
          const cached = await caches.match(request);
          if (cached) return cached;
          const offline = await caches.match("/offline");
          return offline || new Response("Offline", { status: 503, statusText: "Offline" });
        })
    );
    return;
  }

  // Immutable static bundles, icons, and PDF.js worker -> Cache-First
  if (
    url.pathname.startsWith("/_next/static/") ||
    url.pathname.startsWith("/icons/") ||
    url.pathname === "/pdf.worker.min.mjs"
  ) {
    event.respondWith(
      caches.open(STATIC_CACHE).then(async (cache) => {
        const cached = await cache.match(request);
        if (cached) return cached;
        const fresh = await fetch(request);
        if (fresh && fresh.ok && fresh.status === 200) {
          cache.put(request, fresh.clone());
        }
        return fresh;
      })
    );
    return;
  }

  // Read-only content JSON APIs -> Stale-While-Revalidate
  if (
    url.pathname === "/api/posts" ||
    url.pathname === "/api/books" ||
    url.pathname === "/api/categories"
  ) {
    event.respondWith(
      caches.open(API_CACHE).then(async (cache) => {
        const cached = await cache.match(request);
        const networkPromise = fetch(request)
          .then((res) => {
            if (res && res.ok && res.status === 200) {
              cache.put(request, res.clone());
            }
            return res;
          })
          .catch(() => cached);
        return cached || (await networkPromise);
      })
    );
  }
});
