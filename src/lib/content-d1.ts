import type { D1Database } from "./cf-env";
import { DEFAULT_CATEGORIES } from "./site-config";
import { deriveExcerpt, detectContentBadges, estimateReadingTime, slugify } from "./slugify";
import type {
  BookChapter,
  BookChapterMeta,
  BookInput,
  BookMeta,
  BookUpdateInput,
  BookWithChapters,
  Category,
  CategoryWithCounts,
  ChapterInput,
  ContentBadge,
  ContentLang,
  MediaItem,
  MediaType,
  Post,
  PostInput,
  PostMeta,
  PostStatus,
  SearchResult,
} from "./types";

interface PostRow {
  slug: string;
  title: string;
  excerpt: string;
  category: string;
  tags_json: string;
  cover_image: string | null;
  status: string;
  created_at: string;
  updated_at: string;
  reading_time: number;
  badges_json: string;
  featured: number;
  series: string | null;
  part: number | null;
  lang: string;
  translation_slug: string | null;
  source_url: string | null;
  source_name: string | null;
  auto_fetched: number;
  content?: string;
}

interface BookRow {
  slug: string;
  title: string;
  subtitle: string;
  description: string;
  category: string;
  tags_json: string;
  cover_image: string | null;
  accent_color: string;
  status: string;
  created_at: string;
  updated_at: string;
  chapter_order_json: string;
}

interface ChapterRow {
  book_slug: string;
  slug: string;
  title: string;
  part: string;
  chapter_order: number;
  excerpt: string;
  status: string;
  created_at: string;
  updated_at: string;
  reading_time: number;
  badges_json: string;
  content?: string;
}

interface CategoryRow {
  slug: string;
  name: string;
  description: string;
  color: string;
  icon: string;
  sort_order: number;
}

interface MediaRow {
  rel_path: string;
  filename: string;
  url: string;
  type: string;
  size: number;
  created_at: string;
  title: string | null;
  category: string | null;
  description: string | null;
}

function safeJsonArray<T>(raw: string | null | undefined, fallback: T[] = []): T[] {
  if (!raw) return fallback;
  try {
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? (parsed as T[]) : fallback;
  } catch {
    return fallback;
  }
}

function rowToPostMeta(row: PostRow): PostMeta {
  return {
    slug: row.slug,
    title: row.title,
    excerpt: row.excerpt,
    category: row.category,
    tags: safeJsonArray<string>(row.tags_json),
    coverImage: row.cover_image ?? undefined,
    status: row.status === "draft" ? "draft" : "published",
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    readingTime: Number(row.reading_time) || 1,
    badges: safeJsonArray<ContentBadge>(row.badges_json),
    featured: Boolean(row.featured),
    series: row.series ?? undefined,
    part: row.part != null ? Number(row.part) : undefined,
    lang: row.lang === "vi" ? "vi" : "en",
    translationSlug: row.translation_slug ?? undefined,
    sourceUrl: row.source_url ?? undefined,
    sourceName: row.source_name ?? undefined,
    autoFetched: Boolean(row.auto_fetched),
  };
}

function rowToChapterMeta(row: ChapterRow): BookChapterMeta {
  return {
    slug: row.slug,
    bookSlug: row.book_slug,
    title: row.title,
    part: row.part || "Chapters",
    order: Number(row.chapter_order) || 1,
    excerpt: row.excerpt,
    status: row.status === "draft" ? "draft" : "published",
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    readingTime: Number(row.reading_time) || 1,
    badges: safeJsonArray<ContentBadge>(row.badges_json),
  };
}

function buildMarkdownSnippet(type: MediaType, url: string, label: string): string {
  if (type === "image") return `![${label}](${url})`;
  if (type === "video") return `<video src="${url}" controls></video>`;
  return `[📄 ${label}](${url})`;
}

// ---------- Categories ----------

export async function d1GetCategories(db: D1Database): Promise<Category[]> {
  const { results } = await db
    .prepare(
      "SELECT slug, name, description, color, icon, sort_order FROM categories ORDER BY sort_order ASC, name ASC"
    )
    .all<CategoryRow>();
  if (!results.length) {
    return DEFAULT_CATEGORIES;
  }
  return results.map((r) => ({
    slug: r.slug,
    name: r.name,
    description: r.description,
    color: r.color,
    icon: r.icon,
  }));
}

export async function d1GetCategoriesWithCounts(
  db: D1Database
): Promise<CategoryWithCounts[]> {
  const [categories, postCountsRes, bookCountsRes] = await Promise.all([
    d1GetCategories(db),
    db
      .prepare(
        "SELECT category, COUNT(*) AS cnt FROM posts WHERE status = 'published' GROUP BY category"
      )
      .all<{ category: string; cnt: number }>(),
    db
      .prepare(
        "SELECT category, COUNT(*) AS cnt FROM books WHERE status = 'published' GROUP BY category"
      )
      .all<{ category: string; cnt: number }>(),
  ]);

  const postMap = new Map(postCountsRes.results.map((r) => [r.category, Number(r.cnt)]));
  const bookMap = new Map(bookCountsRes.results.map((r) => [r.category, Number(r.cnt)]));

  return categories.map((cat) => ({
    ...cat,
    postCount: postMap.get(cat.slug) ?? 0,
    bookCount: bookMap.get(cat.slug) ?? 0,
  }));
}

export async function d1AddCategory(
  db: D1Database,
  input: { name: string; slug?: string; description?: string; color?: string; icon?: string }
): Promise<Category> {
  const slug = slugify(input.slug || input.name);
  const existing = await db
    .prepare("SELECT slug FROM categories WHERE slug = ?")
    .bind(slug)
    .first();
  if (existing) {
    throw new Error(`Category "${slug}" already exists.`);
  }
  const maxRow = await db
    .prepare("SELECT COALESCE(MAX(sort_order), 0) AS m FROM categories")
    .first<{ m: number }>();
  const sortOrder = (Number(maxRow?.m) || 0) + 1;
  const cat: Category = {
    slug,
    name: input.name.trim(),
    description: (input.description ?? "").trim() || `Notes on ${input.name.trim()}`,
    color: input.color?.trim() || "#6366f1",
    icon: input.icon?.trim() || "folder",
  };
  await db
    .prepare(
      "INSERT INTO categories (slug, name, description, color, icon, sort_order) VALUES (?, ?, ?, ?, ?, ?)"
    )
    .bind(cat.slug, cat.name, cat.description, cat.color, cat.icon, sortOrder)
    .run();
  return cat;
}

export async function d1DeleteCategory(db: D1Database, slug: string): Promise<void> {
  await db.prepare("DELETE FROM categories WHERE slug = ?").bind(slug).run();
}

// ---------- Posts ----------

export interface D1GetPostsOptions {
  category?: string;
  tag?: string;
  status?: PostStatus | "all";
  query?: string;
  lang?: ContentLang | "all";
  series?: string;
}

export async function d1GetAllPosts(
  db: D1Database,
  options: D1GetPostsOptions = {}
): Promise<PostMeta[]> {
  const where: string[] = [];
  const params: unknown[] = [];

  if (options.status && options.status !== "all") {
    where.push("status = ?");
    params.push(options.status);
  }
  if (options.category && options.category !== "all") {
    where.push("category = ?");
    params.push(options.category);
  }
  if (options.lang && options.lang !== "all") {
    where.push("lang = ?");
    params.push(options.lang);
  }
  if (options.series) {
    where.push("series = ?");
    params.push(options.series);
  }

  const sql = `SELECT slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched FROM posts ${
    where.length ? `WHERE ${where.join(" AND ")}` : ""
  } ORDER BY created_at DESC`;

  const stmt = params.length ? db.prepare(sql).bind(...params) : db.prepare(sql);
  const { results } = await stmt.all<PostRow>();
  let posts = results.map(rowToPostMeta);

  if (options.tag) {
    const targetTag = options.tag.toLowerCase();
    posts = posts.filter((p) => p.tags.some((t) => t.toLowerCase() === targetTag));
  }
  if (options.query && options.query.trim()) {
    const q = options.query.trim().toLowerCase();
    posts = posts.filter(
      (p) =>
        p.title.toLowerCase().includes(q) ||
        p.excerpt.toLowerCase().includes(q) ||
        p.category.toLowerCase().includes(q) ||
        p.tags.some((t) => t.toLowerCase().includes(q))
    );
  }

  return posts;
}

export async function d1GetPostBySlug(db: D1Database, slug: string): Promise<Post | null> {
  const row = await db
    .prepare("SELECT * FROM posts WHERE slug = ?")
    .bind(slug)
    .first<PostRow>();
  if (!row) return null;
  return {
    ...rowToPostMeta(row),
    content: row.content ?? "",
  };
}

export async function d1SavePost(db: D1Database, input: PostInput): Promise<Post> {
  const targetSlug = slugify(input.slug || input.title);
  const existing = await d1GetPostBySlug(db, input.previousSlug || targetSlug);
  const now = new Date().toISOString();
  const content = input.content ?? "";
  const title = input.title.trim();
  const excerpt = input.excerpt?.trim() || deriveExcerpt(content);
  const tags = (input.tags ?? []).map((t) => t.trim()).filter(Boolean);
  const status: PostStatus = input.status === "draft" ? "draft" : "published";
  const lang: ContentLang = input.lang === "vi" ? "vi" : "en";
  const readingTime = estimateReadingTime(content);
  const badges = detectContentBadges(content);

  const post: Post = {
    slug: targetSlug,
    title,
    excerpt,
    category: input.category || "backend",
    tags,
    coverImage: input.coverImage?.trim() || undefined,
    status,
    createdAt: existing?.createdAt ?? now,
    updatedAt: now,
    readingTime,
    badges,
    featured: Boolean(input.featured),
    series: input.series?.trim() || undefined,
    part: typeof input.part === "number" && Number.isFinite(input.part) ? input.part : undefined,
    lang,
    translationSlug: input.translationSlug?.trim() || undefined,
    sourceUrl: input.sourceUrl?.trim() || existing?.sourceUrl,
    sourceName: input.sourceName?.trim() || existing?.sourceName,
    autoFetched: input.autoFetched ?? existing?.autoFetched ?? false,
    content,
  };

  if (input.previousSlug && input.previousSlug !== targetSlug) {
    await db.prepare("DELETE FROM posts WHERE slug = ?").bind(input.previousSlug).run();
  }

  await db
    .prepare(
      `INSERT INTO posts (
        slug, title, excerpt, category, tags_json, cover_image, status,
        created_at, updated_at, reading_time, badges_json, featured,
        series, part, lang, translation_slug, source_url, source_name,
        auto_fetched, content
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(slug) DO UPDATE SET
        title=excluded.title, excerpt=excluded.excerpt, category=excluded.category,
        tags_json=excluded.tags_json, cover_image=excluded.cover_image, status=excluded.status,
        updated_at=excluded.updated_at, reading_time=excluded.reading_time,
        badges_json=excluded.badges_json, featured=excluded.featured,
        series=excluded.series, part=excluded.part, lang=excluded.lang,
        translation_slug=excluded.translation_slug, source_url=excluded.source_url,
        source_name=excluded.source_name, auto_fetched=excluded.auto_fetched,
        content=excluded.content`
    )
    .bind(
      post.slug,
      post.title,
      post.excerpt,
      post.category,
      JSON.stringify(post.tags),
      post.coverImage ?? null,
      post.status,
      post.createdAt,
      post.updatedAt,
      post.readingTime,
      JSON.stringify(post.badges),
      post.featured ? 1 : 0,
      post.series ?? null,
      post.part ?? null,
      post.lang,
      post.translationSlug ?? null,
      post.sourceUrl ?? null,
      post.sourceName ?? null,
      post.autoFetched ? 1 : 0,
      post.content
    )
    .run();

  return post;
}

export async function d1DeletePost(db: D1Database, slug: string): Promise<void> {
  await db.prepare("DELETE FROM posts WHERE slug = ?").bind(slug).run();
}

// ---------- Books & Chapters ----------

function buildBookWithChapters(
  bookRow: BookRow,
  chapterRows: ChapterRow[],
  includeDraftChapters: boolean
): BookWithChapters {
  const orderList = safeJsonArray<string>(bookRow.chapter_order_json);
  const orderIndex = new Map(orderList.map((s, idx) => [s, idx]));

  let chapters = chapterRows
    .map(rowToChapterMeta)
    .filter((c) => includeDraftChapters || c.status === "published");

  chapters.sort((a, b) => {
    const ia = orderIndex.has(a.slug) ? orderIndex.get(a.slug)! : Number.MAX_SAFE_INTEGER;
    const ib = orderIndex.has(b.slug) ? orderIndex.get(b.slug)! : Number.MAX_SAFE_INTEGER;
    if (ia !== ib) return ia - ib;
    if (a.order !== b.order) return a.order - b.order;
    return a.slug.localeCompare(b.slug);
  });

  const meta: BookMeta = {
    slug: bookRow.slug,
    title: bookRow.title,
    subtitle: bookRow.subtitle,
    description: bookRow.description,
    category: bookRow.category,
    tags: safeJsonArray<string>(bookRow.tags_json),
    coverImage: bookRow.cover_image ?? undefined,
    accentColor: bookRow.accent_color || "#c85a32",
    status: bookRow.status === "draft" ? "draft" : "published",
    createdAt: bookRow.created_at,
    updatedAt: bookRow.updated_at,
  };

  return {
    ...meta,
    chapters,
    totalReadingTime: chapters.reduce((acc, c) => acc + c.readingTime, 0),
  };
}

export async function d1GetAllBooks(
  db: D1Database,
  options: { category?: string; status?: PostStatus | "all"; includeDraftChapters?: boolean } = {}
): Promise<BookWithChapters[]> {
  const where: string[] = [];
  const params: unknown[] = [];
  if (options.status && options.status !== "all") {
    where.push("status = ?");
    params.push(options.status);
  }
  if (options.category && options.category !== "all") {
    where.push("category = ?");
    params.push(options.category);
  }

  const sql = `SELECT * FROM books ${where.length ? `WHERE ${where.join(" AND ")}` : ""} ORDER BY updated_at DESC`;
  const booksRes = await (params.length ? db.prepare(sql).bind(...params) : db.prepare(sql)).all<BookRow>();
  const chaptersRes = await db
    .prepare(
      "SELECT book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json FROM book_chapters ORDER BY chapter_order ASC"
    )
    .all<ChapterRow>();

  const byBook = new Map<string, ChapterRow[]>();
  for (const ch of chaptersRes.results) {
    const arr = byBook.get(ch.book_slug) ?? [];
    arr.push(ch);
    byBook.set(ch.book_slug, arr);
  }

  return booksRes.results.map((b) =>
    buildBookWithChapters(b, byBook.get(b.slug) ?? [], Boolean(options.includeDraftChapters))
  );
}

export async function d1GetBookBySlug(
  db: D1Database,
  bookSlug: string,
  includeDraftChapters = false
): Promise<BookWithChapters | null> {
  const bookRow = await db
    .prepare("SELECT * FROM books WHERE slug = ?")
    .bind(bookSlug)
    .first<BookRow>();
  if (!bookRow) return null;

  const { results } = await db
    .prepare(
      "SELECT book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json FROM book_chapters WHERE book_slug = ? ORDER BY chapter_order ASC"
    )
    .bind(bookSlug)
    .all<ChapterRow>();

  return buildBookWithChapters(bookRow, results, includeDraftChapters);
}

export async function d1CreateBook(
  db: D1Database,
  input: BookInput
): Promise<BookWithChapters> {
  const slug = slugify(input.slug || input.title);
  const now = new Date().toISOString();
  const tags = (input.tags ?? []).map((t) => t.trim()).filter(Boolean);

  await db
    .prepare(
      `INSERT INTO books (
        slug, title, subtitle, description, category, tags_json, cover_image,
        accent_color, status, created_at, updated_at, chapter_order_json
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, '[]')`
    )
    .bind(
      slug,
      input.title.trim(),
      input.subtitle?.trim() ?? "",
      input.description?.trim() ?? "",
      input.category || "system-design",
      JSON.stringify(tags),
      input.coverImage?.trim() || null,
      input.accentColor?.trim() || "#c85a32",
      input.status === "draft" ? "draft" : "published",
      now,
      now
    )
    .run();

  return (await d1GetBookBySlug(db, slug, true))!;
}

export async function d1UpdateBook(
  db: D1Database,
  bookSlug: string,
  input: BookUpdateInput
): Promise<BookWithChapters | null> {
  const existing = await db
    .prepare("SELECT * FROM books WHERE slug = ?")
    .bind(bookSlug)
    .first<BookRow>();
  if (!existing) return null;

  const now = new Date().toISOString();
  await db
    .prepare(
      `UPDATE books SET
        title = ?, subtitle = ?, description = ?, category = ?, tags_json = ?,
        cover_image = ?, accent_color = ?, status = ?, updated_at = ?, chapter_order_json = ?
       WHERE slug = ?`
    )
    .bind(
      input.title?.trim() ?? existing.title,
      input.subtitle !== undefined ? input.subtitle.trim() : existing.subtitle,
      input.description !== undefined ? input.description.trim() : existing.description,
      input.category ?? existing.category,
      input.tags !== undefined ? JSON.stringify(input.tags) : existing.tags_json,
      input.coverImage !== undefined ? input.coverImage.trim() || null : existing.cover_image,
      input.accentColor ?? existing.accent_color,
      input.status ?? existing.status,
      now,
      input.chapterOrder !== undefined
        ? JSON.stringify(input.chapterOrder)
        : existing.chapter_order_json,
      bookSlug
    )
    .run();

  return d1GetBookBySlug(db, bookSlug, true);
}

export async function d1DeleteBook(db: D1Database, bookSlug: string): Promise<void> {
  await db.prepare("DELETE FROM book_chapters WHERE book_slug = ?").bind(bookSlug).run();
  await db.prepare("DELETE FROM books WHERE slug = ?").bind(bookSlug).run();
}

export async function d1GetChapter(
  db: D1Database,
  bookSlug: string,
  chapterSlug: string
): Promise<BookChapter | null> {
  const row = await db
    .prepare("SELECT * FROM book_chapters WHERE book_slug = ? AND slug = ?")
    .bind(bookSlug, chapterSlug)
    .first<ChapterRow>();
  if (!row) return null;
  return {
    ...rowToChapterMeta(row),
    content: row.content ?? "",
  };
}

export async function d1SaveChapter(
  db: D1Database,
  bookSlug: string,
  input: ChapterInput
): Promise<BookChapter> {
  const targetSlug = slugify(input.slug || input.title);
  const existing = await d1GetChapter(db, bookSlug, input.previousSlug || targetSlug);
  const now = new Date().toISOString();
  const content = input.content ?? "";
  const chapter: BookChapter = {
    slug: targetSlug,
    bookSlug,
    title: input.title.trim(),
    part: input.part?.trim() || existing?.part || "Chapters",
    order: input.order ?? existing?.order ?? 1,
    excerpt: input.excerpt?.trim() || deriveExcerpt(content),
    status: input.status === "draft" ? "draft" : "published",
    createdAt: existing?.createdAt ?? now,
    updatedAt: now,
    readingTime: estimateReadingTime(content),
    badges: detectContentBadges(content),
    content,
  };

  if (input.previousSlug && input.previousSlug !== targetSlug) {
    await db
      .prepare("DELETE FROM book_chapters WHERE book_slug = ? AND slug = ?")
      .bind(bookSlug, input.previousSlug)
      .run();
  }

  await db
    .prepare(
      `INSERT INTO book_chapters (
        book_slug, slug, title, part, chapter_order, excerpt, status,
        created_at, updated_at, reading_time, badges_json, content
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(book_slug, slug) DO UPDATE SET
        title=excluded.title, part=excluded.part, chapter_order=excluded.chapter_order,
        excerpt=excluded.excerpt, status=excluded.status, updated_at=excluded.updated_at,
        reading_time=excluded.reading_time, badges_json=excluded.badges_json, content=excluded.content`
    )
    .bind(
      chapter.bookSlug,
      chapter.slug,
      chapter.title,
      chapter.part,
      chapter.order,
      chapter.excerpt,
      chapter.status,
      chapter.createdAt,
      chapter.updatedAt,
      chapter.readingTime,
      JSON.stringify(chapter.badges),
      chapter.content
    )
    .run();

  await db.prepare("UPDATE books SET updated_at = ? WHERE slug = ?").bind(now, bookSlug).run();
  return chapter;
}

export async function d1DeleteChapter(
  db: D1Database,
  bookSlug: string,
  chapterSlug: string
): Promise<void> {
  await db
    .prepare("DELETE FROM book_chapters WHERE book_slug = ? AND slug = ?")
    .bind(bookSlug, chapterSlug)
    .run();
}

// ---------- Media ----------

export async function d1ListMedia(
  db: D1Database,
  filterType?: MediaType | "all"
): Promise<MediaItem[]> {
  const sql =
    filterType && filterType !== "all"
      ? "SELECT * FROM media_items WHERE type = ? ORDER BY created_at DESC"
      : "SELECT * FROM media_items ORDER BY created_at DESC";
  const stmt =
    filterType && filterType !== "all" ? db.prepare(sql).bind(filterType) : db.prepare(sql);
  const { results } = await stmt.all<MediaRow>();

  return results.map((r) => {
    const type: MediaType =
      r.type === "video" ? "video" : r.type === "pdf" ? "pdf" : "image";
    const label = r.title || r.filename;
    return {
      filename: r.filename,
      relPath: r.rel_path,
      url: r.url,
      type,
      size: Number(r.size) || 0,
      createdAt: r.created_at,
      title: r.title ?? undefined,
      category: r.category ?? undefined,
      description: r.description ?? undefined,
      markdownSnippet: buildMarkdownSnippet(type, r.url, label),
    };
  });
}

export async function d1UpdateMediaMeta(
  db: D1Database,
  relPath: string,
  patch: { title?: string; category?: string; description?: string }
): Promise<MediaItem | null> {
  const existing = await db
    .prepare("SELECT * FROM media_items WHERE rel_path = ?")
    .bind(relPath)
    .first<MediaRow>();
  if (!existing) return null;

  const nextTitle =
    patch.title !== undefined
      ? patch.title.trim() || existing.filename.replace(/\.[^.]+$/, "")
      : existing.title;
  const nextCategory =
    patch.category !== undefined ? patch.category.trim() || null : existing.category;
  const nextDescription =
    patch.description !== undefined ? patch.description.trim() || null : existing.description;

  await db
    .prepare(
      "UPDATE media_items SET title = ?, category = ?, description = ? WHERE rel_path = ?"
    )
    .bind(nextTitle, nextCategory, nextDescription, relPath)
    .run();

  const type: MediaType =
    existing.type === "video" ? "video" : existing.type === "pdf" ? "pdf" : "image";
  const label = nextTitle || existing.filename;
  return {
    filename: existing.filename,
    relPath: existing.rel_path,
    url: existing.url,
    type,
    size: Number(existing.size) || 0,
    createdAt: existing.created_at,
    title: nextTitle ?? undefined,
    category: nextCategory ?? undefined,
    description: nextDescription ?? undefined,
    markdownSnippet: buildMarkdownSnippet(type, existing.url, label),
  };
}

// ---------- Search ----------

export async function d1SearchAllContent(
  db: D1Database,
  query: string
): Promise<SearchResult[]> {
  const q = query.trim().toLowerCase();
  if (!q) return [];

  const [posts, books, categories] = await Promise.all([
    d1GetAllPosts(db, { status: "published" }),
    d1GetAllBooks(db, { status: "published" }),
    d1GetCategories(db),
  ]);

  const results: SearchResult[] = [];

  for (const cat of categories) {
    if (cat.name.toLowerCase().includes(q) || cat.description.toLowerCase().includes(q)) {
      results.push({
        id: `cat-${cat.slug}`,
        type: "category",
        title: cat.name,
        subtitle: cat.description,
        url: `/categories/${cat.slug}`,
        category: cat.slug,
        badge: "Topic",
      });
    }
  }

  for (const post of posts) {
    if (
      post.title.toLowerCase().includes(q) ||
      post.excerpt.toLowerCase().includes(q) ||
      post.tags.some((t) => t.toLowerCase().includes(q)) ||
      post.category.toLowerCase().includes(q)
    ) {
      results.push({
        id: `post-${post.slug}`,
        type: "post",
        title: post.title,
        subtitle: `${post.category} · ${post.readingTime} min read`,
        url: `/posts/${post.slug}`,
        category: post.category,
        badge: post.badges[0] ?? "Post",
        excerpt: post.excerpt,
      });
    }
  }

  for (const book of books) {
    if (
      book.title.toLowerCase().includes(q) ||
      book.subtitle.toLowerCase().includes(q) ||
      book.description.toLowerCase().includes(q)
    ) {
      results.push({
        id: `book-${book.slug}`,
        type: "book",
        title: book.title,
        subtitle: `${book.chapters.length} chapters · ${book.totalReadingTime} min`,
        url: `/books/${book.slug}`,
        category: book.category,
        badge: "Book",
        excerpt: book.description,
      });
    }
    for (const ch of book.chapters) {
      if (ch.title.toLowerCase().includes(q) || ch.excerpt.toLowerCase().includes(q)) {
        results.push({
          id: `chapter-${book.slug}-${ch.slug}`,
          type: "chapter",
          title: ch.title,
          subtitle: `${book.title} · ${ch.part}`,
          url: `/books/${book.slug}/${ch.slug}`,
          category: book.category,
          badge: "Chapter",
          excerpt: ch.excerpt,
        });
      }
    }
  }

  return results.slice(0, 30);
}
