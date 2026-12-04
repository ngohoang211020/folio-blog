import {
  getAllBooks,
  getCategories,
  isReadOnlyMode,
  listMedia,
} from "@/lib/content-fs";
import { BooksGrid } from "@/components/BooksGrid";

export const dynamic = "force-dynamic";

export default async function BooksPage({
  searchParams,
}: {
  searchParams: Promise<{ new?: string }>;
}) {
  const sp = await searchParams;
  const [books, pdfBooks, categories] = await Promise.all([
    getAllBooks({ includeDrafts: true }),
    listMedia("pdf"),
    getCategories(),
  ]);

  return (
    <BooksGrid
      books={books}
      pdfBooks={pdfBooks}
      categories={categories}
      readOnly={isReadOnlyMode()}
      autoOpenNew={sp.new === "1"}
    />
  );
}
