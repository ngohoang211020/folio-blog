"use client";

import React, { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  BookOpen,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Circle,
  Clock,
  Code2,
  FileText,
  Film,
  FolderOpen,
  LogIn,
  PenSquare,
  Radio,
  Search,
  Sigma,
  Workflow,
} from "lucide-react";
import type {
  BookWithChapters,
  CategoryWithCounts,
  ContentBadge,
  PostMeta,
} from "@/lib/types";
import { SITE_CONFIG } from "@/lib/site-config";
import { sortPostsOrdered } from "@/lib/slugify";
import { useLocale } from "./LocaleProvider";
import { useAccount } from "./AccountProvider";
import { CategoryIcon } from "./CategoryIcon";

interface HomeFeedProps {
  posts: PostMeta[];
  draftPosts: PostMeta[];
  books: BookWithChapters[];
  categories: CategoryWithCounts[];
  readOnly: boolean;
}

function formatDate(iso: string, locale: "en" | "vi"): string {
  try {
    return new Date(iso).toLocaleDateString(locale === "vi" ? "vi-VN" : "en-US", {
      month: "short",
      day: "numeric",
      year: "numeric",
    });
  } catch {
    return iso;
  }
}

function BadgeChip({ badge }: { badge: ContentBadge }) {
  const icon =
    badge === "Diagram" ? (
      <Workflow className="h-3 w-3" />
    ) : badge === "Video" ? (
      <Film className="h-3 w-3" />
    ) : badge === "Math" ? (
      <Sigma className="h-3 w-3" />
    ) : badge === "PDF" ? (
      <FileText className="h-3 w-3" />
    ) : (
      <Code2 className="h-3 w-3" />
    );

  return (
    <span className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] bg-[var(--bg)] px-1.5 py-0.5 text-[0.6875rem] font-medium text-[var(--ink-muted)]">
      {icon}
      {badge}
    </span>
  );
}

export function HomeFeed({
  posts,
  draftPosts,
  books,
  categories,
  readOnly,
}: HomeFeedProps) {
  const { locale, t } = useLocale();
  const { user, getProgress, toggleReadStatus, openAuthModal } = useAccount();
  const [selectedCategory, setSelectedCategory] = useState<string>("all");
  const [tab, setTab] = useState<"published" | "drafts">("published");
  const [sortOrder, setSortOrder] = useState<"ordered" | "newest">("ordered");
  const [langFilter, setLangFilter] = useState<"all" | "en" | "vi">("all");
  const [readFilter, setReadFilter] = useState<"all" | "unread" | "in_progress" | "read">("all");
  const [filterText, setFilterText] = useState("");
  const [showAllTopicsMobile, setShowAllTopicsMobile] = useState(false);
  const [currentPage, setCurrentPage] = useState(1);

  const PAGE_SIZE = 10;

  useEffect(() => {
    setCurrentPage(1);
  }, [selectedCategory, tab, langFilter, readFilter, sortOrder, filterText]);

  const categoryMap = useMemo(
    () => new Map(categories.map((c) => [c.slug, c])),
    [categories]
  );

  const sourcePosts = tab === "published" ? posts : draftPosts;

  const progressSummary = useMemo(() => {
    if (!user) {
      return { readCount: 0, inProgressCount: 0, unreadCount: posts.length };
    }
    let readCount = 0;
    let inProgressCount = 0;
    for (const p of posts) {
      const entry = user.progress?.[`post:${p.slug}`];
      if (entry?.completed) {
        readCount += 1;
      } else if (entry && entry.progress > 0 && entry.manualStatus !== "unread") {
        inProgressCount += 1;
      }
    }
    return {
      readCount,
      inProgressCount,
      unreadCount: Math.max(0, posts.length - readCount - inProgressCount),
    };
  }, [user, posts]);

  const filteredPosts = useMemo(() => {
    const q = filterText.trim().toLowerCase();
    const effectiveReadFilter = user ? readFilter : "all";
    const matched = sourcePosts.filter((post) => {
      if (selectedCategory !== "all" && post.category !== selectedCategory) {
        return false;
      }
      if (langFilter !== "all" && post.lang !== langFilter) {
        return false;
      }
      if (effectiveReadFilter !== "all") {
        const entry = getProgress(`post:${post.slug}`);
        const isDone = Boolean(entry?.completed);
        const isActive = !isDone && Boolean(entry && entry.progress > 0 && entry.manualStatus !== "unread");
        if (effectiveReadFilter === "read" && !isDone) return false;
        if (effectiveReadFilter === "in_progress" && !isActive) return false;
        if (effectiveReadFilter === "unread" && (isDone || isActive)) return false;
      }
      if (q) {
        const hay = `${post.title} ${post.excerpt} ${post.series ?? ""} ${post.tags.join(" ")} ${post.category}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });

    if (sortOrder === "ordered") {
      return sortPostsOrdered(matched);
    }
    return matched;
  }, [sourcePosts, selectedCategory, langFilter, readFilter, filterText, sortOrder, user, getProgress]);

  const activeCategoryObj =
    selectedCategory === "all" ? null : categoryMap.get(selectedCategory) ?? null;

  const totalPages = Math.max(1, Math.ceil(filteredPosts.length / PAGE_SIZE));
  const safePage = Math.min(currentPage, totalPages);
  const startIdx = (safePage - 1) * PAGE_SIZE;
  const endIdx = Math.min(startIdx + PAGE_SIZE, filteredPosts.length);
  const paginatedPosts = useMemo(
    () => filteredPosts.slice(startIdx, startIdx + PAGE_SIZE),
    [filteredPosts, startIdx]
  );

  const visiblePages = useMemo(() => {
    if (totalPages <= 7) {
      return Array.from({ length: totalPages }, (_, i) => i + 1);
    }
    const pages: Array<number | "..."> = [1];
    const left = Math.max(2, safePage - 1);
    const right = Math.min(totalPages - 1, safePage + 1);
    if (left > 2) pages.push("...");
    for (let p = left; p <= right; p += 1) pages.push(p);
    if (right < totalPages - 1) pages.push("...");
    pages.push(totalPages);
    return pages;
  }, [safePage, totalPages]);

  const goToPage = (page: number) => {
    const clamped = Math.min(totalPages, Math.max(1, page));
    setCurrentPage(clamped);
    if (typeof window !== "undefined") {
      window.scrollTo({ top: 0, behavior: "smooth" });
    }
  };

  return (
    <div className="min-h-screen">
      {/* Warm Notebook Category Ribbon */}
      <div className="border-b border-[var(--border)] bg-[var(--surface)]/80 backdrop-blur-xs">
        <div className="mx-auto flex max-w-7xl flex-wrap items-center gap-1.5 px-4 py-2.5 sm:px-6 lg:px-8">
          <button
            type="button"
            onClick={() => setSelectedCategory("all")}
            className={`shrink-0 rounded-lg border px-2.5 py-1 text-[0.75rem] font-semibold transition-colors ${
              selectedCategory === "all"
                ? "border-black/15 bg-[var(--accent)] text-white shadow-[2px_2px_0_0_var(--shadow-color)]"
                : "border-[var(--border)] bg-[var(--bg)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--ink)]"
            }`}
          >
            {t.feed.allTopics} ({posts.length})
          </button>

          {categories.map((cat, idx) => {
            const active = selectedCategory === cat.slug;
            const mobileCollapsed = !showAllTopicsMobile && idx >= 5 && !active;
            return (
              <button
                key={cat.slug}
                type="button"
                onClick={() => setSelectedCategory(cat.slug)}
                className={`${
                  mobileCollapsed ? "hidden md:inline-flex" : "inline-flex"
                } shrink-0 items-center gap-1.5 rounded-lg border px-2.5 py-1 text-[0.75rem] font-medium transition-colors ${
                  active
                    ? "border-black/15 bg-[var(--accent)] font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)]"
                    : "border-[var(--border)] bg-[var(--surface)] text-[var(--ink)] hover:border-[var(--accent)]"
                }`}
              >
                <span
                  className="h-2 w-2 rounded-full"
                  style={{ backgroundColor: active ? "#FFFFFF" : cat.color }}
                />
                <span>{cat.name}</span>
              </button>
            );
          })}

          {categories.length > 5 && (
            <button
              type="button"
              onClick={() => setShowAllTopicsMobile((v) => !v)}
              aria-expanded={showAllTopicsMobile}
              className="inline-flex shrink-0 items-center rounded-lg border border-dashed border-[var(--border)] bg-[var(--bg)] px-2.5 py-1 font-mono text-[0.75rem] font-semibold text-[var(--accent)] md:hidden"
            >
              {showAllTopicsMobile ? "−" : `+${categories.length - 5}`}
            </button>
          )}
        </div>
      </div>

      {/* Main Content Layout */}
      <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 gap-10 lg:grid-cols-12">
          {/* Editorial Feed Column */}
          <div className="lg:col-span-8">
            <div className="mb-6 flex flex-col gap-3 border-b border-dashed border-[var(--border)] pb-5 sm:flex-row sm:items-end sm:justify-between">
              <div>
                <span className="font-hand text-lg text-[var(--accent)]">
                  {t.feed.marginNote}
                </span>
                <h1 className="mt-0.5 font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
                  {activeCategoryObj ? activeCategoryObj.name : SITE_CONFIG.name}
                </h1>
                <p className="mt-1.5 max-w-2xl text-sm text-[var(--ink-muted)]">
                  {activeCategoryObj
                    ? activeCategoryObj.description
                    : t.feed.casualIntro}
                </p>
              </div>

              {activeCategoryObj && (
                <Link
                  href={`/categories/${activeCategoryObj.slug}`}
                  className="inline-flex shrink-0 items-center gap-1.5 text-xs font-semibold text-[var(--accent)] hover:underline"
                >
                  <span>{t.feed.openTopicHub}</span>
                  <ArrowRight className="h-3.5 w-3.5" />
                </Link>
              )}
            </div>

            {/* Sub-bar: Tabs, Language Filter, Sort & Search */}
            <div className="mb-6 flex flex-wrap items-center justify-between gap-2.5">
              <div className="flex flex-wrap items-center gap-2">
                <div className="flex items-center gap-1 rounded-lg border border-[var(--border)] bg-[var(--surface-soft)] p-1">
                  <button
                    type="button"
                    onClick={() => setTab("published")}
                    className={`rounded-md px-3 py-1 text-xs font-medium transition-colors ${
                      tab === "published"
                        ? "bg-[var(--surface)] font-semibold text-[var(--ink)] shadow-2xs"
                        : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                    }`}
                  >
                    {t.feed.published} ({posts.length})
                  </button>
                  {draftPosts.length > 0 && (
                    <button
                      type="button"
                      onClick={() => setTab("drafts")}
                      className={`rounded-md px-3 py-1 text-xs font-medium transition-colors ${
                        tab === "drafts"
                          ? "bg-[var(--surface)] font-semibold text-[var(--ink)] shadow-2xs"
                          : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                      }`}
                    >
                      {t.feed.drafts} ({draftPosts.length})
                    </button>
                  )}
                </div>

                {/* Language Filter (All | EN | VI) */}
                <div
                  role="group"
                  aria-label="Filter posts by language"
                  className="flex items-center gap-0.5 rounded-lg border border-[var(--border)] bg-[var(--surface-soft)] p-1 text-xs"
                >
                  {(
                    [
                      { key: "all", label: t.feed.allLangs },
                      { key: "en", label: "EN" },
                      { key: "vi", label: "VI" },
                    ] as const
                  ).map((item) => (
                    <button
                      key={item.key}
                      type="button"
                      onClick={() => setLangFilter(item.key)}
                      className={`rounded-md px-2.5 py-1 font-medium transition-colors ${
                        langFilter === item.key
                          ? "bg-[var(--accent)] font-semibold text-white"
                          : "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                      }`}
                    >
                      {item.label}
                    </button>
                  ))}
                </div>

                {/* Account-tied Read Status Filter */}
                {user && (
                  <select
                    value={readFilter}
                    onChange={(e) =>
                      setReadFilter(
                        e.target.value as "all" | "unread" | "in_progress" | "read"
                      )
                    }
                    aria-label={t.account.readProgressTitle}
                    className="rounded-lg border border-[var(--border)] bg-[var(--surface-soft)] px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                  >
                    <option value="all">{t.account.allStatus}</option>
                    <option value="unread">
                      {t.account.unread} ({progressSummary.unreadCount})
                    </option>
                    <option value="in_progress">
                      {t.account.inProgress} ({progressSummary.inProgressCount})
                    </option>
                    <option value="read">
                      {t.account.read} ({progressSummary.readCount})
                    </option>
                  </select>
                )}
              </div>

              <div className="flex flex-wrap items-center gap-2">
                <select
                  value={sortOrder}
                  onChange={(e) => setSortOrder(e.target.value as "ordered" | "newest")}
                  aria-label="Sort order"
                  className="rounded-lg border border-[var(--border)] bg-[var(--surface-soft)] px-2.5 py-1.5 text-xs font-medium text-[var(--ink)] focus:border-[var(--accent)] focus:outline-none"
                >
                  <option value="ordered">{t.feed.ordered}</option>
                  <option value="newest">{t.feed.newest}</option>
                </select>

                <div className="relative w-full sm:w-44">
                  <Search className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[var(--ink-muted)]" />
                  <input
                    type="text"
                    value={filterText}
                    onChange={(e) => setFilterText(e.target.value)}
                    placeholder={t.feed.filterPlaceholder}
                    className="w-full rounded-lg border border-[var(--border)] bg-[var(--surface)] py-1.5 pl-8 pr-3 text-xs text-[var(--ink)] placeholder-[var(--ink-muted)] focus:border-[var(--accent)] focus:outline-none"
                  />
                </div>
              </div>
            </div>

            {/* Article List */}
            {filteredPosts.length === 0 ? (
              <div className="paper-card rounded-2xl p-12 text-center">
                <p className="font-serif text-lg font-semibold text-[var(--ink)]">
                  {t.feed.noMatchesTitle}
                </p>
                <p className="mt-1 text-sm text-[var(--ink-muted)]">
                  {t.feed.noMatchesSubtitle}
                </p>
                <Link
                  href={
                    selectedCategory !== "all"
                      ? `/write?category=${encodeURIComponent(selectedCategory)}`
                      : "/write"
                  }
                  className="mt-4 inline-flex items-center gap-2 rounded-lg bg-[var(--accent)] px-4 py-2 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
                >
                  <PenSquare className="h-3.5 w-3.5" />
                  {t.feed.writeNewPost}
                </Link>
              </div>
            ) : (
              <div className="divide-y divide-dashed divide-[var(--border)]">
                {paginatedPosts.map((post) => {
                  const cat = categoryMap.get(post.category);
                  const entry = user ? getProgress(`post:${post.slug}`) : undefined;
                  const isRead = Boolean(entry?.completed);
                  const pct = entry?.progress ?? 0;
                  return (
                    <article
                      key={post.slug}
                      className="group relative py-7 first:pt-2"
                    >
                      <div className="flex flex-col gap-5 sm:flex-row sm:items-start sm:justify-between">
                        <div className="min-w-0 flex-1">
                          <div className="mb-2 flex flex-wrap items-center gap-2 text-xs text-[var(--ink-muted)]">
                            <Link
                              href={`/categories/${post.category}`}
                              className="inline-flex items-center gap-1.5 font-semibold text-[var(--ink)] hover:text-[var(--accent)]"
                            >
                              <span
                                className="h-2 w-2 rounded-full"
                                style={{ backgroundColor: cat?.color ?? "#C85A32" }}
                              />
                              <span>{cat?.name ?? post.category}</span>
                            </Link>
                            <span>·</span>
                            <time dateTime={post.createdAt}>
                              {formatDate(post.createdAt, locale)}
                            </time>
                            <span>·</span>
                            <span className="inline-flex items-center gap-1">
                              <Clock className="h-3 w-3" />
                              {post.readingTime} {t.feed.minRead}
                            </span>

                            <span
                              className={`rounded px-1.5 py-0.5 font-mono text-[0.625rem] font-bold uppercase ${
                                post.lang === "vi"
                                  ? "bg-[var(--accent-soft)] text-[var(--accent)]"
                                  : "border border-[var(--border)] bg-[var(--bg)] text-[var(--ink-muted)]"
                              }`}
                            >
                              {post.lang.toUpperCase()}
                            </span>

                            {post.series && post.part && (
                              <span className="rounded-md border border-[var(--accent)]/30 bg-[var(--accent-soft)] px-2 py-0.5 text-[0.625rem] font-semibold text-[var(--accent)]">
                                {post.series} · Part {post.part}
                              </span>
                            )}
                            {(post.autoFetched || post.sourceName) && (
                              <span className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] bg-[var(--bg)] px-2 py-0.5 text-[0.625rem] font-medium text-[var(--ink-muted)]">
                                <Radio className="h-2.5 w-2.5 text-[var(--accent)]" />
                                {t.nav.radar} · {post.sourceName ?? "Feed"}
                              </span>
                            )}
                            {post.status === "draft" && (
                              <span className="rounded-md bg-amber-100 px-2 py-0.5 text-[0.625rem] font-semibold uppercase tracking-wide text-amber-800 dark:bg-amber-950 dark:text-amber-300">
                                {t.editor.draft}
                              </span>
                            )}
                            {user && isRead && (
                              <span className="inline-flex items-center gap-1 rounded-md border border-[var(--accent)]/40 bg-[var(--accent-soft)] px-2 py-0.5 text-[0.625rem] font-bold text-[var(--accent)]">
                                <CheckCircle2 className="h-3 w-3" />
                                {t.account.completedBadge}
                              </span>
                            )}
                            {user && !isRead && pct > 0 && entry?.manualStatus !== "unread" && (
                              <span className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] bg-[var(--bg)] px-2 py-0.5 font-mono text-[0.625rem] font-semibold text-[var(--ink-muted)]">
                                {pct}%
                              </span>
                            )}
                          </div>

                          <Link href={`/posts/${post.slug}`} className="block">
                            <h2 className="font-serif text-xl font-bold leading-snug tracking-tight text-[var(--ink)] transition-colors group-hover:text-[var(--accent)] sm:text-2xl">
                              {post.title}
                            </h2>
                            <p className="mt-2 line-clamp-2 text-sm leading-relaxed text-[var(--ink-muted)]">
                              {post.excerpt}
                            </p>
                          </Link>

                          <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
                            <div className="flex flex-wrap items-center gap-1.5">
                              {post.badges.map((badge) => (
                                <BadgeChip key={badge} badge={badge} />
                              ))}
                              {post.tags.slice(0, 3).map((tag) => (
                                <span
                                  key={tag}
                                  className="rounded-md bg-[var(--surface-soft)] px-2 py-0.5 font-mono text-[0.6875rem] text-[var(--ink-muted)]"
                                >
                                  #{tag}
                                </span>
                              ))}
                            </div>

                            <div className="flex items-center gap-2">
                              {user && (
                                <button
                                  type="button"
                                  onClick={() =>
                                    void toggleReadStatus({
                                      key: `post:${post.slug}`,
                                      type: "post",
                                      slug: post.slug,
                                    })
                                  }
                                  className={`inline-flex items-center gap-1 rounded-md px-2 py-1 text-xs font-medium transition-colors ${
                                    isRead
                                      ? "bg-[var(--accent-soft)] text-[var(--accent)]"
                                      : "text-[var(--ink-muted)] hover:bg-[var(--surface-soft)] hover:text-[var(--ink)]"
                                  }`}
                                >
                                  {isRead ? (
                                    <>
                                      <CheckCircle2 className="h-3.5 w-3.5" />
                                      <span>{t.account.completedBadge}</span>
                                    </>
                                  ) : (
                                    <>
                                      <Circle className="h-3.5 w-3.5" />
                                      <span>{t.account.markRead}</span>
                                    </>
                                  )}
                                </button>
                              )}

                              {!readOnly && (
                                <Link
                                  href={`/edit/${post.slug}`}
                                  className="inline-flex items-center gap-1 rounded-md px-2 py-1 text-xs font-medium text-[var(--ink-muted)] opacity-80 transition-opacity hover:bg-[var(--surface-soft)] hover:text-[var(--ink)] sm:opacity-0 sm:group-hover:opacity-100"
                                >
                                  <PenSquare className="h-3.5 w-3.5" />
                                  {t.feed.edit}
                                </Link>
                              )}
                            </div>
                          </div>
                        </div>

                        {post.coverImage && (
                          <Link
                            href={`/posts/${post.slug}`}
                            className="shrink-0 overflow-hidden rounded-xl border border-[var(--border)] bg-[var(--surface)] sm:w-44"
                          >
                            <img
                              src={post.coverImage}
                              alt={post.title}
                              className="h-28 w-full object-cover transition-transform duration-200 group-hover:scale-105"
                            />
                          </Link>
                        )}
                      </div>
                    </article>
                  );
                })}
              </div>
            )}

            {/* Pagination Bar */}
            {filteredPosts.length > PAGE_SIZE && (
              <nav
                aria-label="Pagination"
                className="mt-8 flex flex-wrap items-center justify-between gap-3 border-t border-dashed border-[var(--border)] pt-6 text-xs"
              >
                <span className="font-mono text-[0.6875rem] text-[var(--ink-muted)]">
                  {t.feed.showing} {startIdx + 1}–{endIdx} {t.feed.of} {filteredPosts.length}
                </span>

                <div className="flex items-center gap-1">
                  <button
                    type="button"
                    onClick={() => goToPage(safePage - 1)}
                    disabled={safePage <= 1}
                    className="inline-flex items-center gap-1 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1.5 font-medium text-[var(--ink)] transition-colors hover:border-[var(--accent)] disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    <ChevronLeft className="h-3.5 w-3.5" />
                    <span className="hidden sm:inline">{t.feed.prevPage}</span>
                  </button>

                  {visiblePages.map((p, idx) =>
                    p === "..." ? (
                      <span
                        key={`ellipsis-${idx}`}
                        className="px-2 py-1 font-mono text-[var(--ink-muted)]"
                      >
                        …
                      </span>
                    ) : (
                      <button
                        key={p}
                        type="button"
                        onClick={() => goToPage(p)}
                        aria-current={p === safePage ? "page" : undefined}
                        className={`min-w-[32px] rounded-lg border px-2 py-1.5 font-mono text-xs font-semibold transition-colors ${
                          p === safePage
                            ? "border-black/15 bg-[var(--accent)] text-white shadow-[2px_2px_0_0_var(--shadow-color)]"
                            : "border-[var(--border)] bg-[var(--surface)] text-[var(--ink)] hover:border-[var(--accent)]"
                        }`}
                      >
                        {p}
                      </button>
                    )
                  )}

                  <button
                    type="button"
                    onClick={() => goToPage(safePage + 1)}
                    disabled={safePage >= totalPages}
                    className="inline-flex items-center gap-1 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1.5 font-medium text-[var(--ink)] transition-colors hover:border-[var(--accent)] disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    <span className="hidden sm:inline">{t.feed.nextPage}</span>
                    <ChevronRight className="h-3.5 w-3.5" />
                  </button>
                </div>
              </nav>
            )}
          </div>

          {/* Right Sticky Sidebar */}
          <aside className="space-y-7 lg:col-span-4">
            <div className="sticky top-24 space-y-6">
              {/* Account Reading Progress Card */}
              <div className="paper-card rounded-xl p-5">
                <div className="flex items-center justify-between">
                  <h3 className="text-xs font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                    {t.account.readProgressTitle}
                  </h3>
                  {user && (
                    <span className="font-mono text-[0.6875rem] font-semibold text-[var(--accent)]">
                      @{user.username}
                    </span>
                  )}
                </div>

                {user ? (
                  <div className="mt-3">
                    <div className="flex items-baseline justify-between">
                      <span className="font-serif text-xl font-bold text-[var(--ink)]">
                        {progressSummary.readCount} / {posts.length}
                      </span>
                      <span className="font-mono text-xs text-[var(--ink-muted)]">
                        {posts.length > 0
                          ? Math.round((progressSummary.readCount / posts.length) * 100)
                          : 0}
                        %
                      </span>
                    </div>
                    <div className="mt-2 h-2 overflow-hidden rounded-full bg-[var(--bg)]">
                      <div
                        className="h-full rounded-full bg-[var(--accent)] transition-all"
                        style={{
                          width: `${
                            posts.length > 0
                              ? Math.round((progressSummary.readCount / posts.length) * 100)
                              : 0
                          }%`,
                        }}
                      />
                    </div>
                    <div className="mt-3 grid grid-cols-3 gap-1.5 text-center text-[0.6875rem]">
                      <button
                        type="button"
                        onClick={() => setReadFilter("read")}
                        className="rounded-lg border border-[var(--border)] bg-[var(--bg)] py-1.5 hover:border-[var(--accent)]"
                      >
                        <div className="font-mono font-bold text-[var(--ink)]">
                          {progressSummary.readCount}
                        </div>
                        <div className="text-[0.625rem] text-[var(--ink-muted)]">
                          {t.account.read}
                        </div>
                      </button>
                      <button
                        type="button"
                        onClick={() => setReadFilter("in_progress")}
                        className="rounded-lg border border-[var(--border)] bg-[var(--bg)] py-1.5 hover:border-[var(--accent)]"
                      >
                        <div className="font-mono font-bold text-[var(--ink)]">
                          {progressSummary.inProgressCount}
                        </div>
                        <div className="text-[0.625rem] text-[var(--ink-muted)]">
                          {t.account.inProgress}
                        </div>
                      </button>
                      <button
                        type="button"
                        onClick={() => setReadFilter("unread")}
                        className="rounded-lg border border-[var(--border)] bg-[var(--bg)] py-1.5 hover:border-[var(--accent)]"
                      >
                        <div className="font-mono font-bold text-[var(--ink)]">
                          {progressSummary.unreadCount}
                        </div>
                        <div className="text-[0.625rem] text-[var(--ink-muted)]">
                          {t.account.unread}
                        </div>
                      </button>
                    </div>
                  </div>
                ) : (
                  <div className="mt-2.5">
                    <p className="text-xs leading-relaxed text-[var(--ink-muted)]">
                      {t.account.guestPrompt}
                    </p>
                    <button
                      type="button"
                      onClick={() => openAuthModal("login")}
                      className="mt-3 inline-flex w-full items-center justify-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
                    >
                      <LogIn className="h-3.5 w-3.5" />
                      {t.account.signIn}
                    </button>
                  </div>
                )}
              </div>

              {/* Quick Actions */}
              <div className="paper-card rounded-xl p-5">
                <h3 className="text-xs font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  {t.feed.authorDeskTitle}
                </h3>
                <p className="mt-1.5 text-sm text-[var(--ink-muted)]">
                  {t.feed.authorDeskDesc}
                </p>
                <div className="mt-4 grid grid-cols-1 gap-2">
                  <Link
                    href="/write"
                    className="inline-flex items-center justify-center gap-2 rounded-lg bg-[var(--accent)] px-4 py-2 text-xs font-semibold text-white transition-colors hover:bg-[var(--accent-hover)]"
                  >
                    <PenSquare className="h-3.5 w-3.5" />
                    {t.feed.writeNewPost}
                  </Link>
                  <div className="grid grid-cols-2 gap-2">
                    <Link
                      href="/books?new=1"
                      className="inline-flex items-center justify-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs font-medium text-[var(--ink)] hover:border-[var(--accent)]"
                    >
                      <BookOpen className="h-3.5 w-3.5" />
                      {t.feed.newBookBtn}
                    </Link>
                    <Link
                      href="/library"
                      className="inline-flex items-center justify-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs font-medium text-[var(--ink)] hover:border-[var(--accent)]"
                    >
                      <FolderOpen className="h-3.5 w-3.5" />
                      {t.feed.mediaPdfsBtn}
                    </Link>
                  </div>
                  <Link
                    href="/radar"
                    className="inline-flex items-center justify-center gap-1.5 rounded-lg border border-dashed border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
                  >
                    <Radio className="h-3.5 w-3.5 text-[var(--accent)]" />
                    {t.radar.eyebrow} →
                  </Link>
                </div>
              </div>

              {/* Structured Books Shelf */}
              <div className="paper-card rounded-xl p-5">
                <div className="mb-4 flex items-center justify-between">
                  <h3 className="text-xs font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                    {t.feed.bookshelfTitle}
                  </h3>
                  <Link
                    href="/books"
                    className="text-xs font-semibold text-[var(--accent)] hover:underline"
                  >
                    {t.feed.allBooksLink}
                  </Link>
                </div>

                <div className="space-y-3">
                  {books.slice(0, 4).map((book) => {
                    const firstChapter = book.chapters[0];
                    const href = firstChapter
                      ? `/books/${book.slug}/${firstChapter.slug}`
                      : `/books/${book.slug}`;
                    return (
                      <Link
                        key={book.slug}
                        href={href}
                        className="group flex items-stretch overflow-hidden rounded-lg border border-[var(--border)] bg-[var(--bg)] transition-colors hover:border-[var(--accent)]"
                      >
                        <div
                          className="w-2 shrink-0"
                          style={{ backgroundColor: book.accentColor }}
                        />
                        <div className="min-w-0 flex-1 p-3">
                          <div className="flex items-center justify-between gap-2">
                            <span className="text-[0.6875rem] font-semibold uppercase tracking-wide text-[var(--ink-muted)]">
                              {categoryMap.get(book.category)?.name ?? book.category}
                            </span>
                            <span className="font-mono text-[0.6875rem] text-[var(--ink-muted)]">
                              {book.chapters.length} ch
                            </span>
                          </div>
                          <h4 className="mt-0.5 truncate font-serif text-sm font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                            {book.title}
                          </h4>
                          {book.subtitle && (
                            <p className="mt-0.5 line-clamp-1 text-xs text-[var(--ink-muted)]">
                              {book.subtitle}
                            </p>
                          )}
                        </div>
                      </Link>
                    );
                  })}
                </div>
              </div>

              {/* Topics Directory */}
              <div className="paper-card rounded-xl p-5">
                <div className="mb-3 flex items-center justify-between">
                  <h3 className="text-xs font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                    {t.feed.topicsTitle}
                  </h3>
                  <Link
                    href="/categories"
                    className="text-xs font-semibold text-[var(--accent)] hover:underline"
                  >
                    {t.feed.manageLink}
                  </Link>
                </div>
                <div className="flex flex-wrap gap-2">
                  {categories.map((cat) => (
                    <Link
                      key={cat.slug}
                      href={`/categories/${cat.slug}`}
                      className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2.5 py-1 text-xs font-medium text-[var(--ink)] transition-colors hover:border-[var(--accent)]"
                    >
                      <span style={{ color: cat.color }}>
                        <CategoryIcon icon={cat.icon} className="h-3.5 w-3.5" />
                      </span>
                      <span>{cat.name}</span>
                      <span className="font-mono text-[0.625rem] text-[var(--ink-muted)]">
                        {cat.postCount + cat.bookCount}
                      </span>
                    </Link>
                  ))}
                </div>
              </div>
            </div>
          </aside>
        </div>
      </main>
    </div>
  );
}
