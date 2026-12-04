import GithubSlugger from "github-slugger";
import type { ContentBadge, PostMeta, TocHeading } from "./types";

/**
 * Normalizes English & Vietnamese text into URL-safe lowercase slugs.
 */
export function slugify(input: string): string {
  const normalized = input
    .replace(/[đĐ]/g, "d")
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, "")
    .replace(/[\s_-]+/g, "-")
    .replace(/^-+|-+$/g, "");

  return normalized || "untitled";
}

/**
 * Estimates reading time in minutes (~220 words/min, counting code slightly slower).
 */
export function estimateReadingTime(markdown: string): number {
  const text = markdown.replace(/```[\s\S]*?```/g, (block) => {
    const words = block.trim().split(/\s+/).length;
    return " word ".repeat(Math.ceil(words * 0.6));
  });
  const words = text
    .replace(/[#>*_`~\[\]()!]/g, " ")
    .trim()
    .split(/\s+/)
    .filter(Boolean).length;

  return Math.max(1, Math.ceil(words / 220));
}

function stripMarkdownFormatting(heading: string): string {
  return heading
    .replace(/!\[([^\]]*)\]\([^)]*\)/g, "$1")
    .replace(/\[([^\]]+)\]\([^)]*\)/g, "$1")
    .replace(/`([^`]+)`/g, "$1")
    .replace(/\*\*([^*]+)\*\*/g, "$1")
    .replace(/__([^_]+)__/g, "$1")
    .replace(/\*([^*]+)\*/g, "$1")
    .replace(/_([^_]+)_/g, "$1")
    .replace(/~~([^~]+)~~/g, "$1")
    .replace(/<[^>]+>/g, "")
    .trim();
}

/**
 * Extracts H2-H4 headings from Markdown while skipping fenced code blocks,
 * producing heading IDs identical to rehype-slug (github-slugger).
 */
export function extractHeadings(markdown: string): TocHeading[] {
  const lines = markdown.split(/\r?\n/);
  const headings: TocHeading[] = [];
  const slugger = new GithubSlugger();
  let inFence = false;
  let fenceChar = "";

  for (const line of lines) {
    const fenceMatch = line.match(/^\s*(`{3,}|~{3,})/);
    if (fenceMatch) {
      const marker = fenceMatch[1][0];
      if (!inFence) {
        inFence = true;
        fenceChar = marker;
      } else if (marker === fenceChar) {
        inFence = false;
        fenceChar = "";
      }
      continue;
    }

    if (inFence) continue;

    const match = line.match(/^(#{2,4})\s+(.+?)\s*#*$/);
    if (!match) continue;

    const level = match[1].length;
    const text = stripMarkdownFormatting(match[2]);
    if (!text) continue;

    headings.push({
      id: slugger.slug(text),
      text,
      level,
    });
  }

  return headings;
}

/**
 * Detects rich media and technical blocks inside Markdown for feed micro-badges.
 */
export function detectContentBadges(markdown: string): ContentBadge[] {
  const badges: ContentBadge[] = [];

  if (/```\s*mermaid\b/i.test(markdown)) {
    badges.push("Diagram");
  }

  if (
    /!\[[^\]]*\]\([^)]+\.(mp4|webm|mov|ogg)(\?[^)]*)?\)/i.test(markdown) ||
    /(youtube\.com\/watch|youtu\.be\/|vimeo\.com\/\d+)/i.test(markdown)
  ) {
    badges.push("Video");
  }

  if (/\$\$[\s\S]+?\$\$|\$[^\s$][^$\n]*?\$/.test(markdown)) {
    badges.push("Math");
  }

  if (/!\[[^\]]*\]\([^)]+\.pdf(\?[^)]*)?\)/i.test(markdown)) {
    badges.push("PDF");
  }

  const hasNonMermaidCode = /```\s*(?!mermaid\b)[a-zA-Z0-9_+-]+/.test(markdown);
  if (hasNonMermaidCode) {
    badges.push("Code");
  }

  return badges;
}

/**
 * Produces a concise plain-text excerpt when none is explicitly set.
 */
export function deriveExcerpt(markdown: string, maxLength = 160): string {
  const cleaned = markdown
    .replace(/```[\s\S]*?```/g, " ")
    .replace(/!\[[^\]]*\]\([^)]*\)/g, " ")
    .replace(/\[([^\]]+)\]\([^)]*\)/g, "$1")
    .replace(/^#{1,6}\s+/gm, "")
    .replace(/^>\s*(\[![A-Z]+\])?/gm, "")
    .replace(/\$\$[\s\S]*?\$\$/g, " ")
    .replace(/[*_`~#]/g, "")
    .replace(/\s+/g, " ")
    .trim();

  if (cleaned.length <= maxLength) return cleaned;
  return cleaned.slice(0, maxLength).replace(/\s+\S*$/, "") + "…";
}

/**
 * Groups multi-part series together and sorts parts strictly ascending (Part 1 -> 2 -> 3 -> 4),
 * ordering groups and standalone posts by newest createdAt descending.
 */
export function sortPostsOrdered(posts: PostMeta[]): PostMeta[] {
  interface Group {
    sortTime: number;
    items: PostMeta[];
  }

  const seriesGroups = new Map<string, Group>();
  const groups: Group[] = [];

  for (const post of posts) {
    const time = new Date(post.createdAt).getTime();
    if (post.series?.trim()) {
      const key = post.series.trim();
      let group = seriesGroups.get(key);
      if (!group) {
        group = { sortTime: time, items: [] };
        seriesGroups.set(key, group);
        groups.push(group);
      } else {
        group.sortTime = Math.max(group.sortTime, time);
      }
      group.items.push(post);
    } else {
      groups.push({ sortTime: time, items: [post] });
    }
  }

  for (const group of seriesGroups.values()) {
    group.items.sort((a, b) => {
      const partDiff = (a.part ?? 999) - (b.part ?? 999);
      if (partDiff !== 0) return partDiff;
      return new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime();
    });
  }

  groups.sort((a, b) => b.sortTime - a.sortTime);
  return groups.flatMap((g) => g.items);
}
