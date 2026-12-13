"use client";

import React, { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { BookOpen, Clock, FileText, Plus, Search } from "lucide-react";
import type { BookWithChapters, Category, MediaItem } from "@/lib/types";
import { useLocale } from "./LocaleProvider";
import { NewBookModal } from "./NewBookModal";

interface BooksGridProps {
  books: BookWithChapters[];
  pdfBooks?: MediaItem[];
  categories: Category[];
  readOnly: boolean;
  autoOpenNew?: boolean;
}

export function BooksGrid({
  books,
  pdfBooks = [],
  categories,
  readOnly,
  autoOpenNew = false,
}: BooksGridProps) {
  const { t } = useLocale();
  const [selectedCategory, setSelectedCategory] = useState("all");
  const [query, setQuery] = useState("");
  const [modalOpen, setModalOpen] = useState(false);

  useEffect(() => {
    if (autoOpenNew && !readOnly) {
      setModalOpen(true);
    }
  }, [autoOpenNew, readOnly]);

  const categoryMap = useMemo(
    () => new Map(categories.map((c) => [c.slug, c])),
    [categories]
  );

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return books.filter((b) => {
      if (selectedCategory !== "all" && b.category !== selectedCategory) return false;
      if (q) {
        const hay = `${b.title} ${b.subtitle} ${b.description} ${b.tags.join(" ")}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
  }, [books, selectedCategory, query]);

  return (
    <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      <div className="mb-8 flex flex-col gap-4 border-b border-dashed border-[var(--border)] pb-6 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <span className="font-hand text-base text-[var(--accent)]">
            {t.books.eyebrow}
          </span>
          <h1 className="mt-0.5 font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
            {t.books.title}
          </h1>
          <p className="mt-1.5 max-w-2xl text-sm text-[var(--ink-muted)]">
            {t.books.subtitle}
          </p>
        </div>

        {!readOnly && (
          <button
            type="button"
            onClick={() => setModalOpen(true)}
            className="inline-flex shrink-0 items-center gap-2 rounded-lg border border-black/15 bg-[var(--accent)] px-4 py-2 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] transition-colors hover:bg-[var(--accent-hover)]"
          >
            <Plus className="h-4 w-4" />
            {t.books.newBook}
          </button>
        )}
      </div>

      {/* Filters */}
      <div className="mb-8 flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div className="flex items-center gap-2 overflow-x-auto pb-1 no-scrollbar">
          <button
            type="button"
            onClick={() => setSelectedCategory("all")}
            className={`shrink-0 rounded-lg border px-3.5 py-1.5 text-xs font-medium ${
              selectedCategory === "all"
                ? "border-black/15 bg-[var(--accent)] font-semibold text-white"
                : "border-[var(--border)] bg-[var(--surface)] text-[var(--ink-muted)] hover:border-[var(--accent)]"
            }`}
          >
            {t.books.allBooks} ({books.length})
          </button>
          {categories
            .filter((c) => books.some((b) => b.category === c.slug))
            .map((cat) => (
              <button
                key={cat.slug}
                type="button"
                onClick={() => setSelectedCategory(cat.slug)}
                className={`inline-flex shrink-0 items-center gap-1.5 rounded-lg border px-3.5 py-1.5 text-xs font-medium ${
                  selectedCategory === cat.slug
                    ? "border-black/15 bg-[var(--accent)] font-semibold text-white"
                    : "border-[var(--border)] bg-[var(--surface)] text-[var(--ink)] hover:border-[var(--accent)]"
                }`}
              >
                <span
                  className="h-2 w-2 rounded-full"
                  style={{ backgroundColor: selectedCategory === cat.slug ? "#FFFFFF" : cat.color }}
                />
                {cat.name}
              </button>
            ))}
        </div>

        <div className="relative w-full sm:w-64">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[var(--ink-muted)]" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder={t.books.searchPlaceholder}
            className="w-full rounded-lg border border-[var(--border)] bg-[var(--surface)] py-2 pl-8 pr-3 text-xs text-[var(--ink)] placeholder-[var(--ink-muted)] focus:border-[var(--accent)] focus:outline-none"
          />
        </div>
      </div>

      {filtered.length === 0 ? (
        <div className="rounded-2xl border border-dashed border-zinc-300 bg-white/60 p-12 text-center dark:border-zinc-800 dark:bg-[#161922]/40">
          <BookOpen className="mx-auto h-8 w-8 text-zinc-400" />
          <p className="mt-3 font-serif text-lg font-medium text-zinc-800 dark:text-zinc-200">
            No books found
          </p>
          <p className="mt-1 text-sm text-zinc-500 dark:text-zinc-400">
            Start a new multi-chapter technical book to organize long-form notes.
          </p>
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-6 md:grid-cols-2 lg:grid-cols-3">
          {filtered.map((book) => {
            const cat = categoryMap.get(book.category);
            const firstChapter = book.chapters[0];
            return (
              <div
                key={book.slug}
                className="paper-card paper-card-hover group flex flex-col overflow-hidden rounded-xl"
              >
                {/* Book Spine Header */}
                <div
                  className="relative flex flex-col justify-between p-6 text-white"
                  style={{
                    background: `linear-gradient(135deg, ${book.accentColor} 0%, #18181b 135%)`,
                  }}
                >
                  <div className="flex items-center justify-between gap-2 text-[0.6875rem] font-semibold uppercase tracking-wider text-white/85">
                    <span>{cat?.name ?? book.category}</span>
                    {book.status === "draft" && (
                      <span className="rounded bg-black/30 px-2 py-0.5">Draft</span>
                    )}
                  </div>
                  <Link href={`/books/${book.slug}`} className="mt-5 block">
                    <h2 className="font-serif text-2xl font-bold leading-snug text-white group-hover:underline">
                      {book.title}
                    </h2>
                    {book.subtitle && (
                      <p className="mt-1 line-clamp-2 text-xs text-white/80">
                        {book.subtitle}
                      </p>
                    )}
                  </Link>
                </div>

                {/* Body */}
                <div className="flex flex-1 flex-col justify-between p-5">
                  <div>
                    <p className="line-clamp-3 text-sm leading-relaxed text-zinc-600 dark:text-zinc-400">
                      {book.description || "Structured technical reference and chapter notes."}
                    </p>

                    {book.chapters.length > 0 && (
                      <div className="mt-4 space-y-1.5 border-t border-zinc-100 pt-3 dark:border-zinc-800">
                        <p className="text-[0.6875rem] font-semibold uppercase tracking-wider text-zinc-400">
                          Table of Contents
                        </p>
                        {book.chapters.slice(0, 3).map((ch) => (
                          <Link
                            key={ch.slug}
                            href={`/books/${book.slug}/${ch.slug}`}
                            className="flex items-center gap-2 truncate text-xs text-zinc-700 hover:text-emerald-700 dark:text-zinc-300 dark:hover:text-emerald-400"
                          >
                            <span className="font-mono text-[0.6875rem] text-zinc-400">
                              {String(ch.order).padStart(2, "0")}
                            </span>
                            <span className="truncate">{ch.title}</span>
                          </Link>
                        ))}
                        {book.chapters.length > 3 && (
                          <span className="block text-[0.6875rem] text-zinc-400">
                            +{book.chapters.length - 3} more chapters
                          </span>
                        )}
                      </div>
                    )}
                  </div>

                  <div className="mt-5 flex items-center justify-between border-t border-zinc-100 pt-4 dark:border-zinc-800">
                    <div className="flex items-center gap-3 text-xs text-zinc-500 dark:text-zinc-400">
                      <span className="inline-flex items-center gap-1">
                        <FileText className="h-3.5 w-3.5" />
                        {book.chapters.length} ch
                      </span>
                      <span className="inline-flex items-center gap-1">
                        <Clock className="h-3.5 w-3.5" />
                        {book.totalReadingTime || 0} min
                      </span>
                    </div>

                    <div className="flex items-center gap-2">
                      <Link
                        href={`/books/${book.slug}`}
                        className="rounded-lg border border-[var(--border)] px-2.5 py-1 text-xs font-medium text-[var(--ink)] hover:border-[var(--accent)]"
                      >
                        {t.books.overview}
                      </Link>
                      {firstChapter ? (
                        <Link
                          href={`/books/${book.slug}/${firstChapter.slug}`}
                          className="rounded-lg bg-[var(--accent)] px-3 py-1 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
                        >
                          {t.books.read}
                        </Link>
                      ) : (
                        !readOnly && (
                          <Link
                            href={`/books/${book.slug}/write`}
                            className="rounded-lg bg-[var(--accent)] px-3 py-1 text-xs font-semibold text-white hover:bg-[var(--accent-hover)]"
                          >
                            + Chapter
                          </Link>
                        )
                      )}
                    </div>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* PDF Reference Books Shelf */}
      <section className="mt-14 border-t border-dashed border-[var(--border)] pt-10">
        <div className="mb-6 flex flex-col gap-3 sm:flex-row sm:items-end sm:justify-between">
          <div>
            <span className="font-hand text-base text-[var(--accent)]">
              {t.books.pdfEyebrow}
            </span>
            <h2 className="mt-0.5 font-serif text-2xl font-bold text-[var(--ink)]">
              {t.books.pdfTitle} ({pdfBooks.length})
            </h2>
            <p className="mt-1 text-sm text-[var(--ink-muted)]">
              {t.books.pdfSubtitle}
            </p>
          </div>
          <Link
            href="/library"
            className="inline-flex shrink-0 items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-4 py-2 text-xs font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
          >
            <Plus className="h-3.5 w-3.5" />
            {t.books.uploadPdf}
          </Link>
        </div>

        {pdfBooks.length === 0 ? (
          <div className="paper-card rounded-xl p-8 text-center text-sm text-[var(--ink-muted)]">
            No PDF books uploaded yet. Upload any PDF in the Media Library to read it here.
          </div>
        ) : (
          <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {pdfBooks.map((pdf) => {
              const cat = pdf.category ? categoryMap.get(pdf.category) : undefined;
              return (
                <Link
                  key={pdf.relPath}
                  href={`/library/read/${encodeURIComponent(pdf.filename)}`}
                  className="paper-card paper-card-hover group flex items-start gap-4 rounded-xl p-5"
                >
                  <div className="flex h-12 w-10 shrink-0 items-center justify-center rounded-lg bg-[var(--accent-soft)] text-[var(--accent)]">
                    <FileText className="h-5 w-5" />
                  </div>
                  <div className="min-w-0 flex-1">
                    {cat && (
                      <span className="text-[0.6875rem] font-semibold uppercase tracking-wide text-[var(--ink-muted)]">
                        {cat.name}
                      </span>
                    )}
                    <h3 className="truncate font-serif text-lg font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                      {pdf.title || pdf.filename}
                    </h3>
                    {pdf.description && (
                      <p className="mt-1 line-clamp-2 text-xs text-[var(--ink-muted)]">
                        {pdf.description}
                      </p>
                    )}
                    <span className="mt-3 inline-flex items-center gap-1 text-xs font-semibold text-[var(--accent)]">
                      <BookOpen className="h-3.5 w-3.5" />
                      {t.books.readPdfMode}
                    </span>
                  </div>
                </Link>
              );
            })}
          </div>
        )}
      </section>

      <NewBookModal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        categories={categories}
      />
    </main>
  );
}
