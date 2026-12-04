import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import matter from "gray-matter";
import { getD1, isCloudflareRuntime } from "./cf-env";
import {
  d1AddCategory,
  d1CreateBook,
  d1DeleteBook,
  d1DeleteCategory,
  d1DeleteChapter,
  d1DeletePost,
  d1GetAllBooks,
  d1GetAllPosts,
  d1GetBookBySlug,
  d1GetCategories,
  d1GetCategoriesWithCounts,
  d1GetChapter,
  d1GetPostBySlug,
  d1ListMedia,
  d1SaveChapter,
  d1SavePost,
  d1SearchAllContent,
  d1UpdateBook,
  d1UpdateMediaMeta,
} from "./content-d1";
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
  ContentLang,
  LibraryDocumentMeta,
  MediaItem,
  MediaType,
  Post,
  PostInput,
  PostMeta,
  PostStatus,
  SearchResult,
} from "./types";

export const CONTENT_DIR = path.join(process.cwd(), "content");
export const POSTS_DIR = path.join(CONTENT_DIR, "posts");
export const BOOKS_DIR = path.join(CONTENT_DIR, "books");
export const MEDIA_DIR = path.join(CONTENT_DIR, "media");
export const IMAGES_DIR = path.join(MEDIA_DIR, "images");
export const VIDEOS_DIR = path.join(MEDIA_DIR, "videos");
export const DOCUMENTS_DIR = path.join(MEDIA_DIR, "documents");
export const CATEGORIES_FILE = path.join(CONTENT_DIR, "categories.json");
export const LIBRARY_META_FILE = path.join(MEDIA_DIR, "library.json");

export class ReadOnlyModeError extends Error {
  constructor(message = "Blog storage is in read-only mode.") {
    super(message);
    this.name = "ReadOnlyModeError";
  }
}

export class ValidationError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "ValidationError";
  }
}

export class NotFoundError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "NotFoundError";
  }
}

export function isReadOnlyMode(): boolean {
  if (process.env.BLOG_READ_ONLY === "true") {
    return true;
  }
  if (isCloudflareRuntime()) {
    return false;
  }
  try {
    const target = fs.existsSync(CONTENT_DIR) ? CONTENT_DIR : process.cwd();
    fs.accessSync(target, fs.constants.W_OK);
    return false;
  } catch {
    return true;
  }
}

function assertWritable(): void {
  if (isReadOnlyMode()) {
    throw new ReadOnlyModeError(
      "Filesystem writes are disabled in read-only deployment mode. Download the Markdown file or edit in local/Git mode."
    );
  }
}

function assertValidSlug(raw: string, label = "slug"): string {
  const cleaned = raw.trim();
  if (!cleaned || !/^[a-z0-9][a-z0-9-_]*$/i.test(cleaned) || cleaned.includes("..")) {
    throw new ValidationError(`Invalid ${label}: "${raw}"`);
  }
  return cleaned;
}

async function ensureDirs(): Promise<void> {
  if (isReadOnlyMode()) return;
  await fsp.mkdir(POSTS_DIR, { recursive: true });
  await fsp.mkdir(BOOKS_DIR, { recursive: true });
  await fsp.mkdir(IMAGES_DIR, { recursive: true });
  await fsp.mkdir(VIDEOS_DIR, { recursive: true });
  await fsp.mkdir(DOCUMENTS_DIR, { recursive: true });
}

function normalizeDate(value: unknown, fallback?: Date): string {
  if (value instanceof Date && !Number.isNaN(value.getTime())) {
    return value.toISOString();
  }
  if (typeof value === "string" && value.trim()) {
    const parsed = new Date(value);
    if (!Number.isNaN(parsed.getTime())) {
      return parsed.toISOString();
    }
  }
  return (fallback ?? new Date()).toISOString();
}

function normalizeTags(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  return value
    .map((item) => String(item).trim())
    .filter(Boolean);
}

function normalizeStatus(value: unknown): PostStatus {
  return value === "draft" ? "draft" : "published";
}

async function readJsonFile<T>(filePath: string, fallback: T): Promise<T> {
  try {
    const raw = await fsp.readFile(filePath, "utf8");
    return JSON.parse(raw) as T;
  } catch {
    return fallback;
  }
}

async function writeJsonFile(filePath: string, data: unknown): Promise<void> {
  assertWritable();
  await fsp.mkdir(path.dirname(filePath), { recursive: true });
  await fsp.writeFile(filePath, JSON.stringify(data, null, 2) + "\n", "utf8");
}

function stripUndefined<T extends Record<string, unknown>>(obj: T): Partial<T> {
  const result: Partial<T> = {};
  for (const [key, value] of Object.entries(obj)) {
    if (value !== undefined) {
      result[key as keyof T] = value as T[keyof T];
    }
  }
  return result;
}

// ============================================================================
// Categories
// ============================================================================

export async function getCategories(): Promise<Category[]> {
  const db = await getD1();
  if (db) return d1GetCategories(db);

  if (!fs.existsSync(CATEGORIES_FILE)) {
    if (!isReadOnlyMode()) {
      await ensureDirs();
      await writeJsonFile(CATEGORIES_FILE, DEFAULT_CATEGORIES);
    }
    return [...DEFAULT_CATEGORIES];
  }

  const parsed = await readJsonFile<Category[]>(CATEGORIES_FILE, DEFAULT_CATEGORIES);
  return parsed.length > 0 ? parsed : [...DEFAULT_CATEGORIES];
}

export async function getCategoriesWithCounts(): Promise<CategoryWithCounts[]> {
  const db = await getD1();
  if (db) return d1GetCategoriesWithCounts(db);

  const [categories, posts, books] = await Promise.all([
    getCategories(),
    getAllPosts({ includeDrafts: false }),
    getAllBooks({ includeDrafts: false }),
  ]);

  const postCounts = new Map<string, number>();
  for (const post of posts) {
    postCounts.set(post.category, (postCounts.get(post.category) ?? 0) + 1);
  }

  const bookCounts = new Map<string, number>();
  for (const book of books) {
    bookCounts.set(book.category, (bookCounts.get(book.category) ?? 0) + 1);
  }

  return categories.map((cat) => ({
    ...cat,
    postCount: postCounts.get(cat.slug) ?? 0,
    bookCount: bookCounts.get(cat.slug) ?? 0,
  }));
}

export async function addCategory(input: {
  name: string;
  slug?: string;
  description?: string;
  color?: string;
  icon?: string;
}): Promise<Category> {
  const db = await getD1();
  if (db) {
    if (!input.name?.trim()) throw new ValidationError("Category name is required.");
    try {
      return await d1AddCategory(db, input);
    } catch (err) {
      throw new ValidationError(err instanceof Error ? err.message : "Failed to add category.");
    }
  }

  assertWritable();
  const name = input.name?.trim();
  if (!name) {
    throw new ValidationError("Category name is required.");
  }

  const categories = await getCategories();
  const slug = slugify(input.slug?.trim() || name);

  if (categories.some((c) => c.slug === slug)) {
    throw new ValidationError(`Category "${slug}" already exists.`);
  }

  const newCat: Category = {
    slug,
    name,
    description: input.description?.trim() || `Technical notes and guides on ${name}.`,
    color: input.color?.trim() || "#059669",
    icon: input.icon?.trim() || "folder",
  };

  await writeJsonFile(CATEGORIES_FILE, [...categories, newCat]);
  return newCat;
}

export async function deleteCategory(slug: string): Promise<void> {
  const db = await getD1();
  if (db) {
    const validSlug = assertValidSlug(slug, "category slug");
    return d1DeleteCategory(db, validSlug);
  }

  assertWritable();
  const validSlug = assertValidSlug(slug, "category slug");
  const categories = await getCategories();
  const filtered = categories.filter((c) => c.slug !== validSlug);
  if (filtered.length === categories.length) {
    throw new NotFoundError(`Category "${validSlug}" not found.`);
  }
  await writeJsonFile(CATEGORIES_FILE, filtered);
}

// ============================================================================
// Posts
// ============================================================================

async function parsePostFile(filePath: string): Promise<Post> {
  const [raw, stat] = await Promise.all([
    fsp.readFile(filePath, "utf8"),
    fsp.stat(filePath),
  ]);
  const parsed = matter(raw);
  const slug = path.basename(filePath, ".md");
  const data = parsed.data as Record<string, unknown>;
  const content = parsed.content.trimStart();

  const title = typeof data.title === "string" && data.title.trim() ? data.title.trim() : slug;
  const excerpt =
    typeof data.excerpt === "string" && data.excerpt.trim()
      ? data.excerpt.trim()
      : deriveExcerpt(content);

  const rawPart =
    typeof data.part === "number"
      ? data.part
      : typeof data.part === "string"
        ? Number(data.part)
        : NaN;
  const part = Number.isFinite(rawPart) && rawPart > 0 ? Math.floor(rawPart) : undefined;
  const series =
    typeof data.series === "string" && data.series.trim() ? data.series.trim() : undefined;
  const lang: ContentLang = data.lang === "vi" ? "vi" : "en";
  const translationSlug =
    typeof data.translationSlug === "string" && data.translationSlug.trim()
      ? data.translationSlug.trim()
      : undefined;
  const sourceUrl =
    typeof data.sourceUrl === "string" && data.sourceUrl.trim() ? data.sourceUrl.trim() : undefined;
  const sourceName =
    typeof data.sourceName === "string" && data.sourceName.trim() ? data.sourceName.trim() : undefined;
  const autoFetched = Boolean(data.autoFetched) || undefined;

  return {
    slug,
    title,
    excerpt,
    category: typeof data.category === "string" && data.category.trim() ? data.category.trim() : "backend",
    tags: normalizeTags(data.tags),
    coverImage: typeof data.coverImage === "string" && data.coverImage.trim() ? data.coverImage.trim() : undefined,
    status: normalizeStatus(data.status),
    createdAt: normalizeDate(data.createdAt, stat.birthtime),
    updatedAt: normalizeDate(data.updatedAt, stat.mtime),
    readingTime: estimateReadingTime(content),
    badges: detectContentBadges(content),
    featured: Boolean(data.featured),
    series,
    part,
    lang,
    translationSlug,
    sourceUrl,
    sourceName,
    autoFetched,
    content,
  };
}

export interface GetPostsOptions {
  category?: string;
  tag?: string;
  status?: PostStatus | "all";
  includeDrafts?: boolean;
  query?: string;
}

export async function getAllPosts(options: GetPostsOptions = {}): Promise<PostMeta[]> {
  const db = await getD1();
  if (db) {
    const status =
      options.status ?? (options.includeDrafts ? "all" : "published");
    return d1GetAllPosts(db, {
      category: options.category,
      tag: options.tag,
      status,
      query: options.query,
    });
  }

  if (!fs.existsSync(POSTS_DIR)) {
    return [];
  }

  const entries = await fsp.readdir(POSTS_DIR, { withFileTypes: true });
  const mdFiles = entries
    .filter((entry) => entry.isFile() && entry.name.endsWith(".md"))
    .map((entry) => path.join(POSTS_DIR, entry.name));

  const posts = await Promise.all(mdFiles.map((file) => parsePostFile(file)));

  const includeDrafts = options.includeDrafts ?? false;
  const q = options.query?.trim().toLowerCase();

  return posts
    .filter((post) => {
      if (options.status && options.status !== "all") {
        if (post.status !== options.status) return false;
      } else if (!includeDrafts && options.status !== "all") {
        if (post.status !== "published") return false;
      }

      if (options.category && options.category !== "all" && post.category !== options.category) {
        return false;
      }

      if (options.tag) {
        const wanted = options.tag.toLowerCase();
        if (!post.tags.some((t) => t.toLowerCase() === wanted)) return false;
      }

      if (q) {
        const haystack = [
          post.title,
          post.excerpt,
          post.category,
          post.tags.join(" "),
          post.content,
        ]
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) return false;
      }

      return true;
    })
    .sort((a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime())
    .map(({ content: _omit, ...meta }) => meta);
}

export async function getPostsBySeries(series: string): Promise<PostMeta[]> {
  const target = series.trim().toLowerCase();
  if (!target) return [];
  const posts = await getAllPosts({ status: "published" });
  return posts
    .filter((p) => p.series?.trim().toLowerCase() === target)
    .sort((a, b) => {
      const diff = (a.part ?? 999) - (b.part ?? 999);
      if (diff !== 0) return diff;
      return new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime();
    });
}

export async function getPostBySlug(slug: string): Promise<Post | null> {
  const validSlug = assertValidSlug(slug, "post slug");
  const db = await getD1();
  if (db) return d1GetPostBySlug(db, validSlug);

  const filePath = path.join(POSTS_DIR, `${validSlug}.md`);
  if (!fs.existsSync(filePath)) {
    return null;
  }
  return parsePostFile(filePath);
}

export async function getTranslationForPost(post: PostMeta): Promise<PostMeta | null> {
  const posts = await getAllPosts({ status: "published" });

  if (post.translationSlug) {
    const forward = posts.find(
      (p) => p.slug === post.translationSlug && p.slug !== post.slug
    );
    if (forward) return forward;
  }

  const reverse = posts.find(
    (p) => p.translationSlug === post.slug && p.slug !== post.slug
  );
  return reverse ?? null;
}

async function resolveUniquePostSlug(baseSlug: string, excludeSlug?: string): Promise<string> {
  let candidate = baseSlug;
  let counter = 2;
  while (true) {
    if (candidate === excludeSlug) return candidate;
    const filePath = path.join(POSTS_DIR, `${candidate}.md`);
    if (!fs.existsSync(filePath)) {
      return candidate;
    }
    candidate = `${baseSlug}-${counter}`;
    counter += 1;
  }
}

export async function savePost(input: PostInput): Promise<Post> {
  const db = await getD1();
  if (db) {
    if (!input.title?.trim()) throw new ValidationError("Post title is required.");
    return d1SavePost(db, input);
  }

  assertWritable();
  await ensureDirs();

  const title = input.title?.trim();
  if (!title) {
    throw new ValidationError("Post title is required.");
  }

  const now = new Date().toISOString();
  const previousSlug = input.previousSlug ? assertValidSlug(input.previousSlug, "previous slug") : undefined;
  const requestedSlug = input.slug?.trim() ? slugify(input.slug.trim()) : slugify(title);

  let targetSlug = requestedSlug;
  let existingCreatedAt: string | undefined;

  if (previousSlug) {
    const prevPath = path.join(POSTS_DIR, `${previousSlug}.md`);
    if (fs.existsSync(prevPath)) {
      const prevPost = await parsePostFile(prevPath);
      existingCreatedAt = prevPost.createdAt;
    }
    if (requestedSlug !== previousSlug) {
      const collisionPath = path.join(POSTS_DIR, `${requestedSlug}.md`);
      if (fs.existsSync(collisionPath)) {
        targetSlug = await resolveUniquePostSlug(requestedSlug, previousSlug);
      }
    }
  } else if (input.slug?.trim()) {
    const existingPath = path.join(POSTS_DIR, `${requestedSlug}.md`);
    if (fs.existsSync(existingPath)) {
      const existing = await parsePostFile(existingPath);
      existingCreatedAt = existing.createdAt;
    }
  } else {
    targetSlug = await resolveUniquePostSlug(requestedSlug);
  }

  const content = input.content ?? "";
  const excerpt = input.excerpt?.trim() || deriveExcerpt(content);

  const parsedPart =
    input.part !== undefined && Number.isFinite(Number(input.part)) && Number(input.part) > 0
      ? Math.floor(Number(input.part))
      : undefined;

  const lang: ContentLang = input.lang === "vi" ? "vi" : "en";
  const translationSlug = input.translationSlug?.trim()
    ? slugify(input.translationSlug.trim())
    : undefined;

  const frontmatter = stripUndefined({
    title,
    excerpt,
    category: input.category?.trim() || "backend",
    tags: normalizeTags(input.tags),
    coverImage: input.coverImage?.trim() || undefined,
    status: normalizeStatus(input.status),
    featured: input.featured ? true : undefined,
    series: input.series?.trim() || undefined,
    part: parsedPart,
    lang,
    translationSlug,
    sourceUrl: input.sourceUrl?.trim() || undefined,
    sourceName: input.sourceName?.trim() || undefined,
    autoFetched: input.autoFetched ? true : undefined,
    createdAt: existingCreatedAt ?? now,
    updatedAt: now,
  });

  const markdownFile = matter.stringify(content.endsWith("\n") ? content : content + "\n", frontmatter);
  const targetPath = path.join(POSTS_DIR, `${targetSlug}.md`);
  await fsp.writeFile(targetPath, markdownFile, "utf8");

  if (previousSlug && previousSlug !== targetSlug) {
    const prevPath = path.join(POSTS_DIR, `${previousSlug}.md`);
    if (fs.existsSync(prevPath)) {
      await fsp.unlink(prevPath);
    }
  }

  const saved = await getPostBySlug(targetSlug);
  if (!saved) {
    throw new Error("Failed to read saved post.");
  }
  return saved;
}

export async function deletePost(slug: string): Promise<void> {
  const db = await getD1();
  if (db) {
    const validSlug = assertValidSlug(slug, "post slug");
    return d1DeletePost(db, validSlug);
  }

  assertWritable();
  const validSlug = assertValidSlug(slug, "post slug");
  const filePath = path.join(POSTS_DIR, `${validSlug}.md`);
  if (!fs.existsSync(filePath)) {
    throw new NotFoundError(`Post "${validSlug}" not found.`);
  }
  await fsp.unlink(filePath);
}

// ============================================================================
// Books & Chapters
// ============================================================================

async function parseChapterFile(bookSlug: string, filePath: string): Promise<BookChapter> {
  const [raw, stat] = await Promise.all([
    fsp.readFile(filePath, "utf8"),
    fsp.stat(filePath),
  ]);
  const parsed = matter(raw);
  const slug = path.basename(filePath, ".md");
  const data = parsed.data as Record<string, unknown>;
  const content = parsed.content.trimStart();

  const title = typeof data.title === "string" && data.title.trim() ? data.title.trim() : slug;
  const excerpt =
    typeof data.excerpt === "string" && data.excerpt.trim()
      ? data.excerpt.trim()
      : deriveExcerpt(content);
  const parsedOrder = typeof data.order === "number" ? data.order : Number(data.order);

  return {
    slug,
    bookSlug,
    title,
    part: typeof data.part === "string" && data.part.trim() ? data.part.trim() : "Chapters",
    order: Number.isFinite(parsedOrder) ? parsedOrder : 999,
    excerpt,
    status: normalizeStatus(data.status),
    createdAt: normalizeDate(data.createdAt, stat.birthtime),
    updatedAt: normalizeDate(data.updatedAt, stat.mtime),
    readingTime: estimateReadingTime(content),
    badges: detectContentBadges(content),
    content,
  };
}

async function readBookDir(bookDirName: string, includeDraftChapters = false): Promise<BookWithChapters | null> {
  const bookDir = path.join(BOOKS_DIR, bookDirName);
  const bookJsonPath = path.join(bookDir, "book.json");
  if (!fs.existsSync(bookJsonPath)) {
    return null;
  }

  const stat = await fsp.stat(bookJsonPath);
  const metaRaw = await readJsonFile<Partial<BookMeta>>(bookJsonPath, {});
  const slug = bookDirName;

  const entries = await fsp.readdir(bookDir, { withFileTypes: true });
  const mdFiles = entries
    .filter((entry) => entry.isFile() && entry.name.endsWith(".md"))
    .map((entry) => path.join(bookDir, entry.name));

  const parsedChapters = await Promise.all(
    mdFiles.map((filePath) => parseChapterFile(slug, filePath))
  );

  const chapters = parsedChapters
    .filter((ch) => includeDraftChapters || ch.status === "published")
    .sort((a, b) => (a.order !== b.order ? a.order - b.order : a.slug.localeCompare(b.slug)))
    .map(({ content: _omit, ...chMeta }) => chMeta);

  const totalReadingTime = chapters.reduce((acc, ch) => acc + ch.readingTime, 0);

  return {
    slug,
    title: metaRaw.title?.trim() || slug,
    subtitle: metaRaw.subtitle?.trim() || "",
    description: metaRaw.description?.trim() || "",
    category: metaRaw.category?.trim() || "system-design",
    tags: normalizeTags(metaRaw.tags),
    coverImage: metaRaw.coverImage?.trim() || undefined,
    accentColor: metaRaw.accentColor?.trim() || "#059669",
    status: normalizeStatus(metaRaw.status),
    createdAt: normalizeDate(metaRaw.createdAt, stat.birthtime),
    updatedAt: normalizeDate(metaRaw.updatedAt, stat.mtime),
    chapters,
    totalReadingTime,
  };
}

export async function getAllBooks(options: {
  category?: string;
  includeDrafts?: boolean;
} = {}): Promise<BookWithChapters[]> {
  const db = await getD1();
  if (db) {
    return d1GetAllBooks(db, {
      category: options.category,
      status: options.includeDrafts ? "all" : "published",
      includeDraftChapters: options.includeDrafts ?? false,
    });
  }

  if (!fs.existsSync(BOOKS_DIR)) {
    return [];
  }

  const entries = await fsp.readdir(BOOKS_DIR, { withFileTypes: true });
  const dirs = entries.filter((entry) => entry.isDirectory()).map((entry) => entry.name);

  const books = (
    await Promise.all(dirs.map((dir) => readBookDir(dir, options.includeDrafts ?? false)))
  ).filter((b): b is BookWithChapters => b !== null);

  return books
    .filter((book) => {
      if (!options.includeDrafts && book.status !== "published") return false;
      if (options.category && options.category !== "all" && book.category !== options.category) {
        return false;
      }
      return true;
    })
    .sort((a, b) => new Date(b.updatedAt).getTime() - new Date(a.updatedAt).getTime());
}

export async function getBookBySlug(
  bookSlug: string,
  includeDraftChapters = true
): Promise<BookWithChapters | null> {
  const validSlug = assertValidSlug(bookSlug, "book slug");
  const db = await getD1();
  if (db) return d1GetBookBySlug(db, validSlug, includeDraftChapters);

  return readBookDir(validSlug, includeDraftChapters);
}

export async function createBook(input: BookInput): Promise<BookWithChapters> {
  const db = await getD1();
  if (db) {
    if (!input.title?.trim()) throw new ValidationError("Book title is required.");
    return d1CreateBook(db, input);
  }

  assertWritable();
  await ensureDirs();

  const title = input.title?.trim();
  if (!title) {
    throw new ValidationError("Book title is required.");
  }

  const baseSlug = slugify(input.slug?.trim() || title);
  let slug = baseSlug;
  let counter = 2;
  while (fs.existsSync(path.join(BOOKS_DIR, slug))) {
    slug = `${baseSlug}-${counter}`;
    counter += 1;
  }

  const now = new Date().toISOString();
  const bookMeta: BookMeta = {
    slug,
    title,
    subtitle: input.subtitle?.trim() || "",
    description: input.description?.trim() || "",
    category: input.category?.trim() || "system-design",
    tags: normalizeTags(input.tags),
    coverImage: input.coverImage?.trim() || undefined,
    accentColor: input.accentColor?.trim() || "#059669",
    status: normalizeStatus(input.status),
    createdAt: now,
    updatedAt: now,
  };

  const bookDir = path.join(BOOKS_DIR, slug);
  await fsp.mkdir(bookDir, { recursive: true });
  await writeJsonFile(path.join(bookDir, "book.json"), stripUndefined(bookMeta as unknown as Record<string, unknown>));

  const created = await readBookDir(slug, true);
  if (!created) throw new Error("Failed to read created book.");
  return created;
}

export async function updateBook(
  bookSlug: string,
  patch: BookUpdateInput
): Promise<BookWithChapters> {
  const db = await getD1();
  if (db) {
    const validSlug = assertValidSlug(bookSlug, "book slug");
    const updated = await d1UpdateBook(db, validSlug, patch);
    if (!updated) throw new NotFoundError(`Book "${validSlug}" not found.`);
    return updated;
  }

  assertWritable();
  const validSlug = assertValidSlug(bookSlug, "book slug");
  const bookDir = path.join(BOOKS_DIR, validSlug);
  const bookJsonPath = path.join(bookDir, "book.json");
  if (!fs.existsSync(bookJsonPath)) {
    throw new NotFoundError(`Book "${validSlug}" not found.`);
  }

  const existing = await readBookDir(validSlug, true);
  if (!existing) {
    throw new NotFoundError(`Book "${validSlug}" not found.`);
  }

  const now = new Date().toISOString();
  const updatedMeta: BookMeta = {
    slug: validSlug,
    title: patch.title !== undefined ? patch.title.trim() || existing.title : existing.title,
    subtitle: patch.subtitle !== undefined ? patch.subtitle.trim() : existing.subtitle,
    description: patch.description !== undefined ? patch.description.trim() : existing.description,
    category: patch.category !== undefined ? patch.category.trim() || existing.category : existing.category,
    tags: patch.tags !== undefined ? normalizeTags(patch.tags) : existing.tags,
    coverImage:
      patch.coverImage !== undefined
        ? patch.coverImage.trim() || undefined
        : existing.coverImage,
    accentColor: patch.accentColor !== undefined ? patch.accentColor.trim() || existing.accentColor : existing.accentColor,
    status: patch.status !== undefined ? normalizeStatus(patch.status) : existing.status,
    createdAt: existing.createdAt,
    updatedAt: now,
  };

  await writeJsonFile(
    bookJsonPath,
    stripUndefined(updatedMeta as unknown as Record<string, unknown>)
  );

  if (Array.isArray(patch.chapterOrder) && patch.chapterOrder.length > 0) {
    for (let idx = 0; idx < patch.chapterOrder.length; idx += 1) {
      const chSlug = assertValidSlug(patch.chapterOrder[idx], "chapter slug");
      const chPath = path.join(bookDir, `${chSlug}.md`);
      if (!fs.existsSync(chPath)) continue;
      const chapter = await parseChapterFile(validSlug, chPath);
      const frontmatter = stripUndefined({
        title: chapter.title,
        part: chapter.part,
        order: idx + 1,
        excerpt: chapter.excerpt,
        status: chapter.status,
        createdAt: chapter.createdAt,
        updatedAt: now,
      });
      const serialized = matter.stringify(
        chapter.content.endsWith("\n") ? chapter.content : chapter.content + "\n",
        frontmatter
      );
      await fsp.writeFile(chPath, serialized, "utf8");
    }
  }

  const refreshed = await readBookDir(validSlug, true);
  if (!refreshed) throw new Error("Failed to reload updated book.");
  return refreshed;
}

export async function deleteBook(bookSlug: string): Promise<void> {
  const db = await getD1();
  if (db) {
    const validSlug = assertValidSlug(bookSlug, "book slug");
    return d1DeleteBook(db, validSlug);
  }

  assertWritable();
  const validSlug = assertValidSlug(bookSlug, "book slug");
  const bookDir = path.join(BOOKS_DIR, validSlug);
  if (!fs.existsSync(bookDir)) {
    throw new NotFoundError(`Book "${validSlug}" not found.`);
  }
  await fsp.rm(bookDir, { recursive: true, force: true });
}

export async function getChapter(
  bookSlug: string,
  chapterSlug: string
): Promise<BookChapter | null> {
  const validBook = assertValidSlug(bookSlug, "book slug");
  const validChapter = assertValidSlug(chapterSlug, "chapter slug");
  const db = await getD1();
  if (db) return d1GetChapter(db, validBook, validChapter);

  const filePath = path.join(BOOKS_DIR, validBook, `${validChapter}.md`);
  if (!fs.existsSync(filePath)) {
    return null;
  }
  return parseChapterFile(validBook, filePath);
}

async function resolveUniqueChapterSlug(
  bookDir: string,
  baseSlug: string,
  excludeSlug?: string
): Promise<string> {
  let candidate = baseSlug;
  let counter = 2;
  while (true) {
    if (candidate === excludeSlug) return candidate;
    if (!fs.existsSync(path.join(bookDir, `${candidate}.md`))) {
      return candidate;
    }
    candidate = `${baseSlug}-${counter}`;
    counter += 1;
  }
}

export async function saveChapter(
  bookSlug: string,
  input: ChapterInput
): Promise<BookChapter> {
  const db = await getD1();
  if (db) {
    const validBook = assertValidSlug(bookSlug, "book slug");
    if (!input.title?.trim()) throw new ValidationError("Chapter title is required.");
    return d1SaveChapter(db, validBook, input);
  }

  assertWritable();
  const validBook = assertValidSlug(bookSlug, "book slug");
  const bookDir = path.join(BOOKS_DIR, validBook);
  const bookJsonPath = path.join(bookDir, "book.json");
  if (!fs.existsSync(bookJsonPath)) {
    throw new NotFoundError(`Book "${validBook}" not found.`);
  }

  const title = input.title?.trim();
  if (!title) {
    throw new ValidationError("Chapter title is required.");
  }

  const book = await readBookDir(validBook, true);
  const nextOrder =
    input.order && Number.isFinite(input.order)
      ? input.order
      : (book?.chapters.reduce((max, c) => Math.max(max, c.order), 0) ?? 0) + 1;

  const previousSlug = input.previousSlug
    ? assertValidSlug(input.previousSlug, "previous chapter slug")
    : undefined;
  const orderPrefix = String(Math.max(1, Math.floor(nextOrder))).padStart(2, "0");
  const requestedSlug = input.slug?.trim()
    ? slugify(input.slug.trim())
    : `${orderPrefix}-${slugify(title)}`;

  let targetSlug = requestedSlug;
  let existingCreatedAt: string | undefined;

  if (previousSlug) {
    const prevPath = path.join(bookDir, `${previousSlug}.md`);
    if (fs.existsSync(prevPath)) {
      const prevChapter = await parseChapterFile(validBook, prevPath);
      existingCreatedAt = prevChapter.createdAt;
    }
    if (requestedSlug !== previousSlug) {
      targetSlug = await resolveUniqueChapterSlug(bookDir, requestedSlug, previousSlug);
    }
  } else if (input.slug?.trim()) {
    const existingPath = path.join(bookDir, `${requestedSlug}.md`);
    if (fs.existsSync(existingPath)) {
      const existing = await parseChapterFile(validBook, existingPath);
      existingCreatedAt = existing.createdAt;
    }
  } else {
    targetSlug = await resolveUniqueChapterSlug(bookDir, requestedSlug);
  }

  const now = new Date().toISOString();
  const content = input.content ?? "";
  const excerpt = input.excerpt?.trim() || deriveExcerpt(content);

  const frontmatter = stripUndefined({
    title,
    part: input.part?.trim() || "Chapters",
    order: nextOrder,
    excerpt,
    status: normalizeStatus(input.status),
    createdAt: existingCreatedAt ?? now,
    updatedAt: now,
  });

  const serialized = matter.stringify(
    content.endsWith("\n") ? content : content + "\n",
    frontmatter
  );
  await fsp.writeFile(path.join(bookDir, `${targetSlug}.md`), serialized, "utf8");

  if (previousSlug && previousSlug !== targetSlug) {
    const prevPath = path.join(bookDir, `${previousSlug}.md`);
    if (fs.existsSync(prevPath)) {
      await fsp.unlink(prevPath);
    }
  }

  await updateBook(validBook, {});

  const saved = await getChapter(validBook, targetSlug);
  if (!saved) throw new Error("Failed to read saved chapter.");
  return saved;
}

export async function deleteChapter(bookSlug: string, chapterSlug: string): Promise<void> {
  const db = await getD1();
  if (db) {
    const validBook = assertValidSlug(bookSlug, "book slug");
    const validChapter = assertValidSlug(chapterSlug, "chapter slug");
    return d1DeleteChapter(db, validBook, validChapter);
  }

  assertWritable();
  const validBook = assertValidSlug(bookSlug, "book slug");
  const validChapter = assertValidSlug(chapterSlug, "chapter slug");
  const filePath = path.join(BOOKS_DIR, validBook, `${validChapter}.md`);
  if (!fs.existsSync(filePath)) {
    throw new NotFoundError(`Chapter "${validChapter}" not found.`);
  }
  await fsp.unlink(filePath);
}

// ============================================================================
// Media & Document Library
// ============================================================================

const IMAGE_EXTS = new Set([".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg", ".avif"]);
const VIDEO_EXTS = new Set([".mp4", ".webm", ".mov", ".ogg", ".m4v"]);
const DOC_EXTS = new Set([".pdf"]);

export function getMediaTypeFromExt(ext: string): MediaType | null {
  const lower = ext.toLowerCase();
  if (IMAGE_EXTS.has(lower)) return "image";
  if (VIDEO_EXTS.has(lower)) return "video";
  if (DOC_EXTS.has(lower)) return "pdf";
  return null;
}

export function getMimeType(ext: string): string {
  switch (ext.toLowerCase()) {
    case ".png":
      return "image/png";
    case ".jpg":
    case ".jpeg":
      return "image/jpeg";
    case ".gif":
      return "image/gif";
    case ".webp":
      return "image/webp";
    case ".svg":
      return "image/svg+xml";
    case ".avif":
      return "image/avif";
    case ".mp4":
    case ".m4v":
      return "video/mp4";
    case ".webm":
      return "video/webm";
    case ".mov":
      return "video/quicktime";
    case ".ogg":
      return "video/ogg";
    case ".pdf":
      return "application/pdf";
    default:
      return "application/octet-stream";
  }
}

export function resolveSafeMediaPath(segments: string[]): string | null {
  if (!segments || segments.length === 0) return null;
  if (segments.some((seg) => !seg || seg === "." || seg === ".." || seg.includes("\0"))) {
    return null;
  }
  const mediaRoot = path.resolve(MEDIA_DIR);
  const candidate = path.resolve(mediaRoot, ...segments);
  if (!candidate.startsWith(mediaRoot + path.sep)) {
    return null;
  }
  return candidate;
}

function buildMarkdownSnippet(type: MediaType, title: string, url: string): string {
  const safeLabel = title.replace(/[\[\]]/g, "");
  if (type === "video") {
    return `![${safeLabel}](${url})`;
  }
  if (type === "pdf") {
    return `![${safeLabel}](${url})`;
  }
  return `![${safeLabel}](${url})`;
}

async function readLibraryMeta(): Promise<LibraryDocumentMeta[]> {
  if (!fs.existsSync(LIBRARY_META_FILE)) return [];
  return readJsonFile<LibraryDocumentMeta[]>(LIBRARY_META_FILE, []);
}

export async function listMedia(filterType?: MediaType | "all"): Promise<MediaItem[]> {
  const db = await getD1();
  if (db) return d1ListMedia(db, filterType);

  const metaList = await readLibraryMeta();
  const metaMap = new Map(metaList.map((m) => [m.relPath, m]));

  const folders: Array<{ dir: string; prefix: string; type: MediaType }> = [
    { dir: IMAGES_DIR, prefix: "images", type: "image" },
    { dir: VIDEOS_DIR, prefix: "videos", type: "video" },
    { dir: DOCUMENTS_DIR, prefix: "documents", type: "pdf" },
  ];

  const items: MediaItem[] = [];

  for (const folder of folders) {
    if (filterType && filterType !== "all" && folder.type !== filterType) {
      continue;
    }
    if (!fs.existsSync(/*turbopackIgnore: true*/ folder.dir)) continue;

    const entries = await fsp.readdir(/*turbopackIgnore: true*/ folder.dir, { withFileTypes: true });
    for (const entry of entries) {
      if (!entry.isFile() || entry.name.startsWith(".")) continue;
      const ext = path.extname(entry.name);
      const detectedType = getMediaTypeFromExt(ext);
      if (!detectedType) continue;

      const fullPath = path.join(/*turbopackIgnore: true*/ folder.dir, entry.name);
      const stat = await fsp.stat(/*turbopackIgnore: true*/ fullPath);
      const relPath = `${folder.prefix}/${entry.name}`;
      const url = `/api/media/${relPath}`;
      const docMeta = metaMap.get(relPath);
      const displayTitle = docMeta?.title || entry.name.replace(/\.[^.]+$/, "");

      items.push({
        filename: entry.name,
        relPath,
        url,
        type: detectedType,
        size: stat.size,
        createdAt: docMeta?.uploadedAt || stat.birthtime.toISOString(),
        title: docMeta?.title || displayTitle,
        category: docMeta?.category,
        description: docMeta?.description,
        markdownSnippet: buildMarkdownSnippet(detectedType, displayTitle, url),
      });
    }
  }

  return items.sort(
    (a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime()
  );
}

export async function saveUploadedFile(
  file: File,
  metadata?: { title?: string; category?: string; description?: string }
): Promise<MediaItem> {
  if (isCloudflareRuntime()) {
    throw new ReadOnlyModeError(
      "File uploads require R2 object storage. On the Cloudflare Free plan (no R2), add PDFs/images to public/media/ and redeploy."
    );
  }
  assertWritable();
  await ensureDirs();

  const originalName = file.name || "upload";
  const ext = path.extname(originalName).toLowerCase();
  const mediaType = getMediaTypeFromExt(ext);
  if (!mediaType) {
    throw new ValidationError(
      `Unsupported file extension "${ext || "unknown"}". Allowed: images (png, jpg, jpeg, gif, webp, svg), videos (mp4, webm, mov, ogg), and documents (pdf).`
    );
  }

  const maxBytes = mediaType === "image" ? 25 * 1024 * 1024 : 200 * 1024 * 1024;
  if (file.size > maxBytes) {
    const maxMb = Math.round(maxBytes / (1024 * 1024));
    throw new ValidationError(`File exceeds ${maxMb}MB upload limit.`);
  }

  const baseName = slugify(path.basename(originalName, ext));
  const stamp = Date.now().toString(36);
  const safeFilename = `${baseName}-${stamp}${ext}`;

  const subdir =
    mediaType === "image"
      ? "images"
      : mediaType === "video"
        ? "videos"
        : "documents";

  const targetDir = path.join(MEDIA_DIR, subdir);
  await fsp.mkdir(targetDir, { recursive: true });

  const targetPath = path.join(targetDir, safeFilename);
  const buffer = Buffer.from(await file.arrayBuffer());
  await fsp.writeFile(targetPath, buffer);

  const relPath = `${subdir}/${safeFilename}`;
  const url = `/api/media/${relPath}`;
  const title = metadata?.title?.trim() || path.basename(originalName, ext);
  const now = new Date().toISOString();

  if (mediaType === "pdf" || metadata?.title || metadata?.category || metadata?.description) {
    const existingMeta = await readLibraryMeta();
    const record: LibraryDocumentMeta = {
      relPath,
      title,
      category: metadata?.category?.trim() || "system-design",
      description: metadata?.description?.trim() || undefined,
      uploadedAt: now,
    };
    await writeJsonFile(LIBRARY_META_FILE, [record, ...existingMeta]);
  }

  return {
    filename: safeFilename,
    relPath,
    url,
    type: mediaType,
    size: file.size,
    createdAt: now,
    title,
    category: metadata?.category?.trim() || undefined,
    description: metadata?.description?.trim() || undefined,
    markdownSnippet: buildMarkdownSnippet(mediaType, title, url),
  };
}

export async function updateMediaMeta(
  segments: string[],
  patch: { title?: string; category?: string; description?: string }
): Promise<MediaItem> {
  const relPath = segments
    .filter((s) => s && !s.includes("..") && !s.includes("\\"))
    .join("/");
  if (!relPath) {
    throw new ValidationError("Invalid media path.");
  }

  const db = await getD1();
  if (db) {
    const updated = await d1UpdateMediaMeta(db, relPath, patch);
    if (!updated) throw new NotFoundError("Media file not found.");
    return updated;
  }

  assertWritable();
  const resolved = resolveSafeMediaPath(segments);
  if (!resolved || !fs.existsSync(/*turbopackIgnore: true*/ resolved)) {
    throw new NotFoundError("Media file not found.");
  }
  const stat = await fsp.stat(/*turbopackIgnore: true*/ resolved);
  const filename = path.basename(resolved);
  const ext = path.extname(filename);
  const detectedType = getMediaTypeFromExt(ext) ?? "pdf";

  const metaList = await readLibraryMeta();
  const existingIdx = metaList.findIndex((item) => item.relPath === relPath);
  const prev = existingIdx >= 0 ? metaList[existingIdx] : undefined;

  const nextTitle =
    patch.title !== undefined
      ? patch.title.trim() || filename.replace(/\.[^.]+$/, "")
      : prev?.title || filename.replace(/\.[^.]+$/, "");
  const nextCategory =
    patch.category !== undefined
      ? patch.category.trim() || "system-design"
      : prev?.category || "system-design";
  const nextDescription =
    patch.description !== undefined
      ? patch.description.trim() || undefined
      : prev?.description;

  const record: LibraryDocumentMeta = {
    relPath,
    title: nextTitle,
    category: nextCategory,
    description: nextDescription,
    uploadedAt: prev?.uploadedAt || stat.birthtime.toISOString(),
  };

  const nextList = [...metaList];
  if (existingIdx >= 0) {
    nextList[existingIdx] = record;
  } else {
    nextList.unshift(record);
  }
  await writeJsonFile(LIBRARY_META_FILE, nextList);

  const url = `/api/media/${relPath}`;
  return {
    filename,
    relPath,
    url,
    type: detectedType,
    size: stat.size,
    createdAt: record.uploadedAt,
    title: record.title,
    category: record.category,
    description: record.description,
    markdownSnippet: buildMarkdownSnippet(detectedType, record.title, url),
  };
}

export async function deleteMediaFile(segments: string[]): Promise<void> {
  assertWritable();
  const resolved = resolveSafeMediaPath(segments);
  if (!resolved || !fs.existsSync(/*turbopackIgnore: true*/ resolved)) {
    throw new NotFoundError("Media file not found.");
  }
  const stat = await fsp.stat(/*turbopackIgnore: true*/ resolved);
  if (!stat.isFile()) {
    throw new ValidationError("Target is not a file.");
  }

  await fsp.unlink(resolved);

  const relPath = segments.join("/");
  if (fs.existsSync(LIBRARY_META_FILE)) {
    const metaList = await readLibraryMeta();
    const nextMeta = metaList.filter((item) => item.relPath !== relPath);
    if (nextMeta.length !== metaList.length) {
      await writeJsonFile(LIBRARY_META_FILE, nextMeta);
    }
  }
}

// ============================================================================
// Global Search
// ============================================================================

export async function searchAllContent(query: string): Promise<SearchResult[]> {
  const db = await getD1();
  if (db) return d1SearchAllContent(db, query);

  const q = query.trim().toLowerCase();
  if (!q) return [];

  const [categories, posts, books] = await Promise.all([
    getCategories(),
    getAllPosts({ includeDrafts: true }),
    getAllBooks({ includeDrafts: true }),
  ]);

  const results: SearchResult[] = [];

  for (const cat of categories) {
    if (
      cat.name.toLowerCase().includes(q) ||
      cat.slug.toLowerCase().includes(q) ||
      cat.description.toLowerCase().includes(q)
    ) {
      results.push({
        id: `cat:${cat.slug}`,
        type: "category",
        title: cat.name,
        subtitle: "Topic Category",
        url: `/categories/${cat.slug}`,
        category: cat.slug,
        excerpt: cat.description,
      });
    }
  }

  for (const post of posts) {
    const matchText = [post.title, post.excerpt, post.category, post.tags.join(" ")]
      .join(" ")
      .toLowerCase();
    let contentMatch = false;
    if (!matchText.includes(q)) {
      const fullPost = await getPostBySlug(post.slug);
      contentMatch = Boolean(fullPost?.content.toLowerCase().includes(q));
    }

    if (matchText.includes(q) || contentMatch) {
      results.push({
        id: `post:${post.slug}`,
        type: "post",
        title: post.title,
        subtitle: `${post.category} · ${post.readingTime} min read`,
        url: `/posts/${post.slug}`,
        category: post.category,
        badge: post.status === "draft" ? "Draft" : "Article",
        excerpt: post.excerpt,
      });
    }
  }

  for (const book of books) {
    const bookText = [book.title, book.subtitle, book.description, book.category, book.tags.join(" ")]
      .join(" ")
      .toLowerCase();

    if (bookText.includes(q)) {
      results.push({
        id: `book:${book.slug}`,
        type: "book",
        title: book.title,
        subtitle: `Book · ${book.chapters.length} chapters`,
        url: `/books/${book.slug}`,
        category: book.category,
        badge: "Book",
        excerpt: book.subtitle || book.description,
      });
    }

    for (const ch of book.chapters) {
      const chText = [ch.title, ch.part, ch.excerpt].join(" ").toLowerCase();
      let chContentMatch = false;
      if (!chText.includes(q)) {
        const fullCh = await getChapter(book.slug, ch.slug);
        chContentMatch = Boolean(fullCh?.content.toLowerCase().includes(q));
      }

      if (chText.includes(q) || chContentMatch) {
        results.push({
          id: `chapter:${book.slug}/${ch.slug}`,
          type: "chapter",
          title: ch.title,
          subtitle: `${book.title} · ${ch.part}`,
          url: `/books/${book.slug}/${ch.slug}`,
          category: book.category,
          badge: `Ch. ${ch.order}`,
          excerpt: ch.excerpt,
        });
      }
    }
  }

  return results.slice(0, 25);
}
