import type { Metadata } from "next";
import { getCategories, getPostBySlug, isReadOnlyMode } from "@/lib/content-fs";
import type { ContentLang } from "@/lib/types";
import { StudioEditor } from "@/components/editor/StudioEditor";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Write New Article",
};

export default async function WritePage({
  searchParams,
}: {
  searchParams: Promise<{ category?: string; translateFrom?: string; lang?: string }>;
}) {
  const sp = await searchParams;
  const [categories, sourcePost] = await Promise.all([
    getCategories(),
    sp.translateFrom ? getPostBySlug(sp.translateFrom) : Promise.resolve(null),
  ]);

  const initialLang: ContentLang =
    sp.lang === "vi" || sp.lang === "en"
      ? sp.lang
      : sourcePost
        ? sourcePost.lang === "vi"
          ? "en"
          : "vi"
        : "en";

  return (
    <StudioEditor
      mode="post"
      readOnly={isReadOnlyMode()}
      categories={categories}
      initialCategory={sourcePost?.category ?? sp.category}
      initialTags={sourcePost?.tags}
      initialCoverImage={sourcePost?.coverImage ?? ""}
      initialSeries={sourcePost?.series ?? ""}
      initialSeriesPart={sourcePost?.part}
      initialLang={initialLang}
      initialTranslationSlug={sourcePost?.slug ?? ""}
    />
  );
}
