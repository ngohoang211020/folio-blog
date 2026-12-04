import {
  getAllBooks,
  getAllPosts,
  getCategoriesWithCounts,
  isReadOnlyMode,
} from "@/lib/content-fs";
import { HomeFeed } from "@/components/HomeFeed";

export const dynamic = "force-dynamic";

export default async function HomePage() {
  const [publishedPosts, allPosts, books, categories] = await Promise.all([
    getAllPosts({ status: "published" }),
    getAllPosts({ status: "all" }),
    getAllBooks({ includeDrafts: false }),
    getCategoriesWithCounts(),
  ]);

  const draftPosts = allPosts.filter((p) => p.status === "draft");

  return (
    <HomeFeed
      posts={publishedPosts}
      draftPosts={draftPosts}
      books={books}
      categories={categories}
      readOnly={isReadOnlyMode()}
    />
  );
}
