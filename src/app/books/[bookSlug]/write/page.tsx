import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getBookBySlug, isReadOnlyMode } from "@/lib/content-fs";
import { StudioEditor } from "@/components/editor/StudioEditor";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Write Book Chapter",
};

export default async function WriteBookChapterPage({
  params,
}: {
  params: Promise<{ bookSlug: string }>;
}) {
  const { bookSlug } = await params;
  const book = await getBookBySlug(bookSlug, true);

  if (!book) {
    notFound();
  }

  const nextOrder =
    book.chapters.reduce((max, c) => Math.max(max, c.order), 0) + 1;
  const existingParts = Array.from(
    new Set(book.chapters.map((c) => c.part).filter(Boolean))
  );
  const lastPart = book.chapters[book.chapters.length - 1]?.part ?? "Part I: Foundations";

  return (
    <StudioEditor
      mode="chapter"
      readOnly={isReadOnlyMode()}
      bookSlug={book.slug}
      bookTitle={book.title}
      existingParts={existingParts}
      initialPart={lastPart}
      initialOrder={nextOrder}
    />
  );
}
