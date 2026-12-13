#!/usr/bin/env node
/**
 * Generates idempotent SQL seed statements (migrations/0002_seed.sql)
 * from the local content/ directory for Cloudflare D1.
 */
import fs from "node:fs";
import path from "node:path";
import matter from "gray-matter";

const ROOT = process.cwd();
const CONTENT_DIR = path.join(ROOT, "content");
const OUT_FILE = path.join(ROOT, "migrations", "0002_seed.sql");

function sqlStr(val) {
  if (val === null || val === undefined) return "NULL";
  return `'${String(val).replace(/'/g, "''")}'`;
}

function estimateReadingTime(content) {
  const words = content.trim().split(/\s+/).filter(Boolean).length;
  return Math.max(1, Math.ceil(words / 220));
}

function detectBadges(content) {
  const badges = [];
  if (/```mermaid\b/i.test(content)) badges.push("Diagram");
  if (/<video\b|youtube\.com|youtu\.be|vimeo\.com/i.test(content)) badges.push("Video");
  if (/\$\$[\s\S]+?\$\$|\\\[[\s\S]+?\\\]/.test(content)) badges.push("Math");
  if (/```[a-z0-9_-]*\n/i.test(content)) badges.push("Code");
  if (/\.pdf\b/i.test(content)) badges.push("PDF");
  return badges;
}

function deriveExcerpt(content) {
  const plain = content
    .replace(/```[\s\S]*?```/g, " ")
    .replace(/!\[[^\]]*\]\([^)]*\)/g, " ")
    .replace(/\[([^\]]+)\]\([^)]*\)/g, "$1")
    .replace(/[#>*_`~|-]+/g, " ")
    .replace(/\s+/g, " ")
    .trim();
  return plain.length > 180 ? `${plain.slice(0, 177).trim()}…` : plain;
}

const lines = ["-- Auto-generated Folio D1 Seed (idempotent)", ""];

// 1. Categories
const categoriesFile = path.join(CONTENT_DIR, "categories.json");
if (fs.existsSync(categoriesFile)) {
  const categories = JSON.parse(fs.readFileSync(categoriesFile, "utf8"));
  categories.forEach((cat, idx) => {
    lines.push(
      `INSERT OR IGNORE INTO categories (slug, name, description, color, icon, sort_order) VALUES (${sqlStr(
        cat.slug
      )}, ${sqlStr(cat.name)}, ${sqlStr(cat.description || "")}, ${sqlStr(
        cat.color || "#6366f1"
      )}, ${sqlStr(cat.icon || "folder")}, ${idx});`
    );
  });
  lines.push("");
}

// 2. Posts
const postsDir = path.join(CONTENT_DIR, "posts");
let postCount = 0;
if (fs.existsSync(postsDir)) {
  const files = fs
    .readdirSync(postsDir)
    .filter((f) => f.endsWith(".md"))
    .sort();
  for (const file of files) {
    const full = path.join(postsDir, file);
    const raw = fs.readFileSync(full, "utf8");
    const stat = fs.statSync(full);
    const parsed = matter(raw);
    const d = parsed.data || {};
    const content = parsed.content.trimStart();
    const slug = path.basename(file, ".md");
    const title = typeof d.title === "string" && d.title.trim() ? d.title.trim() : slug;
    const excerpt =
      typeof d.excerpt === "string" && d.excerpt.trim()
        ? d.excerpt.trim()
        : deriveExcerpt(content);
    const tags = Array.isArray(d.tags) ? d.tags.map((t) => String(t).trim()).filter(Boolean) : [];
    const createdAt = d.createdAt
      ? new Date(d.createdAt).toISOString()
      : stat.birthtime.toISOString();
    const updatedAt = d.updatedAt
      ? new Date(d.updatedAt).toISOString()
      : stat.mtime.toISOString();
    const partNum = Number(d.part);
    const part = Number.isFinite(partNum) && partNum > 0 ? Math.floor(partNum) : null;
    const lang = d.lang === "vi" ? "vi" : "en";

    lines.push(
      `INSERT OR IGNORE INTO posts (slug, title, excerpt, category, tags_json, cover_image, status, created_at, updated_at, reading_time, badges_json, featured, series, part, lang, translation_slug, source_url, source_name, auto_fetched, content) VALUES (${sqlStr(
        slug
      )}, ${sqlStr(title)}, ${sqlStr(excerpt)}, ${sqlStr(d.category || "backend")}, ${sqlStr(
        JSON.stringify(tags)
      )}, ${sqlStr(d.coverImage || null)}, ${sqlStr(
        d.status === "draft" ? "draft" : "published"
      )}, ${sqlStr(createdAt)}, ${sqlStr(updatedAt)}, ${estimateReadingTime(
        content
      )}, ${sqlStr(JSON.stringify(detectBadges(content)))}, ${d.featured ? 1 : 0}, ${sqlStr(
        d.series || null
      )}, ${part === null ? "NULL" : part}, ${sqlStr(lang)}, ${sqlStr(
        d.translationSlug || null
      )}, ${sqlStr(d.sourceUrl || null)}, ${sqlStr(d.sourceName || null)}, ${
        d.autoFetched ? 1 : 0
      }, ${sqlStr(content)});`
    );
    postCount += 1;
  }
  lines.push("");
}

// 3. Books & Chapters
const booksDir = path.join(CONTENT_DIR, "books");
let bookCount = 0;
let chapterCount = 0;
if (fs.existsSync(booksDir)) {
  const dirs = fs.readdirSync(booksDir, { withFileTypes: true }).filter((e) => e.isDirectory());
  for (const dir of dirs) {
    const bDir = path.join(booksDir, dir.name);
    const bJson = path.join(bDir, "book.json");
    if (!fs.existsSync(bJson)) continue;
    const meta = JSON.parse(fs.readFileSync(bJson, "utf8"));
    const stat = fs.statSync(bJson);
    const createdAt = meta.createdAt
      ? new Date(meta.createdAt).toISOString()
      : stat.birthtime.toISOString();
    const updatedAt = meta.updatedAt
      ? new Date(meta.updatedAt).toISOString()
      : stat.mtime.toISOString();

    lines.push(
      `INSERT OR IGNORE INTO books (slug, title, subtitle, description, category, tags_json, cover_image, accent_color, status, created_at, updated_at, chapter_order_json) VALUES (${sqlStr(
        dir.name
      )}, ${sqlStr(meta.title || dir.name)}, ${sqlStr(meta.subtitle || "")}, ${sqlStr(
        meta.description || ""
      )}, ${sqlStr(meta.category || "system-design")}, ${sqlStr(
        JSON.stringify(meta.tags || [])
      )}, ${sqlStr(meta.coverImage || null)}, ${sqlStr(
        meta.accentColor || "#c85a32"
      )}, ${sqlStr(meta.status === "draft" ? "draft" : "published")}, ${sqlStr(
        createdAt
      )}, ${sqlStr(updatedAt)}, ${sqlStr(JSON.stringify(meta.chapterOrder || []))});`
    );
    bookCount += 1;

    const chFiles = fs
      .readdirSync(bDir)
      .filter((f) => f.endsWith(".md"))
      .sort();
    for (const cf of chFiles) {
      const cFull = path.join(bDir, cf);
      const cRaw = fs.readFileSync(cFull, "utf8");
      const cStat = fs.statSync(cFull);
      const parsed = matter(cRaw);
      const d = parsed.data || {};
      const content = parsed.content.trimStart();
      const chSlug = path.basename(cf, ".md");
      const cCreated = d.createdAt
        ? new Date(d.createdAt).toISOString()
        : cStat.birthtime.toISOString();
      const cUpdated = d.updatedAt
        ? new Date(d.updatedAt).toISOString()
        : cStat.mtime.toISOString();
      const orderNum = Number(d.order);

      lines.push(
        `INSERT OR IGNORE INTO book_chapters (book_slug, slug, title, part, chapter_order, excerpt, status, created_at, updated_at, reading_time, badges_json, content) VALUES (${sqlStr(
          dir.name
        )}, ${sqlStr(chSlug)}, ${sqlStr(d.title || chSlug)}, ${sqlStr(
          d.part || "Chapters"
        )}, ${Number.isFinite(orderNum) ? orderNum : 1}, ${sqlStr(
          d.excerpt || deriveExcerpt(content)
        )}, ${sqlStr(d.status === "draft" ? "draft" : "published")}, ${sqlStr(
          cCreated
        )}, ${sqlStr(cUpdated)}, ${estimateReadingTime(content)}, ${sqlStr(
          JSON.stringify(detectBadges(content))
        )}, ${sqlStr(content)});`
      );
      chapterCount += 1;
    }
  }
  lines.push("");
}

// 4. Media items
const mediaDir = path.join(CONTENT_DIR, "media");
const libMetaPath = path.join(mediaDir, "library.json");
const libMeta = fs.existsSync(libMetaPath) ? JSON.parse(fs.readFileSync(libMetaPath, "utf8")) : [];
const libMap = new Map(libMeta.map((m) => [m.relPath, m]));

const mediaFolders = [
  { sub: "images", type: "image" },
  { sub: "videos", type: "video" },
  { sub: "documents", type: "pdf" },
];
let mediaCount = 0;
for (const folder of mediaFolders) {
  const dir = path.join(mediaDir, folder.sub);
  if (!fs.existsSync(dir)) continue;
  for (const name of fs.readdirSync(dir)) {
    if (name.startsWith(".")) continue;
    const full = path.join(dir, name);
    const stat = fs.statSync(full);
    if (!stat.isFile()) continue;
    const relPath = `${folder.sub}/${name}`;
    const url = `/media/${relPath}`;
    const meta = libMap.get(relPath);
    lines.push(
      `INSERT OR IGNORE INTO media_items (rel_path, filename, url, type, size, created_at, title, category, description) VALUES (${sqlStr(
        relPath
      )}, ${sqlStr(name)}, ${sqlStr(url)}, ${sqlStr(folder.type)}, ${stat.size}, ${sqlStr(
        meta?.uploadedAt || stat.birthtime.toISOString()
      )}, ${sqlStr(meta?.title || name.replace(/\.[^.]+$/, ""))}, ${sqlStr(
        meta?.category || null
      )}, ${sqlStr(meta?.description || null)});`
    );
    mediaCount += 1;
  }
}
lines.push("");

// 5. Radar state
const radarFile = path.join(CONTENT_DIR, "radar.json");
if (fs.existsSync(radarFile)) {
  const raw = fs.readFileSync(radarFile, "utf8");
  lines.push(
    `INSERT OR IGNORE INTO radar_state (id, config_json, updated_at) VALUES ('default', ${sqlStr(
      raw
    )}, ${sqlStr(new Date().toISOString())});`
  );
}

// 6. Interview Prep questions -> separate seed file (0004) so the content
//    seed (0002) stays untouched once applied.
const interviewDir = path.join(CONTENT_DIR, "interview");
const INTERVIEW_OUT_FILE = path.join(ROOT, "migrations", "0004_interview_seed.sql");
let interviewCount = 0;
if (fs.existsSync(interviewDir)) {
  const iLines = ["-- Auto-generated Interview Prep seed (idempotent)", ""];
  const files = fs.readdirSync(interviewDir).filter((f) => f.endsWith(".md")).sort();
  for (const file of files) {
    const full = path.join(interviewDir, file);
    const parsed = matter(fs.readFileSync(full, "utf8"));
    const stat = fs.statSync(full);
    const d = parsed.data || {};
    // Unreviewed Interview Radar drafts are never seeded into D1.
    if (d.status === "draft") continue;
    const slug = path.basename(file, ".md");
    const topic = d.topic || "core-java";
    const kind = d.kind || (topic === "coding" ? "coding" : "concept");
    const tags = Array.isArray(d.tags) ? d.tags.map((t) => String(t).trim()).filter(Boolean) : [];
    const order = Number.isFinite(Number(d.order)) ? Number(d.order) : 0;
    const createdAt = d.createdAt ? new Date(d.createdAt).toISOString() : stat.mtime.toISOString();
    const updatedAt = d.updatedAt ? new Date(d.updatedAt).toISOString() : createdAt;
    iLines.push(
      `INSERT OR IGNORE INTO interview_questions (slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at, content) VALUES (${sqlStr(
        slug
      )}, ${sqlStr(d.title || slug)}, ${sqlStr(topic)}, ${sqlStr(kind)}, ${sqlStr(
        d.difficulty || "medium"
      )}, ${sqlStr(JSON.stringify(tags))}, ${sqlStr(String(d.spokenAnswer || "").trim())}, ${sqlStr(
        d.leetcodeUrl || null
      )}, ${sqlStr(d.complexity || null)}, ${order}, ${sqlStr(createdAt)}, ${sqlStr(
        updatedAt
      )}, ${sqlStr(parsed.content.trimStart())});`
    );
    interviewCount += 1;
  }
  fs.writeFileSync(INTERVIEW_OUT_FILE, iLines.join("\n") + "\n", "utf8");
  console.log(`Generated ${INTERVIEW_OUT_FILE}: ${interviewCount} interview questions.`);
}

fs.mkdirSync(path.dirname(OUT_FILE), { recursive: true });
fs.writeFileSync(OUT_FILE, lines.join("\n") + "\n", "utf8");
console.log(
  `Generated ${OUT_FILE}: ${postCount} posts, ${bookCount} books, ${chapterCount} chapters, ${mediaCount} media items.`
);
