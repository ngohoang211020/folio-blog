"use client";

import React, { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowLeft,
  BookOpen,
  CheckCircle2,
  Menu,
  Plus,
  Settings2,
  X,
} from "lucide-react";
import type { BookChapterMeta, BookWithChapters, Category } from "@/lib/types";
import { BookManagerDrawer } from "./BookManagerDrawer";
import { useAccount } from "./AccountProvider";

interface BookSidebarProps {
  book: BookWithChapters;
  activeChapterSlug?: string;
  categories: Category[];
  readOnly: boolean;
}

export function BookSidebar({
  book,
  activeChapterSlug,
  categories,
  readOnly,
}: BookSidebarProps) {
  const [mobileOpen, setMobileOpen] = useState(false);
  const [managerOpen, setManagerOpen] = useState(false);
  const { user, getProgress } = useAccount();

  const completedChapters = useMemo(() => {
    if (!user) return 0;
    return book.chapters.filter((ch) =>
      getProgress(`chapter:${book.slug}/${ch.slug}`)?.completed
    ).length;
  }, [user, book.slug, book.chapters, getProgress]);

  const groupedParts = useMemo(() => {
    const groups: Array<{ part: string; chapters: BookChapterMeta[] }> = [];
    const map = new Map<string, BookChapterMeta[]>();

    for (const ch of book.chapters) {
      const partName = ch.part || "Chapters";
      let list = map.get(partName);
      if (!list) {
        list = [];
        map.set(partName, list);
        groups.push({ part: partName, chapters: list });
      }
      list.push(ch);
    }

    return groups;
  }, [book.chapters]);

  const sidebarBody = (
    <div className="flex h-full flex-col">
      <div className="border-b border-zinc-200 pb-4 dark:border-zinc-800">
        <Link
          href="/books"
          className="inline-flex items-center gap-1.5 text-xs font-medium text-zinc-500 hover:text-zinc-900 dark:text-zinc-400 dark:hover:text-zinc-100"
        >
          <ArrowLeft className="h-3.5 w-3.5" />
          All Books
        </Link>

        <Link href={`/books/${book.slug}`} className="mt-3 flex items-start gap-2.5 group">
          <span
            className="mt-1 h-8 w-1.5 shrink-0 rounded-full"
            style={{ backgroundColor: book.accentColor }}
          />
          <div>
            <h2 className="font-serif text-base font-bold leading-snug text-zinc-900 group-hover:text-emerald-700 dark:text-zinc-100 dark:group-hover:text-emerald-400">
              {book.title}
            </h2>
            <p className="mt-0.5 text-[0.6875rem] text-zinc-500 dark:text-zinc-400">
              {book.chapters.length} chapters · {book.totalReadingTime} min
            </p>
            {user && book.chapters.length > 0 && (
              <div className="mt-2">
                <div className="mb-1 flex items-center justify-between font-mono text-[0.625rem] text-[var(--ink-muted)]">
                  <span>
                    {completedChapters}/{book.chapters.length} read
                  </span>
                  <span>{Math.round((completedChapters / book.chapters.length) * 100)}%</span>
                </div>
                <div className="h-1.5 overflow-hidden rounded-full bg-[var(--bg)]">
                  <div
                    className="h-full rounded-full bg-[var(--accent)] transition-all"
                    style={{
                      width: `${Math.round((completedChapters / book.chapters.length) * 100)}%`,
                    }}
                  />
                </div>
              </div>
            )}
          </div>
        </Link>
      </div>

      <div className="flex-1 space-y-5 overflow-y-auto py-4">
        {groupedParts.map((group) => (
          <div key={group.part}>
            <h3 className="mb-2 px-2 text-[0.6875rem] font-semibold uppercase tracking-wider text-zinc-400 dark:text-zinc-500">
              {group.part}
            </h3>
            <ul className="space-y-1">
              {group.chapters.map((ch) => {
                const isActive = ch.slug === activeChapterSlug;
                return (
                  <li key={ch.slug}>
                    <Link
                      href={`/books/${book.slug}/${ch.slug}`}
                      onClick={() => setMobileOpen(false)}
                      className={`flex items-start gap-2.5 rounded-lg px-2.5 py-2 text-xs transition-colors ${
                        isActive
                          ? "bg-[var(--accent-soft)] font-semibold text-[var(--accent)]"
                          : "text-[var(--ink)] hover:bg-[var(--surface-soft)]"
                      }`}
                    >
                      <span
                        className={`mt-0.5 font-mono text-[0.6875rem] ${
                          isActive
                            ? "text-[var(--accent)]"
                            : "text-[var(--ink-muted)]"
                        }`}
                      >
                        {String(ch.order).padStart(2, "0")}
                      </span>
                      <span className="flex-1 leading-snug">
                        {ch.title}
                        {user && getProgress(`chapter:${book.slug}/${ch.slug}`)?.completed && (
                          <CheckCircle2 className="ml-1.5 inline h-3 w-3 text-[var(--accent)]" />
                        )}
                        {ch.status === "draft" && (
                          <span className="ml-1.5 rounded bg-amber-100 px-1.5 py-0.5 text-[0.5625rem] font-semibold uppercase text-amber-800 dark:bg-amber-950 dark:text-amber-300">
                            Draft
                          </span>
                        )}
                      </span>
                    </Link>
                  </li>
                );
              })}
            </ul>
          </div>
        ))}
      </div>

      {!readOnly && (
        <div className="space-y-2 border-t border-dashed border-[var(--border)] pt-4">
          <Link
            href={`/books/${book.slug}/write`}
            className="flex w-full items-center justify-center gap-1.5 rounded-lg bg-[var(--accent)] px-3 py-2 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
          >
            <Plus className="h-3.5 w-3.5" />
            Add Chapter
          </Link>
          <button
            type="button"
            onClick={() => setManagerOpen(true)}
            className="flex w-full items-center justify-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 py-2 text-xs font-medium text-[var(--ink)] hover:border-[var(--accent)]"
          >
            <Settings2 className="h-3.5 w-3.5" />
            Manage &amp; Reorder
          </button>
        </div>
      )}
    </div>
  );

  return (
    <>
      {/* Mobile Chapter Drawer Trigger */}
      <div className="mb-4 flex items-center justify-between rounded-xl border border-zinc-200 bg-white px-3.5 py-2.5 lg:hidden dark:border-zinc-800 dark:bg-[#161922]">
        <button
          type="button"
          onClick={() => setMobileOpen(true)}
          className="inline-flex items-center gap-2 text-xs font-semibold text-zinc-800 dark:text-zinc-200"
        >
          <Menu className="h-4 w-4" />
          <span>Book Chapters ({book.chapters.length})</span>
        </button>
        <Link
          href={`/books/${book.slug}`}
          className="inline-flex items-center gap-1 text-xs font-medium text-emerald-700 dark:text-emerald-400"
        >
          <BookOpen className="h-3.5 w-3.5" />
          Overview
        </Link>
      </div>

      {/* Mobile Drawer */}
      {mobileOpen && (
        <div
          className="fixed inset-0 z-50 flex bg-black/50 backdrop-blur-xs lg:hidden"
          onClick={() => setMobileOpen(false)}
        >
          <div
            className="relative h-full w-80 max-w-[85vw] bg-white p-5 shadow-2xl dark:bg-[#141720]"
            onClick={(e) => e.stopPropagation()}
          >
            <button
              type="button"
              onClick={() => setMobileOpen(false)}
              className="absolute right-4 top-4 rounded-lg p-1 text-zinc-400 hover:bg-zinc-100 dark:hover:bg-zinc-800"
              aria-label="Close chapters drawer"
            >
              <X className="h-4 w-4" />
            </button>
            {sidebarBody}
          </div>
        </div>
      )}

      {/* Desktop Sticky Sidebar */}
      <aside className="hidden lg:block lg:col-span-3">
        <div className="paper-card sticky top-24 max-h-[calc(100vh-7rem)] overflow-y-auto rounded-xl p-4">
          {sidebarBody}
        </div>
      </aside>

      <BookManagerDrawer
        open={managerOpen}
        onClose={() => setManagerOpen(false)}
        book={book}
        categories={categories}
      />
    </>
  );
}
