#!/usr/bin/env node
/**
 * Generates UPDATE statements that push edited Markdown content into an
 * existing Cloudflare D1 database (posts, book chapters, interview questions).
 *
 * Usage: node scripts/generate-d1-content-update.mjs <out.sql> <file.md>...
 * Then:  npx wrangler d1 execute folio-blog-db --remote --file=<out.sql>
 */
import fs from "node:fs";
import path from "node:path";
import matter from "gray-matter";

const [outFile, ...inputs] = process.argv.slice(2);
if (!outFile || inputs.length === 0) {
  console.error("Usage: node scripts/generate-d1-content-update.mjs <out.sql> <file.md>...");
  process.exit(1);
}

const sqlStr = (v) => (v === null || v === undefined ? "NULL" : `'${String(v).replace(/'/g, "''")}'`);
const readingTime = (c) => Math.max(1, Math.ceil(c.trim().split(/\s+/).filter(Boolean).length / 220));
function badges(c) {
  const b = [];
  if (/```mermaid\b/i.test(c)) b.push("Diagram");
  if (/<video\b|youtube\.com|youtu\.be|vimeo\.com/i.test(c)) b.push("Video");
  if (/\$\$[\s\S]+?\$\$|\\\[[\s\S]+?\\\]/.test(c)) b.push("Math");
  if (/```[a-z0-9_-]*\n/i.test(c)) b.push("Code");
  if (/\.pdf\b/i.test(c)) b.push("PDF");
  return JSON.stringify(b);
}

const out = ["-- Auto-generated D1 content update", ""];
for (const file of inputs) {
  const parsed = matter(fs.readFileSync(file, "utf8"));
  const d = parsed.data || {};
  const content = parsed.content.trimStart();
  const slug = path.basename(file, ".md");
  const parts = file.split(path.sep);
  if (parts.includes("posts")) {
    out.push(
      `UPDATE posts SET title = ${sqlStr(d.title || slug)}, excerpt = ${sqlStr(d.excerpt || "")}, ` +
        `reading_time = ${readingTime(content)}, badges_json = ${sqlStr(badges(content))}, ` +
        `content = ${sqlStr(content)} WHERE slug = ${sqlStr(slug)};`
    );
  } else if (parts.includes("interview")) {
    out.push(
      `UPDATE interview_questions SET title = ${sqlStr(d.title || slug)}, ` +
        `spoken_answer = ${sqlStr(String(d.spokenAnswer || "").trim())}, ` +
        `content = ${sqlStr(content)} WHERE slug = ${sqlStr(slug)};`
    );
  } else if (parts.includes("books")) {
    const book = parts[parts.indexOf("books") + 1];
    out.push(
      `UPDATE book_chapters SET title = ${sqlStr(d.title || slug)}, ` +
        `reading_time = ${readingTime(content)}, badges_json = ${sqlStr(badges(content))}, ` +
        `content = ${sqlStr(content)} WHERE book_slug = ${sqlStr(book)} AND slug = ${sqlStr(slug)};`
    );
  } else {
    console.error(`Skipping ${file}: not a post, chapter or interview file`);
  }
}
fs.mkdirSync(path.dirname(outFile), { recursive: true });
fs.writeFileSync(outFile, out.join("\n") + "\n", "utf8");
console.log(`Wrote ${out.length - 2} UPDATE statements to ${outFile}`);
