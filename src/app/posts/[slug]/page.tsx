import Link from "next/link";
import { notFound } from "next/navigation";
import type { Metadata } from "next";
import { ArrowLeft, ArrowRight, Calendar, Clock, ExternalLink, Layers, Radio } from "lucide-react";
import {
  getAllPosts,
  getCategories,
  getPostBySlug,
  getPostsBySeries,
  getTranslationForPost,
  isReadOnlyMode,
} from "@/lib/content-fs";
import { SITE_CONFIG } from "@/lib/site-config";
import { extractHeadings } from "@/lib/slugify";
import { ReadingProgressBar } from "@/components/ReadingProgressBar";
import { TableOfContents } from "@/components/TableOfContents";
import { ArticleReaderControls } from "@/components/ArticleReaderControls";

export const dynamic = "force-dynamic";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const post = await getPostBySlug(slug);
  if (!post) return { title: "Post Not Found" };
  return {
    title: post.title,
    description: post.excerpt,
  };
}

function formatDate(iso: string, lang: "en" | "vi"): string {
  return new Date(iso).toLocaleDateString(lang === "vi" ? "vi-VN" : "en-US", {
    month: "long",
    day: "numeric",
    year: "numeric",
  });
}

export default async function PostPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const [post, categories, allPosts] = await Promise.all([
    getPostBySlug(slug),
    getCategories(),
    getAllPosts({ status: "published" }),
  ]);

  if (!post) {
    notFound();
  }

  const category = categories.find((c) => c.slug === post.category);
  const headings = extractHeadings(post.content);
  const [seriesPosts, translation] = await Promise.all([
    post.series ? getPostsBySeries(post.series) : Promise.resolve([]),
    getTranslationForPost(post),
  ]);

  const currentSeriesIdx = seriesPosts.findIndex((p) => p.slug === post.slug);
  const prevPart = currentSeriesIdx > 0 ? seriesPosts[currentSeriesIdx - 1] : null;
  const nextPart =
    currentSeriesIdx >= 0 && currentSeriesIdx < seriesPosts.length - 1
      ? seriesPosts[currentSeriesIdx + 1]
      : null;

  const related = allPosts
    .filter((p) => p.slug !== post.slug && p.category === post.category && p.series !== post.series)
    .slice(0, 3);

  const targetLang = post.lang === "vi" ? "en" : "vi";

  return (
    <>
      <ReadingProgressBar />

      <main className="mx-auto max-w-6xl px-4 py-8 sm:px-6 lg:px-8">
        <div className="mb-6 flex items-center gap-2 text-xs text-[var(--ink-muted)]">
          <Link
            href="/"
            className="inline-flex items-center gap-1 hover:text-[var(--ink)]"
          >
            <ArrowLeft className="h-3.5 w-3.5" />
            Feed
          </Link>
          <span>/</span>
          <Link
            href={`/categories/${post.category}`}
            className="inline-flex items-center gap-1.5 font-semibold text-[var(--ink)] hover:text-[var(--accent)]"
          >
            <span
              className="h-2 w-2 rounded-full"
              style={{ backgroundColor: category?.color ?? "#C85A32" }}
            />
            {category?.name ?? post.category}
          </Link>
        </div>

        <div className="grid grid-cols-1 gap-12 lg:grid-cols-12">
          <div className="lg:col-span-9">
            <header className="mb-8 border-b border-dashed border-[var(--border)] pb-8">
              <div className="mb-4 flex flex-wrap items-center gap-2.5 text-xs text-[var(--ink-muted)]">
                <Link
                  href={`/categories/${post.category}`}
                  className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 py-1 font-semibold text-[var(--ink)]"
                >
                  <span
                    className="h-2 w-2 rounded-full"
                    style={{ backgroundColor: category?.color ?? "#C85A32" }}
                  />
                  {category?.name ?? post.category}
                </Link>
                <span className="inline-flex items-center gap-1">
                  <Calendar className="h-3.5 w-3.5" />
                  {formatDate(post.createdAt, post.lang)}
                </span>
                <span className="inline-flex items-center gap-1">
                  <Clock className="h-3.5 w-3.5" />
                  {post.readingTime} min read
                </span>
                <span
                  className={`rounded px-2 py-0.5 font-mono text-[0.625rem] font-bold uppercase ${
                    post.lang === "vi"
                      ? "bg-[var(--accent-soft)] text-[var(--accent)]"
                      : "border border-[var(--border)] bg-[var(--surface)] text-[var(--ink-muted)]"
                  }`}
                >
                  {post.lang.toUpperCase()}
                </span>
                {post.status === "draft" && (
                  <span className="rounded bg-amber-100 px-2.5 py-0.5 font-semibold text-amber-800 dark:bg-amber-950 dark:text-amber-300">
                    Draft
                  </span>
                )}
              </div>

              <h1 className="font-serif text-3xl font-bold leading-tight tracking-tight text-[var(--ink)] sm:text-5xl">
                {post.title}
              </h1>

              {post.excerpt && (
                <p className="mt-4 text-lg leading-relaxed text-[var(--ink-muted)]">
                  {post.excerpt}
                </p>
              )}

              <div className="mt-6 flex items-center justify-between gap-4">
                <div className="flex items-center gap-3">
                  <div className="flex h-9 w-9 items-center justify-center rounded-lg border border-black/15 bg-[var(--accent)] font-serif text-xs font-bold text-white">
                    {SITE_CONFIG.author.name
                      .split(" ")
                      .map((n) => n[0])
                      .join("")}
                  </div>
                  <div>
                    <div className="text-sm font-semibold text-[var(--ink)]">
                      {SITE_CONFIG.author.name}
                    </div>
                    <div className="text-xs text-[var(--ink-muted)]">
                      {SITE_CONFIG.author.role}
                    </div>
                  </div>
                </div>

                {post.tags.length > 0 && (
                  <div className="hidden flex-wrap gap-1.5 sm:flex">
                    {post.tags.map((tag) => (
                      <span
                        key={tag}
                        className="rounded-md bg-[var(--surface-soft)] px-2.5 py-0.5 font-mono text-xs text-[var(--ink-muted)]"
                      >
                        #{tag}
                      </span>
                    ))}
                  </div>
                )}
              </div>

              {post.coverImage && (
                <div className="mt-8 overflow-hidden rounded-2xl border border-[var(--border)] bg-[var(--surface)]">
                  <img
                    src={post.coverImage}
                    alt={post.title}
                    className="max-h-[440px] w-full object-cover"
                  />
                </div>
              )}

              {post.sourceUrl && (
                <div className="mt-6 flex flex-wrap items-center justify-between gap-3 rounded-xl border border-dashed border-[var(--border)] bg-[var(--surface)] px-4 py-3 text-xs">
                  <div className="flex items-center gap-2 text-[var(--ink-muted)]">
                    <Radio className="h-3.5 w-3.5 shrink-0 text-[var(--accent)]" />
                    <span>
                      Auto-curated digest from{" "}
                      <strong className="text-[var(--ink)]">
                        {post.sourceName ?? "External Engineering Feed"}
                      </strong>
                    </span>
                  </div>
                  <a
                    href={post.sourceUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1 font-semibold text-[var(--accent)] hover:underline"
                  >
                    Read original source
                    <ExternalLink className="h-3.5 w-3.5" />
                  </a>
                </div>
              )}
            </header>

            {seriesPosts.length > 1 && (
              <section
                aria-label="Series navigation"
                className="paper-card mb-8 overflow-hidden rounded-xl p-4"
              >
                <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
                  <div className="flex items-center gap-2 text-xs font-semibold uppercase tracking-wider text-[var(--accent)]">
                    <Layers className="h-3.5 w-3.5" />
                    <span>Series: {post.series}</span>
                  </div>
                  <span className="font-mono text-xs font-medium text-[var(--ink-muted)]">
                    Part {post.part ?? currentSeriesIdx + 1} / {seriesPosts.length}
                  </span>
                </div>
                <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
                  {seriesPosts.map((spItem) => {
                    const isCurrent = spItem.slug === post.slug;
                    return (
                      <Link
                        key={spItem.slug}
                        href={`/posts/${spItem.slug}`}
                        className={`flex items-center gap-2.5 rounded-lg border px-3 py-2 text-xs transition-colors ${
                          isCurrent
                            ? "border-[var(--accent)] bg-[var(--accent-soft)] font-semibold text-[var(--ink)]"
                            : "border-[var(--border)] bg-[var(--bg)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--ink)]"
                        }`}
                      >
                        <span className="shrink-0 rounded bg-[var(--accent)] px-1.5 py-0.5 font-mono text-[0.625rem] font-bold text-white">
                          P{spItem.part ?? "?"}
                        </span>
                        <span className="truncate">{spItem.title}</span>
                      </Link>
                    );
                  })}
                </div>
              </section>
            )}

            <ArticleReaderControls
              content={post.content}
              editHref={`/edit/${post.slug}`}
              readOnly={isReadOnlyMode()}
              postLang={post.lang}
              translation={
                translation
                  ? {
                      slug: translation.slug,
                      title: translation.title,
                      lang: translation.lang,
                    }
                  : null
              }
              translateHref={`/write?translateFrom=${encodeURIComponent(post.slug)}&lang=${targetLang}`}
              progressKey={`post:${post.slug}`}
              itemType="post"
              itemSlug={post.slug}
            />

            {(prevPart || nextPart) && (
              <nav
                aria-label="Series pagination"
                className="mt-12 grid grid-cols-1 gap-4 border-t border-dashed border-[var(--border)] pt-8 sm:grid-cols-2"
              >
                {prevPart ? (
                  <Link
                    href={`/posts/${prevPart.slug}`}
                    className="paper-card paper-card-hover group flex flex-col rounded-xl p-4"
                  >
                    <span className="inline-flex items-center gap-1 text-xs font-medium text-[var(--ink-muted)]">
                      <ArrowLeft className="h-3.5 w-3.5" />
                      Previous · Part {prevPart.part ?? ""}
                    </span>
                    <span className="mt-1 font-serif text-base font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                      {prevPart.title}
                    </span>
                  </Link>
                ) : (
                  <div />
                )}

                {nextPart ? (
                  <Link
                    href={`/posts/${nextPart.slug}`}
                    className="paper-card paper-card-hover group flex flex-col items-end rounded-xl p-4 text-right"
                  >
                    <span className="inline-flex items-center gap-1 text-xs font-medium text-[var(--ink-muted)]">
                      Next · Part {nextPart.part ?? ""}
                      <ArrowRight className="h-3.5 w-3.5" />
                    </span>
                    <span className="mt-1 font-serif text-base font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                      {nextPart.title}
                    </span>
                  </Link>
                ) : (
                  <div />
                )}
              </nav>
            )}

            {related.length > 0 && (
              <section className="mt-16 border-t border-dashed border-[var(--border)] pt-10">
                <h2 className="mb-5 text-xs font-semibold uppercase tracking-wider text-[var(--ink-muted)]">
                  More in {category?.name ?? post.category}
                </h2>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
                  {related.map((item) => (
                    <Link
                      key={item.slug}
                      href={`/posts/${item.slug}`}
                      className="paper-card paper-card-hover group rounded-xl p-4"
                    >
                      <h3 className="font-serif text-base font-bold text-[var(--ink)] group-hover:text-[var(--accent)]">
                        {item.title}
                      </h3>
                      <p className="mt-1.5 line-clamp-2 text-xs text-[var(--ink-muted)]">
                        {item.excerpt}
                      </p>
                      <span className="mt-3 block font-mono text-[0.6875rem] font-medium text-[var(--ink-muted)]">
                        {item.readingTime} min read
                      </span>
                    </Link>
                  ))}
                </div>
              </section>
            )}
          </div>

          <aside className="hidden lg:col-span-3 lg:block">
            <TableOfContents headings={headings} />
          </aside>
        </div>
      </main>
    </>
  );
}
