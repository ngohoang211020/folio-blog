import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getBookBySlug, getChapter, isReadOnlyMode } from "@/lib/content-fs";
import { StudioEditor } from "@/components/editor/StudioEditor";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Edit Book Chapter",
};

export default async function EditBookChapterPage({
  params,
}: {
  params: Promise<{ bookSlug: string; chapterSlug: string }>;
}) {
  const { bookSlug, chapterSlug } = await params;
  const [book, chapter] = await Promise.all([
    getBookBySlug(bookSlug, true),
    getChapter(bookSlug, chapterSlug),
  ]);

  if (!book || !chapter) {
    notFound();
  }

  const existingParts = Array.from(
    new Set(book.chapters.map((c) => c.part).filter(Boolean))
  );

  return (
    <StudioEditor
      mode="chapter"
      readOnly={isReadOnlyMode()}
      bookSlug={book.slug}
      bookTitle={book.title}
      existingParts={existingParts}
      initialSlug={chapter.slug}
      initialTitle={chapter.title}
      initialExcerpt={chapter.excerpt}
      initialPart={chapter.part}
      initialOrder={chapter.order}
      initialStatus={chapter.status}
      initialContent={chapter.content}
    />
  );
}
