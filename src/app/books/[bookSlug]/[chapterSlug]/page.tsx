import Link from "next/link";
import { notFound } from "next/navigation";
import type { Metadata } from "next";
import { ArrowLeft, ArrowRight, Clock } from "lucide-react";
import {
  getBookBySlug,
  getCategories,
  getChapter,
  isReadOnlyMode,
} from "@/lib/content-fs";
import { extractHeadings } from "@/lib/slugify";
import { ReadingProgressBar } from "@/components/ReadingProgressBar";
import { BookSidebar } from "@/components/BookSidebar";
import { TableOfContents } from "@/components/TableOfContents";
import { ArticleReaderControls } from "@/components/ArticleReaderControls";

export const dynamic = "force-dynamic";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ bookSlug: string; chapterSlug: string }>;
}): Promise<Metadata> {
  const { bookSlug, chapterSlug } = await params;
  const [book, chapter] = await Promise.all([
    getBookBySlug(bookSlug, true),
    getChapter(bookSlug, chapterSlug),
  ]);
  if (!book || !chapter) return { title: "Chapter Not Found" };
  return {
    title: `${chapter.title} — ${book.title}`,
    description: chapter.excerpt,
  };
}

export default async function BookChapterPage({
  params,
}: {
  params: Promise<{ bookSlug: string; chapterSlug: string }>;
}) {
  const { bookSlug, chapterSlug } = await params;
  const [book, chapter, categories] = await Promise.all([
    getBookBySlug(bookSlug, true),
    getChapter(bookSlug, chapterSlug),
    getCategories(),
  ]);

  if (!book || !chapter) {
    notFound();
  }

  const readOnly = isReadOnlyMode();
  const headings = extractHeadings(chapter.content);
  const currentIdx = book.chapters.findIndex((c) => c.slug === chapter.slug);
  const prevChapter = currentIdx > 0 ? book.chapters[currentIdx - 1] : null;
  const nextChapter =
    currentIdx >= 0 && currentIdx < book.chapters.length - 1
      ? book.chapters[currentIdx + 1]
      : null;

  return (
    <>
      <ReadingProgressBar />

      <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 gap-8 lg:grid-cols-12">
          <BookSidebar
            book={book}
            activeChapterSlug={chapter.slug}
            categories={categories}
            readOnly={readOnly}
          />

          <div className="min-w-0 lg:col-span-6 xl:col-span-7">
            <header className="mb-8 border-b border-dashed border-[var(--border)] pb-6">
              <div className="mb-3 flex flex-wrap items-center gap-2 text-xs text-[var(--ink-muted)]">
                <Link
                  href={`/books/${book.slug}`}
                  className="font-medium hover:text-[var(--ink)]"
                >
                  {book.title}
                </Link>
                <span>/</span>
                <span className="font-semibold text-[var(--accent)]">
                  {chapter.part}
                </span>
                <span>·</span>
                <span className="inline-flex items-center gap-1">
                  <Clock className="h-3.5 w-3.5" />
                  {chapter.readingTime} min read
                </span>
              </div>

              <div className="flex items-baseline gap-3">
                <span className="font-mono text-sm font-bold text-[var(--accent)]">
                  CH. {String(chapter.order).padStart(2, "0")}
                </span>
                <h1 className="font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
                  {chapter.title}
                </h1>
              </div>

              {chapter.excerpt && (
                <p className="mt-3 text-base text-[var(--ink-muted)]">
                  {chapter.excerpt}
                </p>
              )}
            </header>

            <ArticleReaderControls
              content={chapter.content}
              editHref={`/books/${book.slug}/edit/${chapter.slug}`}
              readOnly={readOnly}
              progressKey={`chapter:${book.slug}/${chapter.slug}`}
              itemType="chapter"
              itemSlug={chapter.slug}
              bookSlug={book.slug}
            />

            {/* Previous / Next Chapter Navigation */}
            <nav
              aria-label="Chapter pagination"
              className="mt-14 grid grid-cols-1 gap-4 border-t border-dashed border-[var(--border)] pt-8 sm:grid-cols-2"
            >
              {prevChapter ? (
                <Link
                  href={`/books/${book.slug}/${prevChapter.slug}`}
                  className="paper-card paper-card-hover group flex flex-col rounded-2xl p-4"
                >
                  <span className="inline-flex items-center gap-1 text-xs font-medium text-[var(--ink-muted)]">
                    <ArrowLeft className="h-3.5 w-3.5" />
                    Previous Chapter
                  </span>
                  <span className="mt-1 font-serif text-base font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                    {String(prevChapter.order).padStart(2, "0")}. {prevChapter.title}
                  </span>
                </Link>
              ) : (
                <div />
              )}

              {nextChapter ? (
                <Link
                  href={`/books/${book.slug}/${nextChapter.slug}`}
                  className="paper-card paper-card-hover group flex flex-col items-end rounded-2xl p-4 text-right"
                >
                  <span className="inline-flex items-center gap-1 text-xs font-medium text-[var(--ink-muted)]">
                    Next Chapter
                    <ArrowRight className="h-3.5 w-3.5" />
                  </span>
                  <span className="mt-1 font-serif text-base font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                    {String(nextChapter.order).padStart(2, "0")}. {nextChapter.title}
                  </span>
                </Link>
              ) : (
                <div />
              )}
            </nav>
          </div>

          <aside className="hidden lg:block lg:col-span-3 xl:col-span-2">
            <TableOfContents headings={headings} />
          </aside>
        </div>
      </main>
    </>
  );
}
