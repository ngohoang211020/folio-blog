"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import type { PDFDocumentProxy } from "pdfjs-dist";
import {
  ArrowLeft,
  Bookmark,
  BookOpen,
  ChevronLeft,
  ChevronRight,
  Columns2,
  Download,
  FileText,
  List,
  Maximize2,
  Minimize2,
  NotebookPen,
  PanelLeft,
  ScrollText,
  Send,
  Sun,
  X,
  ZoomIn,
  ZoomOut,
} from "lucide-react";
import { useLocale } from "../LocaleProvider";
import { PdfPageCanvas, type PdfFilterMode } from "./PdfPageCanvas";

export type ReadingMode = "webcomic" | "single" | "spread";

interface OutlineItem {
  title: string;
  pageNumber: number | null;
  children: OutlineItem[];
}

interface PdfBookReaderProps {
  filename: string;
  title: string;
  url: string;
  category?: string;
}

export function PdfBookReader({
  filename,
  title,
  url,
  category,
}: PdfBookReaderProps) {
  const router = useRouter();
  const { t } = useLocale();
  const stageRef = useRef<HTMLDivElement>(null);

  const [pdfDoc, setPdfDoc] = useState<PDFDocumentProxy | null>(null);
  const [numPages, setNumPages] = useState(0);
  const [defaultAspect, setDefaultAspect] = useState(1.414);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState<string | null>(null);

  const [readingMode, setReadingMode] = useState<ReadingMode>("webcomic");
  const [gapless, setGapless] = useState(true);
  const [filterMode, setFilterMode] = useState<PdfFilterMode>("original");
  const [currentPage, setCurrentPage] = useState(1);
  const [jumpInput, setJumpInput] = useState("1");
  const [zoomScale, setZoomScale] = useState(1);
  const [containerWidth, setContainerWidth] = useState(820);

  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [sidebarTab, setSidebarTab] = useState<"outline" | "bookmarks">("outline");
  const [outline, setOutline] = useState<OutlineItem[]>([]);
  const [bookmarks, setBookmarks] = useState<number[]>([]);
  const [notesOpen, setNotesOpen] = useState(false);
  const [notesText, setNotesText] = useState("");
  const [zenMode, setZenMode] = useState(false);

  const progressKey = `folio-pdf-progress:${filename}`;
  const bookmarksKey = `folio-pdf-bookmarks:${filename}`;
  const notesKey = `folio-pdf-notes:${filename}`;

  // Measure available stage width responsively
  useEffect(() => {
    const updateWidth = () => {
      if (!stageRef.current) return;
      const w = stageRef.current.clientWidth;
      if (w > 0) setContainerWidth(w);
    };
    updateWidth();
    window.addEventListener("resize", updateWidth);
    return () => window.removeEventListener("resize", updateWidth);
  }, [sidebarOpen, notesOpen]);

  // Load saved bookmarks, study notes, and initial page progress
  useEffect(() => {
    try {
      const savedBm = localStorage.getItem(bookmarksKey);
      if (savedBm) {
        const parsed = JSON.parse(savedBm) as unknown;
        if (Array.isArray(parsed)) {
          setBookmarks(parsed.filter((n): n is number => typeof n === "number"));
        }
      }
      const savedNotes = localStorage.getItem(notesKey);
      if (savedNotes) setNotesText(savedNotes);

      const savedProg = localStorage.getItem(progressKey);
      if (savedProg) {
        const prog = JSON.parse(savedProg) as { page?: number };
        if (prog.page && prog.page >= 1) {
          setCurrentPage(prog.page);
          setJumpInput(String(prog.page));
        }
      }
    } catch {
      // Ignore storage access errors
    }
  }, [bookmarksKey, notesKey, progressKey]);

  // Persist reading progress whenever currentPage updates
  useEffect(() => {
    if (numPages <= 0) return;
    setJumpInput(String(currentPage));
    try {
      localStorage.setItem(
        progressKey,
        JSON.stringify({
          page: currentPage,
          totalPages: numPages,
          updatedAt: Date.now(),
        })
      );
    } catch {
      // Ignore storage errors
    }
  }, [currentPage, numPages, progressKey]);

  // Load PDF document via pdfjs-dist strictly on client
  useEffect(() => {
    let active = true;
    let loadedDoc: PDFDocumentProxy | null = null;

    async function loadPdf() {
      setLoading(true);
      setLoadError(null);
      try {
        const pdfjsLib = await import("pdfjs-dist");
        pdfjsLib.GlobalWorkerOptions.workerSrc = "/pdf.worker.min.mjs";

        const loadingTask = pdfjsLib.getDocument({
          url,
          rangeChunkSize: 65536,
        });
        const doc = await loadingTask.promise;
        loadedDoc = doc;
        if (!active) {
          await doc.destroy();
          return;
        }

        setPdfDoc(doc);
        setNumPages(doc.numPages);

        // Measure Page 1 aspect ratio for crisp skeleton heights
        try {
          const p1 = await doc.getPage(1);
          const vp = p1.getViewport({ scale: 1 });
          if (active && vp.width > 0) {
            setDefaultAspect(vp.height / vp.width);
          }
        } catch {
          // Fallback to A4 ratio
        }

        // Extract embedded PDF Outline / Chapters if available
        try {
          const rawOutline = await doc.getOutline();
          if (rawOutline && rawOutline.length > 0 && active) {
            const resolveDestPage = async (
              dest: string | Array<unknown> | null
            ): Promise<number | null> => {
              if (!dest) return null;
              try {
                const resolved =
                  typeof dest === "string" ? await doc.getDestination(dest) : dest;
                if (!Array.isArray(resolved) || resolved.length === 0) return null;
                const ref = resolved[0];
                if (typeof ref === "number") return ref + 1;
                if (ref && typeof ref === "object") {
                  const idx = await doc.getPageIndex(ref as never);
                  return idx + 1;
                }
              } catch {
                return null;
              }
              return null;
            };

            const mapOutline = async (
              nodes: Awaited<ReturnType<PDFDocumentProxy["getOutline"]>>
            ): Promise<OutlineItem[]> => {
              const out: OutlineItem[] = [];
              for (const node of nodes ?? []) {
                const pageNum = await resolveDestPage(node.dest);
                const children =
                  Array.isArray(node.items) && node.items.length > 0
                    ? await mapOutline(node.items)
                    : [];
                out.push({
                  title: node.title || "Untitled Section",
                  pageNumber: pageNum,
                  children,
                });
              }
              return out;
            };

            const parsedOutline = await mapOutline(rawOutline);
            if (active) setOutline(parsedOutline);
          }
        } catch {
          // Ignore outline errors on malformed PDFs
        }

        if (active) {
          setLoading(false);
        }
      } catch (err) {
        if (active) {
          setLoadError(
            err instanceof Error ? err.message : "Failed to load PDF document."
          );
          setLoading(false);
        }
      }
    }

    void loadPdf();

    return () => {
      active = false;
      if (loadedDoc) {
        void loadedDoc.destroy();
      }
    };
  }, [url]);

  const goToPage = useCallback(
    (target: number) => {
      if (numPages <= 0) return;
      const clamped = Math.min(numPages, Math.max(1, target));
      setCurrentPage(clamped);
      if (readingMode === "webcomic") {
        const el = document.getElementById(`pdf-page-${clamped}`);
        el?.scrollIntoView({ behavior: "smooth", block: "start" });
      } else {
        window.scrollTo({ top: 0, behavior: "smooth" });
      }
    },
    [numPages, readingMode]
  );

  const toggleBookmark = useCallback(() => {
    setBookmarks((prev) => {
      const next = prev.includes(currentPage)
        ? prev.filter((p) => p !== currentPage)
        : [...prev, currentPage].sort((a, b) => a - b);
      try {
        localStorage.setItem(bookmarksKey, JSON.stringify(next));
      } catch {
        // Ignore
      }
      return next;
    });
  }, [bookmarksKey, currentPage]);

  // Keyboard navigation shortcuts
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      const tag = (e.target as HTMLElement | null)?.tagName;
      if (tag === "INPUT" || tag === "TEXTAREA") return;

      if (e.key === "ArrowRight" || e.key.toLowerCase() === "j") {
        if (readingMode === "single") goToPage(currentPage + 1);
        else if (readingMode === "spread") goToPage(currentPage + 2);
      } else if (e.key === "ArrowLeft" || e.key.toLowerCase() === "k") {
        if (readingMode === "single") goToPage(currentPage - 1);
        else if (readingMode === "spread") goToPage(currentPage - 2);
      } else if (e.key.toLowerCase() === "b") {
        e.preventDefault();
        toggleBookmark();
      } else if (e.key.toLowerCase() === "f") {
        e.preventDefault();
        setZenMode((v) => !v);
      } else if (e.key === "=" || e.key === "+") {
        setZoomScale((z) => Math.min(1.8, +(z + 0.1).toFixed(2)));
      } else if (e.key === "-") {
        setZoomScale((z) => Math.max(0.6, +(z - 0.1).toFixed(2)));
      } else if (e.key === "Escape" && zenMode) {
        setZenMode(false);
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [currentPage, goToPage, readingMode, toggleBookmark, zenMode]);

  const handleNotesChange = (val: string) => {
    setNotesText(val);
    try {
      localStorage.setItem(notesKey, val);
    } catch {
      // Ignore
    }
  };

  const handleSendNotesToStudio = () => {
    const draftBody = notesText.trim()
      ? `## Study Notes: ${title}\n\n![${title}](${url})\n\n${notesText}`
      : `## Study Notes: ${title}\n\n![${title}](${url})\n\n`;
    try {
      localStorage.setItem(
        "folio-draft:post:blog:new",
        JSON.stringify({
          title: `Notes on ${title}`,
          excerpt: `Reading summary and annotations from ${title}.`,
          content: draftBody,
          savedAt: Date.now(),
        })
      );
    } catch {
      // Ignore
    }
    const catQuery = category ? `?category=${encodeURIComponent(category)}` : "";
    router.push(`/write${catQuery}`);
  };

  // Compute responsive page canvas width
  const pageWidthPx = useMemo(() => {
    const avail = Math.max(280, containerWidth - 32);
    if (readingMode === "spread" && avail >= 760) {
      return Math.min(600 * zoomScale, Math.floor((avail - 20) / 2));
    }
    const baseMax = readingMode === "webcomic" ? 860 : 820;
    return Math.min(avail, Math.floor(baseMax * zoomScale));
  }, [containerWidth, readingMode, zoomScale]);

  const pageNumbers = useMemo(
    () => Array.from({ length: numPages }, (_, i) => i + 1),
    [numPages]
  );

  const isBookmarked = bookmarks.includes(currentPage);
  const progressPct = numPages > 0 ? Math.round((currentPage / numPages) * 100) : 0;

  return (
    <div
      className={`flex min-h-[calc(100vh-4rem)] flex-col transition-colors ${
        filterMode === "night"
          ? "bg-[#120F0D] text-[#F3ECE2]"
          : filterMode === "sepia"
            ? "bg-[#EFE5D1] text-[#221D1A]"
            : "bg-[var(--bg)] text-[var(--ink)]"
      }`}
    >
      {/* Top Reader Control HUD */}
      {!zenMode ? (
        <header className="sticky top-16 z-30 border-b border-[var(--border)] bg-[var(--surface)]/95 px-3 py-2.5 backdrop-blur-md sm:px-5">
          <div className="mx-auto flex max-w-[1440px] flex-wrap items-center justify-between gap-2.5">
            {/* Left: Back + Title + Sidebar */}
            <div className="flex min-w-0 items-center gap-2">
              <Link
                href="/library"
                className="inline-flex shrink-0 items-center gap-1 rounded-lg px-2 py-1.5 text-xs font-medium text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
              >
                <ArrowLeft className="h-3.5 w-3.5" />
                <span className="hidden sm:inline">{t.pdfReader.library}</span>
              </Link>

              <button
                type="button"
                onClick={() => setSidebarOpen((v) => !v)}
                title={t.pdfReader.contents}
                className={`inline-flex shrink-0 items-center gap-1.5 rounded-lg border px-2.5 py-1.5 text-xs font-medium transition-colors ${
                  sidebarOpen
                    ? "border-[var(--accent)] bg-[var(--accent-soft)] text-[var(--accent)]"
                    : "border-[var(--border)] text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                }`}
              >
                <PanelLeft className="h-3.5 w-3.5" />
                <span className="hidden md:inline">{t.pdfReader.contents}</span>
              </button>

              <h1 className="max-w-[200px] truncate font-serif text-sm font-bold text-[var(--ink)] sm:max-w-xs">
                {title}
              </h1>
            </div>

            {/* Center: Mode Switcher + Page Counter */}
            <div className="flex flex-wrap items-center gap-2">
              <div className="inline-flex rounded-lg border border-[var(--border)] bg-[var(--bg)] p-0.5 text-xs">
                <button
                  type="button"
                  onClick={() => setReadingMode("webcomic")}
                  className={`inline-flex items-center gap-1.5 rounded-md px-2.5 py-1 font-medium transition-colors ${
                    readingMode === "webcomic"
                      ? "bg-[var(--accent)] text-white"
                      : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                  }`}
                >
                  <ScrollText className="h-3.5 w-3.5" />
                  <span>{t.pdfReader.webcomic}</span>
                </button>
                <button
                  type="button"
                  onClick={() => setReadingMode("single")}
                  className={`inline-flex items-center gap-1.5 rounded-md px-2.5 py-1 font-medium transition-colors ${
                    readingMode === "single"
                      ? "bg-[var(--accent)] text-white"
                      : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                  }`}
                >
                  <FileText className="h-3.5 w-3.5" />
                  <span>{t.pdfReader.single}</span>
                </button>
                <button
                  type="button"
                  onClick={() => setReadingMode("spread")}
                  className={`hidden items-center gap-1.5 rounded-md px-2.5 py-1 font-medium transition-colors md:inline-flex ${
                    readingMode === "spread"
                      ? "bg-[var(--accent)] text-white"
                      : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                  }`}
                >
                  <Columns2 className="h-3.5 w-3.5" />
                  <span>{t.pdfReader.spread}</span>
                </button>
              </div>

              {readingMode === "webcomic" && (
                <button
                  type="button"
                  onClick={() => setGapless((g) => !g)}
                  title="Toggle gapless web-comic strip vs spaced pages"
                  className="hidden rounded-lg border border-[var(--border)] px-2.5 py-1 text-xs font-medium text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)] sm:inline-block"
                >
                  {gapless ? t.pdfReader.gapless : t.pdfReader.spaced}
                </button>
              )}

              {/* Page Jump Input */}
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const num = Number.parseInt(jumpInput, 10);
                  if (!Number.isNaN(num)) goToPage(num);
                }}
                className="flex items-center gap-1 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2 py-1 text-xs"
              >
                <span className="text-[var(--ink-muted)]">{t.pdfReader.pageLabel}</span>
                <input
                  type="text"
                  inputMode="numeric"
                  value={jumpInput}
                  onChange={(e) => setJumpInput(e.target.value)}
                  aria-label="Jump to page"
                  className="w-10 bg-transparent text-center font-mono font-semibold text-[var(--ink)] focus:outline-none"
                />
                <span className="text-[var(--ink-muted)]">/ {numPages || "—"}</span>
              </form>
            </div>

            {/* Right: Zoom, Eye Filter, Bookmark, Notes, Zen, Download */}
            <div className="flex items-center gap-1.5">
              <div className="hidden items-center rounded-lg border border-[var(--border)] sm:flex">
                <button
                  type="button"
                  onClick={() => setZoomScale((z) => Math.max(0.6, +(z - 0.1).toFixed(2)))}
                  title="Zoom out (-)"
                  className="p-1.5 text-[var(--ink-muted)] hover:text-[var(--ink)]"
                >
                  <ZoomOut className="h-3.5 w-3.5" />
                </button>
                <button
                  type="button"
                  onClick={() => setZoomScale(1)}
                  title="Reset Fit Width"
                  className="px-1.5 font-mono text-[0.6875rem] font-medium text-[var(--ink)]"
                >
                  {Math.round(zoomScale * 100)}%
                </button>
                <button
                  type="button"
                  onClick={() => setZoomScale((z) => Math.min(1.8, +(z + 0.1).toFixed(2)))}
                  title="Zoom in (+)"
                  className="p-1.5 text-[var(--ink-muted)] hover:text-[var(--ink)]"
                >
                  <ZoomIn className="h-3.5 w-3.5" />
                </button>
              </div>

              <button
                type="button"
                onClick={() =>
                  setFilterMode((m) =>
                    m === "original" ? "sepia" : m === "sepia" ? "night" : "original"
                  )
                }
                title="Cycle reading theme: Original / Warm Sepia / Night"
                className="inline-flex items-center gap-1 rounded-lg border border-[var(--border)] px-2.5 py-1.5 text-xs font-medium capitalize text-[var(--ink)] hover:bg-[var(--surface-soft)]"
              >
                <Sun className="h-3.5 w-3.5" />
                <span className="hidden lg:inline">{filterMode}</span>
              </button>

              <button
                type="button"
                onClick={toggleBookmark}
                title="Bookmark page (B)"
                className={`rounded-lg border p-1.5 transition-colors ${
                  isBookmarked
                    ? "border-[var(--accent)] bg-[var(--accent-soft)] text-[var(--accent)]"
                    : "border-[var(--border)] text-[var(--ink-muted)] hover:bg-[var(--surface-soft)]"
                }`}
              >
                <Bookmark className={`h-3.5 w-3.5 ${isBookmarked ? "fill-current" : ""}`} />
              </button>

              <button
                type="button"
                onClick={() => setNotesOpen((v) => !v)}
                title={t.pdfReader.notesTitle}
                className={`inline-flex items-center gap-1 rounded-lg border px-2.5 py-1.5 text-xs font-medium transition-colors ${
                  notesOpen
                    ? "border-[var(--accent)] bg-[var(--accent-soft)] text-[var(--accent)]"
                    : "border-[var(--border)] text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                }`}
              >
                <NotebookPen className="h-3.5 w-3.5" />
                <span className="hidden xl:inline">{t.pdfReader.notes}</span>
              </button>

              <button
                type="button"
                onClick={() => setZenMode(true)}
                title="Zen Focus Mode (F)"
                className="rounded-lg border border-[var(--border)] p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
              >
                <Maximize2 className="h-3.5 w-3.5" />
              </button>

              <a
                href={url}
                download
                title="Download PDF"
                className="rounded-lg border border-[var(--border)] p-1.5 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
              >
                <Download className="h-3.5 w-3.5" />
              </a>
            </div>
          </div>
        </header>
      ) : (
        <button
          type="button"
          onClick={() => setZenMode(false)}
          className="fixed right-4 top-20 z-40 inline-flex items-center gap-1.5 rounded-full bg-black/80 px-3.5 py-1.5 text-xs font-semibold text-white shadow-lg backdrop-blur-sm hover:bg-black"
        >
          <Minimize2 className="h-3.5 w-3.5" />
          {t.pdfReader.exitZen} · {t.pdfReader.pageLabel} {currentPage}/{numPages}
        </button>
      )}

      {/* Main Reader Body */}
      <div className="mx-auto flex w-full max-w-[1440px] flex-1">
        {/* Left Contents / Bookmarks Drawer */}
        {sidebarOpen && !zenMode && (
          <aside className="w-72 shrink-0 border-r border-[var(--border)] bg-[var(--surface)] p-4">
            <div className="mb-3 flex items-center justify-between">
              <div className="flex gap-1 rounded-lg border border-[var(--border)] bg-[var(--bg)] p-0.5 text-xs">
                <button
                  type="button"
                  onClick={() => setSidebarTab("outline")}
                  className={`rounded-md px-2.5 py-1 font-medium ${
                    sidebarTab === "outline"
                      ? "bg-[var(--accent)] text-white"
                      : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                  }`}
                >
                  {t.pdfReader.contents}
                </button>
                <button
                  type="button"
                  onClick={() => setSidebarTab("bookmarks")}
                  className={`rounded-md px-2.5 py-1 font-medium ${
                    sidebarTab === "bookmarks"
                      ? "bg-[var(--accent)] text-white"
                      : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                  }`}
                >
                  {t.pdfReader.bookmarks} ({bookmarks.length})
                </button>
              </div>
              <button
                type="button"
                onClick={() => setSidebarOpen(false)}
                className="rounded p-1 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            {sidebarTab === "outline" ? (
              outline.length > 0 ? (
                <ul className="max-h-[70vh] space-y-1 overflow-y-auto text-xs">
                  {outline.map((item, idx) => (
                    <li key={idx}>
                      <button
                        type="button"
                        onClick={() => item.pageNumber && goToPage(item.pageNumber)}
                        disabled={!item.pageNumber}
                        className="flex w-full items-center justify-between gap-2 rounded-lg px-2.5 py-1.5 text-left text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                      >
                        <span className="truncate font-medium">{item.title}</span>
                        {item.pageNumber && (
                          <span className="shrink-0 font-mono text-[0.6875rem] text-[var(--ink-muted)]">
                            {item.pageNumber}
                          </span>
                        )}
                      </button>
                    </li>
                  ))}
                </ul>
              ) : (
                <div className="space-y-3">
                  <p className="text-xs text-[var(--ink-muted)]">
                    No embedded PDF outline found. Jump directly to any page:
                  </p>
                  <div className="grid max-h-[62vh] grid-cols-5 gap-1.5 overflow-y-auto">
                    {pageNumbers.map((p) => (
                      <button
                        key={p}
                        type="button"
                        onClick={() => goToPage(p)}
                        className={`rounded-lg py-1.5 font-mono text-xs font-medium ${
                          p === currentPage
                            ? "bg-[var(--accent)] text-white"
                            : "bg-[var(--bg)] text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                        }`}
                      >
                        {p}
                      </button>
                    ))}
                  </div>
                </div>
              )
            ) : bookmarks.length === 0 ? (
              <p className="py-8 text-center text-xs text-[var(--ink-muted)]">
                Press <kbd className="rounded border border-[var(--border)] bg-[var(--bg)] px-1.5 py-0.5">B</kbd> or click the bookmark icon to save pages.
              </p>
            ) : (
              <ul className="space-y-1.5 text-xs">
                {bookmarks.map((p) => (
                  <li key={p}>
                    <button
                      type="button"
                      onClick={() => goToPage(p)}
                      className="flex w-full items-center justify-between rounded-lg border border-[var(--border)] px-3 py-2 text-left hover:border-[var(--accent)]"
                    >
                      <span className="font-medium">
                        {t.pdfReader.pageLabel} {p}
                      </span>
                      <Bookmark className="h-3.5 w-3.5 fill-[var(--accent)] text-[var(--accent)]" />
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </aside>
        )}

        {/* Center PDF Stage */}
        <div
          ref={stageRef}
          className="relative flex-1 overflow-x-hidden px-3 py-6 sm:px-6"
        >
          {loading ? (
            <div className="flex flex-col items-center justify-center py-28 text-center">
              <BookOpen className="h-9 w-9 animate-pulse text-[var(--accent)]" />
              <p className="mt-3 text-sm font-medium">{t.pdfReader.loading}</p>
            </div>
          ) : loadError ? (
            <div className="mx-auto max-w-md rounded-2xl border border-rose-200 bg-rose-50 p-6 text-center text-sm text-rose-800 dark:border-rose-900 dark:bg-rose-950/40 dark:text-rose-200">
              <p className="font-semibold">Unable to render PDF</p>
              <p className="mt-1 text-xs opacity-90">{loadError}</p>
              <a
                href={url}
                target="_blank"
                rel="noopener noreferrer"
                className="mt-4 inline-block rounded-full bg-rose-700 px-4 py-1.5 text-xs font-semibold text-white"
              >
                Open Raw PDF
              </a>
            </div>
          ) : pdfDoc && readingMode === "webcomic" ? (
            <div className={`flex flex-col items-center ${gapless ? "gap-0" : "gap-5"}`}>
              {pageNumbers.map((pageNum) => (
                <PdfPageCanvas
                  key={pageNum}
                  pdfDoc={pdfDoc}
                  pageNumber={pageNum}
                  widthPx={pageWidthPx}
                  filterMode={filterMode}
                  defaultAspectRatio={defaultAspect}
                  lazy
                  showPageBadge={!gapless}
                  onVisible={(p) => setCurrentPage(p)}
                />
              ))}
            </div>
          ) : pdfDoc && readingMode === "single" ? (
            <div className="flex flex-col items-center">
              <div className="relative flex items-center justify-center">
                <button
                  type="button"
                  onClick={() => goToPage(currentPage - 1)}
                  disabled={currentPage <= 1}
                  aria-label="Previous page"
                  className="mr-3 hidden rounded-full border border-[var(--border)] bg-[var(--surface)] p-2.5 text-[var(--ink)] shadow-sm hover:border-[var(--accent)] disabled:opacity-30 sm:inline-flex"
                >
                  <ChevronLeft className="h-5 w-5" />
                </button>

                <PdfPageCanvas
                  pdfDoc={pdfDoc}
                  pageNumber={currentPage}
                  widthPx={pageWidthPx}
                  filterMode={filterMode}
                  defaultAspectRatio={defaultAspect}
                  showPageBadge
                />

                <button
                  type="button"
                  onClick={() => goToPage(currentPage + 1)}
                  disabled={currentPage >= numPages}
                  aria-label="Next page"
                  className="ml-3 hidden rounded-full border border-[var(--border)] bg-[var(--surface)] p-2.5 text-[var(--ink)] shadow-sm hover:border-[var(--accent)] disabled:opacity-30 sm:inline-flex"
                >
                  <ChevronRight className="h-5 w-5" />
                </button>
              </div>

              <div className="mt-5 flex items-center gap-3 sm:hidden">
                <button
                  type="button"
                  onClick={() => goToPage(currentPage - 1)}
                  disabled={currentPage <= 1}
                  className="rounded-full border border-[var(--border)] bg-[var(--surface)] px-4 py-1.5 text-xs font-semibold disabled:opacity-40"
                >
                  Prev
                </button>
                <span className="font-mono text-xs text-[var(--ink-muted)]">
                  {currentPage} / {numPages}
                </span>
                <button
                  type="button"
                  onClick={() => goToPage(currentPage + 1)}
                  disabled={currentPage >= numPages}
                  className="rounded-full border border-[var(--border)] bg-[var(--surface)] px-4 py-1.5 text-xs font-semibold disabled:opacity-40"
                >
                  Next
                </button>
              </div>
            </div>
          ) : pdfDoc && readingMode === "spread" ? (
            <div className="flex flex-col items-center">
              <div className="flex flex-wrap items-start justify-center gap-4">
                <PdfPageCanvas
                  pdfDoc={pdfDoc}
                  pageNumber={currentPage}
                  widthPx={pageWidthPx}
                  filterMode={filterMode}
                  defaultAspectRatio={defaultAspect}
                  showPageBadge
                />
                {currentPage + 1 <= numPages && (
                  <PdfPageCanvas
                    pdfDoc={pdfDoc}
                    pageNumber={currentPage + 1}
                    widthPx={pageWidthPx}
                    filterMode={filterMode}
                    defaultAspectRatio={defaultAspect}
                    showPageBadge
                  />
                )}
              </div>

              <div className="mt-5 flex items-center gap-3">
                <button
                  type="button"
                  onClick={() => goToPage(currentPage - 2)}
                  disabled={currentPage <= 1}
                  className="inline-flex items-center gap-1 rounded-full border border-[var(--border)] bg-[var(--surface)] px-4 py-1.5 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)] disabled:opacity-40"
                >
                  <ChevronLeft className="h-4 w-4" />
                  Prev Spread
                </button>
                <span className="font-mono text-xs text-[var(--ink-muted)]">
                  {t.pdfReader.pageLabel} {currentPage}
                  {currentPage + 1 <= numPages ? `–${currentPage + 1}` : ""} / {numPages}
                </span>
                <button
                  type="button"
                  onClick={() => goToPage(currentPage + 2)}
                  disabled={currentPage + 1 >= numPages}
                  className="inline-flex items-center gap-1 rounded-full border border-[var(--border)] bg-[var(--surface)] px-4 py-1.5 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)] disabled:opacity-40"
                >
                  Next Spread
                  <ChevronRight className="h-4 w-4" />
                </button>
              </div>
            </div>
          ) : null}
        </div>

        {/* Right Quick Study Notes Drawer */}
        {notesOpen && !zenMode && (
          <aside className="flex w-80 shrink-0 flex-col border-l border-[var(--border)] bg-[var(--surface)] p-4">
            <div className="mb-3 flex items-center justify-between">
              <div className="flex items-center gap-1.5 text-xs font-semibold text-[var(--ink)]">
                <List className="h-3.5 w-3.5 text-[var(--accent)]" />
                <span>{t.pdfReader.notesTitle}</span>
              </div>
              <button
                type="button"
                onClick={() => setNotesOpen(false)}
                className="rounded p-1 text-[var(--ink-muted)] hover:bg-[var(--surface-soft)]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <textarea
              value={notesText}
              onChange={(e) => handleNotesChange(e.target.value)}
              placeholder={`Jot Markdown takeaways while reading "${title}"…`}
              className="min-h-[340px] flex-1 resize-none rounded-xl border border-[var(--border)] bg-[var(--bg)] p-3 font-mono text-xs leading-relaxed text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
            />
            <button
              type="button"
              onClick={handleSendNotesToStudio}
              className="mt-3 inline-flex items-center justify-center gap-1.5 rounded-xl bg-[var(--accent)] px-3 py-2 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
            >
              <Send className="h-3.5 w-3.5" />
              {t.pdfReader.sendNotes}
            </button>
          </aside>
        )}
      </div>

      {/* Bottom Reading Scrubber Bar */}
      {!zenMode && numPages > 0 && (
        <footer className="sticky bottom-0 z-30 border-t border-[var(--border)] bg-[var(--surface)]/95 px-4 py-2 backdrop-blur-md">
          <div className="mx-auto flex max-w-4xl items-center gap-4">
            <span className="shrink-0 font-mono text-[0.6875rem] font-medium text-[var(--ink-muted)]">
              {t.pdfReader.pageLabel} {currentPage} / {numPages}
            </span>
            <input
              type="range"
              min={1}
              max={numPages}
              value={currentPage}
              onChange={(e) => goToPage(Number(e.target.value))}
              aria-label="Reading progress scrubber"
              className="h-1.5 w-full cursor-pointer accent-[var(--accent)]"
            />
            <span className="w-10 shrink-0 text-right font-mono text-[0.6875rem] font-semibold text-[var(--accent)]">
              {progressPct}%
            </span>
          </div>
        </footer>
      )}
    </div>
  );
}
