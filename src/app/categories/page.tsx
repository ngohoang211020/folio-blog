import { getCategoriesWithCounts, isReadOnlyMode } from "@/lib/content-fs";
import { CategoryManager } from "@/components/CategoryManager";

export const dynamic = "force-dynamic";

export default async function CategoriesPage() {
  const categories = await getCategoriesWithCounts();
  return <CategoryManager categories={categories} readOnly={isReadOnlyMode()} />;
}
