import { getCategories, isReadOnlyMode, listMedia } from "@/lib/content-fs";
import { LibraryClient } from "@/components/LibraryClient";

export const dynamic = "force-dynamic";

export default async function LibraryPage() {
  const [items, categories] = await Promise.all([
    listMedia("all"),
    getCategories(),
  ]);

  return (
    <LibraryClient
      initialItems={items}
      categories={categories}
      readOnly={isReadOnlyMode()}
    />
  );
}
