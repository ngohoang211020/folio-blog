import Link from "next/link";
import { notFound } from "next/navigation";
import type { Metadata } from "next";
import { ArrowLeft, BookOpen, Clock, FileText, Layers, PenSquare } from "lucide-react";
import {
  getAllBooks,
  getAllPosts,
  getCategories,
  isReadOnlyMode,
} from "@/lib/content-fs";
import type { PostMeta } from "@/lib/types";
import { CategoryIcon } from "@/components/CategoryIcon";

export const dynamic = "force-dynamic";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const categories = await getCategories();
  const cat = categories.find((c) => c.slug === slug);
  return {
    title: cat ? `${cat.name} — Topic Hub` : "Topic Not Found",
  };
}

export default async function CategoryDetailPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const [categories, posts, books] = await Promise.all([
    getCategories(),
    getAllPosts({ category: slug, status: "published" }),
    getAllBooks({ category: slug, includeDrafts: false }),
  ]);

  const category = categories.find((c) => c.slug === slug);
  if (!category) {
    notFound();
  }

  const readOnly = isReadOnlyMode();

  const seriesMap = new Map<string, PostMeta[]>();
  const standalonePosts: PostMeta[] = [];

  for (const p of posts) {
    if (p.series?.trim()) {
      const key = p.series.trim();
      const arr = seriesMap.get(key) ?? [];
      arr.push(p);
      seriesMap.set(key, arr);
    } else {
      standalonePosts.push(p);
    }
  }

  const orderedSeries = Array.from(seriesMap.entries()).map(([name, items]) => ({
    name,
    items: [...items].sort((a, b) => {
      const diff = (a.part ?? 999) - (b.part ?? 999);
      if (diff !== 0) return diff;
      return new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime();
    }),
  }));

  return (
    <main className="mx-auto max-w-6xl px-4 py-8 sm:px-6 lg:px-8">
      <div className="mb-6">
        <Link
          href="/categories"
          className="inline-flex items-center gap-1.5 text-xs font-medium text-zinc-500 hover:text-zinc-900 dark:text-zinc-400 dark:hover:text-zinc-100"
        >
          <ArrowLeft className="h-3.5 w-3.5" />
          All Topics
        </Link>
      </div>

      <header className="mb-10 flex flex-col gap-4 rounded-3xl border border-zinc-200 bg-white p-8 shadow-2xs sm:flex-row sm:items-center sm:justify-between dark:border-zinc-800 dark:bg-[#161922]">
        <div className="flex items-start gap-4">
          <div
            className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl text-white shadow-sm"
            style={{ backgroundColor: category.color }}
          >
            <CategoryIcon icon={category.icon} className="h-7 w-7" />
          </div>
          <div>
            <h1 className="font-serif text-3xl font-bold text-zinc-900 sm:text-4xl dark:text-zinc-50">
              {category.name}
            </h1>
            <p className="mt-1.5 max-w-2xl text-sm text-zinc-600 dark:text-zinc-400">
              {category.description}
            </p>
            <div className="mt-3 flex items-center gap-4 text-xs font-medium text-zinc-500 dark:text-zinc-400">
              <span>{posts.length} articles</span>
              <span>·</span>
              <span>{books.length} books</span>
            </div>
          </div>
        </div>

        {!readOnly && (
          <Link
            href={`/write?category=${encodeURIComponent(category.slug)}`}
            className="inline-flex shrink-0 items-center gap-2 rounded-full bg-emerald-600 px-5 py-2.5 text-xs font-semibold text-white hover:bg-emerald-700"
          >
            <PenSquare className="h-4 w-4" />
            Write in {category.name}
          </Link>
        )}
      </header>

      {/* Books in this Category */}
      {books.length > 0 && (
        <section className="mb-12">
          <h2 className="mb-4 flex items-center gap-2 font-serif text-2xl font-bold text-zinc-900 dark:text-zinc-100">
            <BookOpen className="h-5 w-5 text-emerald-600 dark:text-emerald-400" />
            Books &amp; Handbooks
          </h2>
          <div className="grid grid-cols-1 gap-5 md:grid-cols-2">
            {books.map((book) => (
              <Link
                key={book.slug}
                href={`/books/${book.slug}`}
                className="group flex overflow-hidden rounded-2xl border border-zinc-200 bg-white shadow-2xs transition-colors hover:border-emerald-500/50 dark:border-zinc-800 dark:bg-[#161922]"
              >
                <div
                  className="w-2.5 shrink-0"
                  style={{ backgroundColor: book.accentColor }}
                />
                <div className="p-5">
                  <h3 className="font-serif text-xl font-bold text-zinc-900 group-hover:text-emerald-700 dark:text-zinc-100 dark:group-hover:text-emerald-400">
                    {book.title}
                  </h3>
                  {book.subtitle && (
                    <p className="mt-1 text-xs font-medium text-zinc-500 dark:text-zinc-400">
                      {book.subtitle}
                    </p>
                  )}
                  <p className="mt-2 line-clamp-2 text-sm text-zinc-600 dark:text-zinc-400">
                    {book.description}
                  </p>
                  <div className="mt-3 flex items-center gap-3 text-xs text-zinc-400">
                    <span>{book.chapters.length} chapters</span>
                    <span>·</span>
                    <span>{book.totalReadingTime} min read</span>
                  </div>
                </div>
              </Link>
            ))}
          </div>
        </section>
      )}

      {/* Articles in this Category */}
      <section className="space-y-10">
        {orderedSeries.map((group) => (
          <div
            key={group.name}
            className="overflow-hidden rounded-2xl border border-zinc-200 bg-white shadow-2xs dark:border-zinc-800 dark:bg-[#161922]"
          >
            <div className="flex flex-wrap items-center justify-between gap-2 border-b border-zinc-200 bg-zinc-50/80 px-5 py-3.5 dark:border-zinc-800 dark:bg-[#1A1F2B]">
              <div className="flex items-center gap-2">
                <Layers className="h-4 w-4 text-emerald-600 dark:text-emerald-400" />
                <h2 className="font-serif text-lg font-bold text-zinc-900 dark:text-zinc-100">
                  {group.name}
                </h2>
              </div>
              <span className="text-xs font-medium text-zinc-500 dark:text-zinc-400">
                {group.items.length} parts · Ordered Part 1 → {group.items.length}
              </span>
            </div>

            <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
              {group.items.map((post) => (
                <Link
                  key={post.slug}
                  href={`/posts/${post.slug}`}
                  className="group flex flex-col justify-between gap-2 px-5 py-4 transition-colors hover:bg-zinc-50/80 sm:flex-row sm:items-center dark:hover:bg-zinc-800/30"
                >
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-2.5">
                      <span className="shrink-0 rounded-full bg-emerald-50 px-2.5 py-0.5 font-mono text-[0.6875rem] font-semibold text-emerald-700 dark:bg-emerald-950/60 dark:text-emerald-300">
                        Part {post.part ?? "?"}
                      </span>
                      <h3 className="truncate font-serif text-lg font-bold text-zinc-900 group-hover:text-emerald-700 dark:text-zinc-100 dark:group-hover:text-emerald-400">
                        {post.title}
                      </h3>
                    </div>
                    <p className="mt-1 line-clamp-1 pl-16 text-xs text-zinc-500 dark:text-zinc-400">
                      {post.excerpt}
                    </p>
                  </div>

                  <span className="inline-flex shrink-0 items-center gap-1 text-xs text-zinc-400">
                    <Clock className="h-3.5 w-3.5" />
                    {post.readingTime} min
                  </span>
                </Link>
              ))}
            </div>
          </div>
        ))}

        <div>
          <h2 className="mb-4 flex items-center gap-2 font-serif text-2xl font-bold text-zinc-900 dark:text-zinc-100">
            <FileText className="h-5 w-5 text-emerald-600 dark:text-emerald-400" />
            {orderedSeries.length > 0 ? "Standalone Articles & Notes" : "Articles & Notes"}
          </h2>

          {posts.length === 0 ? (
            <div className="rounded-2xl border border-dashed border-zinc-300 bg-white/60 p-10 text-center dark:border-zinc-800 dark:bg-[#161922]/40">
              <p className="text-sm text-zinc-500 dark:text-zinc-400">
                No articles in {category.name} yet.
              </p>
            </div>
          ) : standalonePosts.length === 0 ? (
            <p className="text-sm text-zinc-500 dark:text-zinc-400">
              All articles in {category.name} are organized in the ordered learning series above.
            </p>
          ) : (
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {standalonePosts.map((post) => (
                <Link
                  key={post.slug}
                  href={`/posts/${post.slug}`}
                  className="group rounded-2xl border border-zinc-200 bg-white p-6 shadow-2xs transition-colors hover:border-emerald-500/50 dark:border-zinc-800 dark:bg-[#161922]"
                >
                  <div className="flex items-center gap-2 text-xs text-zinc-500 dark:text-zinc-400">
                    <span>
                      {new Date(post.createdAt).toLocaleDateString("en-US", {
                        month: "short",
                        day: "numeric",
                        year: "numeric",
                      })}
                    </span>
                    <span>·</span>
                    <span className="inline-flex items-center gap-1">
                      <Clock className="h-3.5 w-3.5" />
                      {post.readingTime} min read
                    </span>
                  </div>
                  <h3 className="mt-2 font-serif text-xl font-bold text-zinc-900 group-hover:text-emerald-700 dark:text-zinc-100 dark:group-hover:text-emerald-400">
                    {post.title}
                  </h3>
                  <p className="mt-2 line-clamp-2 text-sm text-zinc-600 dark:text-zinc-400">
                    {post.excerpt}
                  </p>
                </Link>
              ))}
            </div>
          )}
        </div>
      </section>
    </main>
  );
}
