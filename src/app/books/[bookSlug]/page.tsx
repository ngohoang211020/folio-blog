import Link from "next/link";
import { notFound } from "next/navigation";
import type { Metadata } from "next";
import { ArrowLeft, ArrowRight, BookOpen, Clock, FileText, PenSquare } from "lucide-react";
import { getBookBySlug, getCategories, isReadOnlyMode } from "@/lib/content-fs";
import type { BookChapterMeta } from "@/lib/types";
import { BookOverviewActions } from "@/components/BookOverviewClient";

export const dynamic = "force-dynamic";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ bookSlug: string }>;
}): Promise<Metadata> {
  const { bookSlug } = await params;
  const book = await getBookBySlug(bookSlug, true);
  if (!book) return { title: "Book Not Found" };
  return {
    title: book.title,
    description: book.subtitle || book.description,
  };
}

export default async function BookOverviewPage({
  params,
}: {
  params: Promise<{ bookSlug: string }>;
}) {
  const { bookSlug } = await params;
  const [book, categories] = await Promise.all([
    getBookBySlug(bookSlug, true),
    getCategories(),
  ]);

  if (!book) {
    notFound();
  }

  const readOnly = isReadOnlyMode();
  const category = categories.find((c) => c.slug === book.category);
  const firstChapter = book.chapters[0];

  const groupedParts: Array<{ part: string; chapters: BookChapterMeta[] }> = [];
  const partMap = new Map<string, BookChapterMeta[]>();
  for (const ch of book.chapters) {
    const partName = ch.part || "Chapters";
    let list = partMap.get(partName);
    if (!list) {
      list = [];
      partMap.set(partName, list);
      groupedParts.push({ part: partName, chapters: list });
    }
    list.push(ch);
  }

  return (
    <main className="mx-auto max-w-5xl px-4 py-8 sm:px-6 lg:px-8">
      <div className="mb-6">
        <Link
          href="/books"
          className="inline-flex items-center gap-1.5 text-xs font-medium text-zinc-500 hover:text-zinc-900 dark:text-zinc-400 dark:hover:text-zinc-100"
        >
          <ArrowLeft className="h-3.5 w-3.5" />
          Back to Bookshelf
        </Link>
      </div>

      {/* Book Cover Hero */}
      <section
        className="overflow-hidden rounded-3xl p-8 text-white shadow-lg sm:p-10"
        style={{
          background: `linear-gradient(135deg, ${book.accentColor} 0%, #111827 125%)`,
        }}
      >
        <div className="flex flex-wrap items-center justify-between gap-4">
          <div className="flex items-center gap-2.5 text-xs font-semibold uppercase tracking-wider text-white/85">
            <BookOpen className="h-4 w-4" />
            <span>{category?.name ?? book.category}</span>
            <span>·</span>
            <span>{book.chapters.length} Chapters</span>
            <span>·</span>
            <span>{book.totalReadingTime} min read</span>
          </div>

          <BookOverviewActions
            book={book}
            categories={categories}
            readOnly={readOnly}
          />
        </div>

        <h1 className="mt-5 font-serif text-3xl font-bold leading-tight sm:text-5xl">
          {book.title}
        </h1>
        {book.subtitle && (
          <p className="mt-2 text-lg text-white/85">{book.subtitle}</p>
        )}
        {book.description && (
          <p className="mt-4 max-w-3xl text-sm leading-relaxed text-white/80">
            {book.description}
          </p>
        )}

        <div className="mt-8 flex flex-wrap items-center gap-3">
          {firstChapter ? (
            <Link
              href={`/books/${book.slug}/${firstChapter.slug}`}
              className="inline-flex items-center gap-2 rounded-full bg-emerald-500 px-6 py-2.5 text-sm font-semibold text-zinc-950 shadow-sm transition-colors hover:bg-emerald-400"
            >
              <span>Start Reading Chapter 1</span>
              <ArrowRight className="h-4 w-4" />
            </Link>
          ) : !readOnly ? (
            <Link
              href={`/books/${book.slug}/write`}
              className="inline-flex items-center gap-2 rounded-full bg-emerald-500 px-6 py-2.5 text-sm font-semibold text-zinc-950 shadow-sm transition-colors hover:bg-emerald-400"
            >
              <span>Write First Chapter</span>
              <ArrowRight className="h-4 w-4" />
            </Link>
          ) : null}

          {book.tags.map((tag) => (
            <span
              key={tag}
              className="rounded-full bg-white/15 px-3 py-1 text-xs font-medium text-white/90"
            >
              #{tag}
            </span>
          ))}
        </div>
      </section>

      {/* Parts & Chapters TOC */}
      <section className="mt-10">
        <div className="mb-6 flex items-center justify-between">
          <h2 className="font-serif text-2xl font-bold text-zinc-900 dark:text-zinc-100">
            Table of Contents
          </h2>
          {!readOnly && (
            <Link
              href={`/books/${book.slug}/write`}
              className="text-xs font-semibold text-emerald-700 hover:underline dark:text-emerald-400"
            >
              + Add Chapter
            </Link>
          )}
        </div>

        {groupedParts.length === 0 ? (
          <div className="rounded-2xl border border-dashed border-zinc-300 bg-white/60 p-10 text-center dark:border-zinc-800 dark:bg-[#161922]/50">
            <FileText className="mx-auto h-7 w-7 text-zinc-400" />
            <p className="mt-3 text-sm font-medium text-zinc-700 dark:text-zinc-300">
              This book has no chapters yet.
            </p>
            {!readOnly && (
              <Link
                href={`/books/${book.slug}/write`}
                className="mt-4 inline-flex items-center gap-2 rounded-full bg-emerald-600 px-4 py-2 text-xs font-semibold text-white hover:bg-emerald-700"
              >
                Write Chapter 1
              </Link>
            )}
          </div>
        ) : (
          <div className="space-y-8">
            {groupedParts.map((group) => (
              <div
                key={group.part}
                className="overflow-hidden rounded-2xl border border-zinc-200 bg-white shadow-2xs dark:border-zinc-800 dark:bg-[#161922]"
              >
                <div className="border-b border-zinc-200 bg-zinc-50/80 px-5 py-3 dark:border-zinc-800 dark:bg-[#1A1F2B]">
                  <h3 className="text-xs font-semibold uppercase tracking-wider text-zinc-600 dark:text-zinc-300">
                    {group.part}
                  </h3>
                </div>

                <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                  {group.chapters.map((ch) => (
                    <div
                      key={ch.slug}
                      className="group flex items-start justify-between gap-4 px-5 py-4 transition-colors hover:bg-zinc-50/80 dark:hover:bg-zinc-800/30"
                    >
                      <Link
                        href={`/books/${book.slug}/${ch.slug}`}
                        className="min-w-0 flex-1"
                      >
                        <div className="flex items-center gap-2.5">
                          <span className="font-mono text-xs font-semibold text-emerald-700 dark:text-emerald-400">
                            {String(ch.order).padStart(2, "0")}
                          </span>
                          <h4 className="font-serif text-lg font-bold text-zinc-900 group-hover:text-emerald-700 dark:text-zinc-100 dark:group-hover:text-emerald-400">
                            {ch.title}
                          </h4>
                          {ch.status === "draft" && (
                            <span className="rounded bg-amber-100 px-2 py-0.5 text-[0.625rem] font-semibold uppercase text-amber-800 dark:bg-amber-950 dark:text-amber-300">
                              Draft
                            </span>
                          )}
                        </div>
                        {ch.excerpt && (
                          <p className="mt-1 pl-7 text-xs leading-relaxed text-zinc-500 dark:text-zinc-400">
                            {ch.excerpt}
                          </p>
                        )}
                      </Link>

                      <div className="flex shrink-0 items-center gap-3 pt-1">
                        <span className="inline-flex items-center gap-1 text-xs text-zinc-400">
                          <Clock className="h-3.5 w-3.5" />
                          {ch.readingTime} min
                        </span>
                        {!readOnly && (
                          <Link
                            href={`/books/${book.slug}/edit/${ch.slug}`}
                            className="rounded-lg p-1.5 text-zinc-400 hover:bg-zinc-200/70 hover:text-zinc-900 dark:hover:bg-zinc-700 dark:hover:text-zinc-100"
                            title="Edit chapter"
                          >
                            <PenSquare className="h-3.5 w-3.5" />
                          </Link>
                        )}
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </main>
  );
}
