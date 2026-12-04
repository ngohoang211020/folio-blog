import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getCategories, getPostBySlug, isReadOnlyMode } from "@/lib/content-fs";
import { StudioEditor } from "@/components/editor/StudioEditor";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Edit Article",
};

export default async function EditPostPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const [post, categories] = await Promise.all([
    getPostBySlug(slug),
    getCategories(),
  ]);

  if (!post) {
    notFound();
  }

  return (
    <StudioEditor
      mode="post"
      readOnly={isReadOnlyMode()}
      categories={categories}
      initialSlug={post.slug}
      initialTitle={post.title}
      initialExcerpt={post.excerpt}
      initialCategory={post.category}
      initialTags={post.tags}
      initialCoverImage={post.coverImage ?? ""}
      initialStatus={post.status}
      initialSeries={post.series ?? ""}
      initialSeriesPart={post.part}
      initialLang={post.lang}
      initialTranslationSlug={post.translationSlug ?? ""}
      initialContent={post.content}
    />
  );
}
