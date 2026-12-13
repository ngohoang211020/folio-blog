import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import { getD1, isCloudflareRuntime } from "./cf-env";
import {
  CONTENT_DIR,
  ValidationError,
  getAllPosts,
  getCategories,
  isReadOnlyMode,
  savePost,
} from "./content-fs";
import { slugify } from "./slugify";
import type {
  Category,
  RadarConfig,
  RadarRunLog,
  RadarSource,
  RadarSourceType,
} from "./types";

export const RADAR_CONFIG_FILE = path.join(CONTENT_DIR, "radar.json");

const MAX_RESPONSE_BYTES = 2 * 1024 * 1024; // 2 MB cap per feed fetch
const FETCH_TIMEOUT_MS = 8500;
const MAX_SEEN_URLS = 1000;
const MAX_HISTORY_RUNS = 20;

export const DEFAULT_RADAR_SOURCES: RadarSource[] = [
  {
    id: "cloudflare-blog",
    name: "Cloudflare Blog",
    type: "rss",
    url: "https://blog.cloudflare.com/rss/",
    defaultCategory: "network",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "netflix-techblog",
    name: "Netflix TechBlog",
    type: "rss",
    url: "https://netflixtechblog.com/feed",
    defaultCategory: "system-design",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "aws-architecture",
    name: "AWS Architecture Blog",
    type: "rss",
    url: "https://aws.amazon.com/blogs/architecture/feed/",
    defaultCategory: "infra",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "spring-blog",
    name: "Spring Engineering Blog",
    type: "rss",
    url: "https://spring.io/blog.atom",
    defaultCategory: "java",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "martin-fowler",
    name: "Martin Fowler",
    type: "rss",
    url: "https://martinfowler.com/feed.atom",
    defaultCategory: "backend",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "kubernetes-blog",
    name: "Kubernetes Blog",
    type: "rss",
    url: "https://kubernetes.io/feed.xml",
    defaultCategory: "devops",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "huggingface-blog",
    name: "Hugging Face Blog",
    type: "rss",
    url: "https://huggingface.co/blog/feed.xml",
    defaultCategory: "ai",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "web-dev-blog",
    name: "web.dev Engineering",
    type: "rss",
    url: "https://web.dev/static/blog/feed.xml",
    defaultCategory: "frontend",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "devto-database",
    name: "Dev.to · Database",
    type: "devto",
    url: "https://dev.to/api/articles?tag=database&top=7&per_page=6",
    defaultCategory: "database",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "devto-algorithms",
    name: "Dev.to · Algorithms & DS",
    type: "devto",
    url: "https://dev.to/api/articles?tag=algorithms&top=7&per_page=6",
    defaultCategory: "algorithms",
    enabled: true,
    maxItems: 4,
  },
  {
    id: "hn-engineering",
    name: "Hacker News · Systems",
    type: "hn",
    url: "https://hn.algolia.com/api/v1/search_by_date?query=distributed+systems+database+architecture&tags=story&numericFilters=points>40&hitsPerPage=8",
    defaultCategory: "system-design",
    enabled: true,
    maxItems: 4,
  },
];

const TOPIC_KEYWORDS: Record<string, string[]> = {
  backend: [
    "api",
    "backend",
    "microservice",
    "microservices",
    "grpc",
    "rest",
    "graphql",
    "kafka",
    "rabbitmq",
    "rate limit",
    "queue",
    "webhook",
    "worker",
    "auth",
  ],
  frontend: [
    "react",
    "next.js",
    "nextjs",
    "css",
    "dom",
    "browser",
    "web",
    "typescript",
    "javascript",
    "accessibility",
    "pwa",
    "webgpu",
    "lcp",
    "rendering",
  ],
  devops: [
    "docker",
    "kubernetes",
    "k8s",
    "ci/cd",
    "github actions",
    "helm",
    "prometheus",
    "grafana",
    "observability",
    "opentelemetry",
    "deployment",
    "pipeline",
  ],
  network: [
    "tcp",
    "udp",
    "http/3",
    "http/2",
    "quic",
    "dns",
    "tls",
    "bgp",
    "proxy",
    "cdn",
    "load balancer",
    "socket",
    "packet",
    "cloudflare",
    "network",
  ],
  infra: [
    "terraform",
    "aws",
    "cloud",
    "serverless",
    "multi-region",
    "vpc",
    "iam",
    "cluster",
    "compute",
    "availability",
    "disaster recovery",
  ],
  ai: [
    "llm",
    "transformer",
    "rag",
    "embedding",
    "agent",
    "diffusion",
    "inference",
    "fine-tuning",
    "quantization",
    "pytorch",
    "huggingface",
    "model",
    "neural",
  ],
  java: [
    "java",
    "jvm",
    "spring",
    "spring boot",
    "virtual thread",
    "loom",
    "garbage collection",
    "gc",
    "maven",
    "gradle",
    "hibernate",
    "jdk",
  ],
  database: [
    "postgres",
    "postgresql",
    "mysql",
    "sqlite",
    "redis",
    "index",
    "b-tree",
    "lsm",
    "mvcc",
    "transaction",
    "sql",
    "shard",
    "replication",
    "database",
  ],
  "data-structures": [
    "trie",
    "bloom filter",
    "skip list",
    "heap",
    "tree",
    "segment tree",
    "ring buffer",
    "hash table",
    "roaring bitmap",
    "data structure",
  ],
  algorithms: [
    "algorithm",
    "dynamic programming",
    "graph",
    "dijkstra",
    "consensus",
    "raft",
    "paxos",
    "sorting",
    "binary search",
    "complexity",
    "greedy",
  ],
  "system-design": [
    "distributed",
    "architecture",
    "scalability",
    "consistency",
    "idempotency",
    "outbox",
    "saga",
    "cqrs",
    "event sourcing",
    "cache",
    "partitioning",
    "backpressure",
  ],
};

function createDefaultConfig(): RadarConfig {
  const now = Date.now();
  return {
    enabled: true,
    intervalMinutes: 360,
    autoPublish: true,
    maxPostsPerRun: 5,
    topics: Object.keys(TOPIC_KEYWORDS),
    sources: DEFAULT_RADAR_SOURCES.map((s) => ({ ...s })),
    seenUrls: [],
    nextRunAt: new Date(now + 360 * 60_000).toISOString(),
    history: [],
  };
}

let activeRunPromise: Promise<{ config: RadarConfig; run: RadarRunLog }> | null = null;

export function isRadarRunning(): boolean {
  return activeRunPromise !== null;
}

export function assertSafePublicUrl(rawUrl: string): URL {
  let parsed: URL;
  try {
    parsed = new URL(rawUrl.trim());
  } catch {
    throw new ValidationError(`Invalid URL: "${rawUrl}"`);
  }

  if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
    throw new ValidationError("Only HTTP and HTTPS feed URLs are allowed.");
  }

  const host = parsed.hostname.toLowerCase();
  if (
    !host ||
    host === "localhost" ||
    host === "0.0.0.0" ||
    host === "::1" ||
    host.endsWith(".local") ||
    host.endsWith(".internal") ||
    /^127\./.test(host) ||
    /^10\./.test(host) ||
    /^192\.168\./.test(host) ||
    /^169\.254\./.test(host) ||
    /^172\.(1[6-9]|2\d|3[0-1])\./.test(host) ||
    /^(fc|fd|fe80):/i.test(host)
  ) {
    throw new ValidationError(`Private or loopback host blocked: "${host}"`);
  }

  return parsed;
}

export function normalizeArticleUrl(rawUrl: string): string {
  try {
    const parsed = new URL(rawUrl.trim());
    parsed.hash = "";
    const dropParams = ["utm_source", "utm_medium", "utm_campaign", "utm_term", "utm_content", "ref", "fbclid", "gclid"];
    for (const param of dropParams) {
      parsed.searchParams.delete(param);
    }
    if (parsed.pathname.length > 1 && parsed.pathname.endsWith("/")) {
      parsed.pathname = parsed.pathname.slice(0, -1);
    }
    return parsed.toString();
  } catch {
    return rawUrl.trim();
  }
}

export async function getRadarConfig(): Promise<RadarConfig> {
  const categories = await getCategories();
  const validTopicSlugs = categories.map((c) => c.slug);

  const db = await getD1();
  if (db) {
    const row = await db
      .prepare("SELECT config_json FROM radar_state WHERE id = 'default'")
      .first<{ config_json: string }>();
    if (!row?.config_json) {
      const initial = createDefaultConfig();
      initial.topics = validTopicSlugs;
      return initial;
    }
    try {
      const parsed = JSON.parse(row.config_json) as Partial<RadarConfig>;
      const defaults = createDefaultConfig();
      return {
        enabled: typeof parsed.enabled === "boolean" ? parsed.enabled : defaults.enabled,
        intervalMinutes:
          typeof parsed.intervalMinutes === "number" && parsed.intervalMinutes >= 15
            ? Math.min(10080, Math.round(parsed.intervalMinutes))
            : defaults.intervalMinutes,
        autoPublish:
          typeof parsed.autoPublish === "boolean" ? parsed.autoPublish : defaults.autoPublish,
        maxPostsPerRun:
          typeof parsed.maxPostsPerRun === "number" && parsed.maxPostsPerRun >= 1
            ? Math.min(20, Math.round(parsed.maxPostsPerRun))
            : defaults.maxPostsPerRun,
        topics: Array.isArray(parsed.topics) && parsed.topics.length > 0 ? parsed.topics : validTopicSlugs,
        sources:
          Array.isArray(parsed.sources) && parsed.sources.length > 0
            ? parsed.sources
            : defaults.sources,
        seenUrls: Array.isArray(parsed.seenUrls) ? parsed.seenUrls.slice(-MAX_SEEN_URLS) : [],
        lastRunAt: typeof parsed.lastRunAt === "string" ? parsed.lastRunAt : undefined,
        nextRunAt: typeof parsed.nextRunAt === "string" ? parsed.nextRunAt : defaults.nextRunAt,
        history: Array.isArray(parsed.history) ? parsed.history.slice(0, MAX_HISTORY_RUNS) : [],
      };
    } catch {
      const initial = createDefaultConfig();
      initial.topics = validTopicSlugs;
      return initial;
    }
  }

  if (!fs.existsSync(RADAR_CONFIG_FILE)) {
    const initial = createDefaultConfig();
    initial.topics = validTopicSlugs;
    return initial;
  }

  try {
    const raw = await fsp.readFile(RADAR_CONFIG_FILE, "utf8");
    const parsed = JSON.parse(raw) as Partial<RadarConfig>;
    const defaults = createDefaultConfig();
    return {
      enabled: typeof parsed.enabled === "boolean" ? parsed.enabled : defaults.enabled,
      intervalMinutes:
        typeof parsed.intervalMinutes === "number" && parsed.intervalMinutes >= 15
          ? Math.min(10080, Math.round(parsed.intervalMinutes))
          : defaults.intervalMinutes,
      autoPublish:
        typeof parsed.autoPublish === "boolean" ? parsed.autoPublish : defaults.autoPublish,
      maxPostsPerRun:
        typeof parsed.maxPostsPerRun === "number" && parsed.maxPostsPerRun >= 1
          ? Math.min(20, Math.round(parsed.maxPostsPerRun))
          : defaults.maxPostsPerRun,
      topics: Array.isArray(parsed.topics) && parsed.topics.length > 0 ? parsed.topics : validTopicSlugs,
      sources:
        Array.isArray(parsed.sources) && parsed.sources.length > 0
          ? parsed.sources
          : defaults.sources,
      seenUrls: Array.isArray(parsed.seenUrls) ? parsed.seenUrls.slice(-MAX_SEEN_URLS) : [],
      lastRunAt: typeof parsed.lastRunAt === "string" ? parsed.lastRunAt : undefined,
      nextRunAt: typeof parsed.nextRunAt === "string" ? parsed.nextRunAt : defaults.nextRunAt,
      history: Array.isArray(parsed.history) ? parsed.history.slice(0, MAX_HISTORY_RUNS) : [],
    };
  } catch {
    return createDefaultConfig();
  }
}

async function persistRadarConfig(config: RadarConfig): Promise<void> {
  const trimmed: RadarConfig = {
    ...config,
    seenUrls: config.seenUrls.slice(-MAX_SEEN_URLS),
    history: config.history.slice(0, MAX_HISTORY_RUNS),
  };

  const db = await getD1();
  if (db) {
    await db
      .prepare(
        `INSERT INTO radar_state (id, config_json, updated_at) VALUES ('default', ?, ?)
         ON CONFLICT(id) DO UPDATE SET config_json=excluded.config_json, updated_at=excluded.updated_at`
      )
      .bind(JSON.stringify(trimmed), new Date().toISOString())
      .run();
    return;
  }

  if (isReadOnlyMode()) {
    throw new ValidationError("Filesystem writes are disabled in read-only mode.");
  }
  await fsp.mkdir(CONTENT_DIR, { recursive: true });
  await fsp.writeFile(RADAR_CONFIG_FILE, JSON.stringify(trimmed, null, 2), "utf8");
}

export async function saveRadarConfig(
  patch: Partial<
    Pick<
      RadarConfig,
      "enabled" | "intervalMinutes" | "autoPublish" | "maxPostsPerRun" | "topics" | "sources"
    >
  >
): Promise<RadarConfig> {
  const current = await getRadarConfig();
  const intervalMinutes =
    typeof patch.intervalMinutes === "number" && patch.intervalMinutes >= 15
      ? Math.min(10080, Math.round(patch.intervalMinutes))
      : current.intervalMinutes;

  const updated: RadarConfig = {
    ...current,
    enabled: typeof patch.enabled === "boolean" ? patch.enabled : current.enabled,
    intervalMinutes,
    autoPublish: typeof patch.autoPublish === "boolean" ? patch.autoPublish : current.autoPublish,
    maxPostsPerRun:
      typeof patch.maxPostsPerRun === "number" && patch.maxPostsPerRun >= 1
        ? Math.min(20, Math.round(patch.maxPostsPerRun))
        : current.maxPostsPerRun,
    topics: Array.isArray(patch.topics) ? patch.topics : current.topics,
    sources: Array.isArray(patch.sources) ? patch.sources : current.sources,
    nextRunAt: new Date(Date.now() + intervalMinutes * 60_000).toISOString(),
  };

  await persistRadarConfig(updated);
  return updated;
}

export async function addCustomRadarSource(input: {
  name: string;
  url: string;
  type?: RadarSourceType;
  defaultCategory: string;
}): Promise<RadarConfig> {
  const name = input.name?.trim();
  if (!name) {
    throw new ValidationError("Source name is required.");
  }
  const safeUrl = assertSafePublicUrl(input.url);
  const config = await getRadarConfig();
  const baseId = slugify(name);
  let id = baseId;
  let counter = 2;
  while (config.sources.some((s) => s.id === id)) {
    id = `${baseId}-${counter}`;
    counter += 1;
  }

  const nextSource: RadarSource = {
    id,
    name,
    type: input.type === "devto" || input.type === "hn" ? input.type : "rss",
    url: safeUrl.toString(),
    defaultCategory: input.defaultCategory?.trim() || "backend",
    enabled: true,
    maxItems: 4,
    custom: true,
  };

  const updated: RadarConfig = {
    ...config,
    sources: [nextSource, ...config.sources],
  };
  await persistRadarConfig(updated);
  return updated;
}

export async function removeRadarSource(sourceId: string): Promise<RadarConfig> {
  const config = await getRadarConfig();
  const updated: RadarConfig = {
    ...config,
    sources: config.sources.filter((s) => s.id !== sourceId),
  };
  await persistRadarConfig(updated);
  return updated;
}

// ============================================================================
// Safe XML / HTML Sanitization & Feed Parsers
// ============================================================================

function decodeEntities(text: string): string {
  return text
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1")
    .replace(/&#(\d+);/g, (_m, dec) => {
      const code = Number.parseInt(dec, 10);
      return Number.isFinite(code) ? String.fromCodePoint(code) : "";
    })
    .replace(/&#x([0-9a-fA-F]+);/g, (_m, hex) => {
      const code = Number.parseInt(hex, 16);
      return Number.isFinite(code) ? String.fromCodePoint(code) : "";
    })
    .replace(/&nbsp;/gi, " ")
    .replace(/&amp;/gi, "&")
    .replace(/&lt;/gi, "<")
    .replace(/&gt;/gi, ">")
    .replace(/&quot;/gi, '"')
    .replace(/&#39;|&apos;/gi, "'");
}

export function stripHtmlToPlainText(raw: string): string {
  const decoded = decodeEntities(raw);
  const noScripts = decoded
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ");
  const withBreaks = noScripts
    .replace(/<\/(p|div|li|h[1-6]|blockquote|pre)>/gi, "\n\n")
    .replace(/<br\s*\/?>/gi, "\n");
  const stripped = withBreaks.replace(/<[^>]+>/g, " ");
  // Neutralize any leftover raw angle brackets so rehype-raw never parses HTML from external feeds
  return stripped
    .replace(/[<>]/g, "")
    .replace(/[ \t]+\n/g, "\n")
    .replace(/\n{3,}/g, "\n\n")
    .replace(/[ \t]{2,}/g, " ")
    .trim();
}

function extractTagValue(block: string, tagNames: string[]): string {
  for (const tag of tagNames) {
    const regex = new RegExp(`<${tag}(?:\\s[^>]*)?>([\\s\\S]*?)<\\/${tag}>`, "i");
    const match = block.match(regex);
    if (match?.[1]) {
      return match[1].trim();
    }
  }
  return "";
}

function extractAtomLink(block: string): string {
  const alt =
    block.match(/<link[^>]*rel=["']alternate["'][^>]*href=["']([^"']+)["'][^>]*\/?>/i) ??
    block.match(/<link[^>]*href=["']([^"']+)["'][^>]*rel=["']alternate["'][^>]*\/?>/i) ??
    block.match(/<link[^>]*href=["']([^"']+)["'][^>]*\/?>/i);
  if (alt?.[1]) return decodeEntities(alt[1]).trim();
  return decodeEntities(extractTagValue(block, ["link", "id"])).trim();
}

export interface ParsedFeedItem {
  title: string;
  url: string;
  summary: string;
  publishedAt?: string;
  author?: string;
  tags: string[];
  source: RadarSource;
}

function parseFeedXml(xml: string, source: RadarSource): ParsedFeedItem[] {
  const isAtom = /<feed[\s>]/i.test(xml) && /<entry[\s>]/i.test(xml);
  const blockRegex = isAtom ? /<entry[\s>][\s\S]*?<\/entry>/gi : /<item[\s>][\s\S]*?<\/item>/gi;
  const blocks = xml.match(blockRegex) ?? [];
  const limit = source.maxItems ?? 4;

  const items: ParsedFeedItem[] = [];
  for (const block of blocks.slice(0, limit * 2)) {
    const rawTitle = extractTagValue(block, ["title"]);
    const rawLink = isAtom ? extractAtomLink(block) : extractTagValue(block, ["link", "guid"]);
    const rawSummary = extractTagValue(block, [
      "description",
      "summary",
      "content:encoded",
      "content",
    ]);
    const rawDate = extractTagValue(block, ["pubDate", "published", "updated", "dc:date"]);
    const rawAuthor = extractTagValue(block, ["dc:creator", "author", "name"]);

    const tagMatches = [...block.matchAll(/<category[^>]*>([\s\S]*?)<\/category>/gi)].map((m) =>
      stripHtmlToPlainText(m[1]).toLowerCase()
    );
    const termMatches = [...block.matchAll(/<category[^>]*term=["']([^"']+)["'][^>]*\/?>/gi)].map(
      (m) => decodeEntities(m[1]).trim().toLowerCase()
    );

    const title = stripHtmlToPlainText(rawTitle);
    const url = decodeEntities(rawLink).trim();
    const summary = stripHtmlToPlainText(rawSummary).slice(0, 900);

    if (!title || !url || (!url.startsWith("http://") && !url.startsWith("https://"))) {
      continue;
    }

    items.push({
      title,
      url,
      summary,
      publishedAt: rawDate ? stripHtmlToPlainText(rawDate) : undefined,
      author: rawAuthor ? stripHtmlToPlainText(rawAuthor) : undefined,
      tags: Array.from(new Set([...tagMatches, ...termMatches].filter(Boolean))).slice(0, 6),
      source,
    });
    if (items.length >= limit) break;
  }

  return items;
}

export async function fetchTextSafe(rawUrl: string): Promise<string> {
  assertSafePublicUrl(rawUrl);
  const res = await fetch(rawUrl, {
    headers: {
      "User-Agent": "Folio-TopicRadar/1.0 (+https://github.com)",
      Accept: "application/rss+xml, application/atom+xml, application/json, application/xml, text/xml",
    },
    redirect: "follow",
    signal: AbortSignal.timeout(FETCH_TIMEOUT_MS),
  });

  if (res.url) {
    assertSafePublicUrl(res.url);
  }

  if (!res.ok) {
    throw new Error(`HTTP ${res.status} from ${rawUrl}`);
  }

  const text = await res.text();
  if (text.length > MAX_RESPONSE_BYTES) {
    return text.slice(0, MAX_RESPONSE_BYTES);
  }
  return text;
}

export async function fetchSourceItems(source: RadarSource): Promise<ParsedFeedItem[]> {
  const body = await fetchTextSafe(source.url);
  const limit = source.maxItems ?? 4;

  if (source.type === "devto") {
    const list = JSON.parse(body) as Array<{
      title?: string;
      description?: string;
      url?: string;
      published_at?: string;
      tag_list?: string[];
      user?: { name?: string };
    }>;
    if (!Array.isArray(list)) return [];
    return list
      .filter((item) => item.title && item.url)
      .slice(0, limit)
      .map((item) => ({
        title: stripHtmlToPlainText(item.title!),
        url: item.url!.trim(),
        summary: stripHtmlToPlainText(item.description ?? ""),
        publishedAt: item.published_at,
        author: item.user?.name,
        tags: Array.isArray(item.tag_list)
          ? item.tag_list.map((t) => String(t).toLowerCase()).slice(0, 5)
          : [],
        source,
      }));
  }

  if (source.type === "hn") {
    const data = JSON.parse(body) as {
      hits?: Array<{
        title?: string;
        url?: string;
        created_at?: string;
        author?: string;
        points?: number;
        num_comments?: number;
        objectID?: string;
      }>;
    };
    const hits = Array.isArray(data.hits) ? data.hits : [];
    return hits
      .filter((h) => h.title && h.url)
      .slice(0, limit)
      .map((h) => ({
        title: stripHtmlToPlainText(h.title!),
        url: h.url!.trim(),
        summary: `Trending Hacker News engineering discussion (${h.points ?? 0} points, ${h.num_comments ?? 0} comments). Curated automatically via Algolia HN API.`,
        publishedAt: h.created_at,
        author: h.author,
        tags: ["hacker-news", "engineering"],
        source,
      }));
  }

  return parseFeedXml(body, source);
}

function classifyTopic(
  item: ParsedFeedItem,
  enabledTopics: string[],
  categories: Category[]
): string | null {
  if (enabledTopics.length === 0) return null;

  const haystack = `${item.title} ${item.summary} ${item.tags.join(" ")}`.toLowerCase();
  const categoryMap = new Map(categories.map((c) => [c.slug, c]));

  let bestTopic: string | null = null;
  let bestScore = 0;

  for (const topicSlug of enabledTopics) {
    const builtIn = TOPIC_KEYWORDS[topicSlug] ?? [];
    const cat = categoryMap.get(topicSlug);
    const dynamicWords = cat
      ? `${cat.name} ${cat.description}`
          .toLowerCase()
          .split(/[^a-z0-9+-]+/)
          .filter((w) => w.length >= 4)
      : [];
    const keywords = Array.from(new Set([...builtIn, ...dynamicWords, topicSlug]));

    let score = 0;
    for (const kw of keywords) {
      if (haystack.includes(kw)) {
        score += kw.length >= 6 ? 2 : 1;
      }
    }

    if (item.source.defaultCategory === topicSlug && score > 0) {
      score += 1;
    }

    if (score > bestScore) {
      bestScore = score;
      bestTopic = topicSlug;
    }
  }

  if (bestTopic && bestScore > 0) {
    return bestTopic;
  }

  // Fallback to source defaultCategory if user subscribed to it
  if (enabledTopics.includes(item.source.defaultCategory)) {
    return item.source.defaultCategory;
  }

  return null;
}

function formatImportedMarkdown(item: ParsedFeedItem, categoryName: string, safeUrl: string): string {
  const dateLabel = item.publishedAt
    ? new Date(item.publishedAt).toLocaleDateString("en-US", {
        month: "short",
        day: "numeric",
        year: "numeric",
      })
    : "";

  const metaParts = [
    `**Source:** [${item.source.name}](${safeUrl})`,
    `**Topic:** \`${categoryName}\``,
  ];
  if (dateLabel && dateLabel !== "Invalid Date") {
    metaParts.push(`**Published:** ${dateLabel}`);
  }
  if (item.author) {
    metaParts.push(`**Author:** ${item.author}`);
  }

  const summaryText =
    item.summary && item.summary.length >= 24
      ? item.summary
      : `Automatically curated engineering article from ${item.source.name} matching your subscribed "${categoryName}" topic.`;

  const tagList = item.tags.length > 0 ? item.tags.map((t) => `\`${t}\``).join(", ") : `\`${categoryName}\``;

  return `> [!NOTE]
> ${metaParts.join(" · ")}

## Overview

${summaryText}

## Key Metadata

- **Focus Area:** ${categoryName}
- **Detected Tags:** ${tagList}
- **Origin Link:** [Read full article on ${item.source.name}](${safeUrl})

## Personal Study Notes

_Jot down your architectural takeaways, trade-offs, or translate this note into Vietnamese from the Editor anytime._

- [ ] Key pattern / takeaway:
- [ ] Applicability to current backend stack:
`;
}

export async function runRadarFetch(
  trigger: RadarRunLog["trigger"] = "manual"
): Promise<{ config: RadarConfig; run: RadarRunLog }> {
  if (activeRunPromise) {
    return activeRunPromise;
  }

  activeRunPromise = (async () => {
    const startedAt = new Date().toISOString();
    const config = await getRadarConfig();
    const categories = await getCategories();
    const existingPosts = await getAllPosts({ status: "all" });

    const seenSet = new Set(config.seenUrls.map((u) => normalizeArticleUrl(u)));
    for (const p of existingPosts) {
      if (p.sourceUrl) {
        seenSet.add(normalizeArticleUrl(p.sourceUrl));
      }
    }
    const existingTitleSet = new Set(
      existingPosts.map((p) => p.title.trim().toLowerCase())
    );

    const allEnabled = config.sources.filter((s) => s.enabled);
    // On Cloudflare Workers Free (10ms CPU limit), rotate 3 sources per run
    const enabledSources =
      isCloudflareRuntime() && allEnabled.length > 3
        ? Array.from({ length: 3 }, (_, i) => {
            const offset = (config.history.length * 3 + i) % allEnabled.length;
            return allEnabled[offset];
          })
        : allEnabled;
    const errors: string[] = [];
    const perSourceQueues: ParsedFeedItem[][] = [];
    let fetchedCount = 0;

    // Fetch enabled sources concurrently with graceful per-source error handling
    const results = await Promise.allSettled(
      enabledSources.map((src) => fetchSourceItems(src))
    );

    results.forEach((result, idx) => {
      const src = enabledSources[idx];
      if (result.status === "fulfilled") {
        fetchedCount += result.value.length;
        perSourceQueues.push(result.value);
      } else {
        errors.push(`${src.name}: ${result.reason instanceof Error ? result.reason.message : "Fetch failed"}`);
        perSourceQueues.push([]);
      }
    });

    // Round-robin selection across feeds so every source gets fair representation
    const candidates: ParsedFeedItem[] = [];
    let pass = 0;
    let remaining = true;
    while (remaining && candidates.length < config.maxPostsPerRun * 3) {
      remaining = false;
      for (const queue of perSourceQueues) {
        if (pass < queue.length) {
          candidates.push(queue[pass]);
          remaining = true;
        }
      }
      pass += 1;
    }

    const categoryMap = new Map(categories.map((c) => [c.slug, c.name]));
    const addedSlugs: string[] = [];
    let skippedCount = 0;

    for (const item of candidates) {
      if (addedSlugs.length >= config.maxPostsPerRun) {
        break;
      }

      try {
        assertSafePublicUrl(item.url);
      } catch {
        skippedCount += 1;
        continue;
      }

      const normUrl = normalizeArticleUrl(item.url);
      const normTitle = item.title.trim().toLowerCase();
      if (seenSet.has(normUrl) || existingTitleSet.has(normTitle)) {
        skippedCount += 1;
        continue;
      }

      const matchedCategory = classifyTopic(item, config.topics, categories);
      if (!matchedCategory) {
        skippedCount += 1;
        continue;
      }

      const categoryName = categoryMap.get(matchedCategory) ?? matchedCategory;
      const body = formatImportedMarkdown(item, categoryName, item.url);
      const cleanSummary = (item.summary || `Curated from ${item.source.name}`).slice(0, 180);

      try {
        const saved = await savePost({
          title: item.title,
          excerpt: cleanSummary,
          category: matchedCategory,
          tags: Array.from(new Set(["radar", ...item.tags])).slice(0, 6),
          status: config.autoPublish ? "published" : "draft",
          lang: "en",
          sourceUrl: item.url,
          sourceName: item.source.name,
          autoFetched: true,
          content: body,
        });

        seenSet.add(normUrl);
        existingTitleSet.add(normTitle);
        addedSlugs.push(saved.slug);
      } catch (err) {
        errors.push(
          `Save "${item.title.slice(0, 40)}": ${err instanceof Error ? err.message : "Failed"}`
        );
      }
    }

    const finishedAt = new Date().toISOString();
    const runLog: RadarRunLog = {
      id: `run-${Date.now()}`,
      startedAt,
      finishedAt,
      trigger,
      fetchedCount,
      addedCount: addedSlugs.length,
      skippedCount,
      errors,
      addedSlugs,
    };

    const nextConfig: RadarConfig = {
      ...config,
      seenUrls: Array.from(seenSet).slice(-MAX_SEEN_URLS),
      lastRunAt: finishedAt,
      nextRunAt: new Date(Date.now() + config.intervalMinutes * 60_000).toISOString(),
      history: [runLog, ...config.history].slice(0, MAX_HISTORY_RUNS),
    };

    if (!isReadOnlyMode()) {
      await persistRadarConfig(nextConfig);
    }

    return { config: nextConfig, run: runLog };
  })().finally(() => {
    activeRunPromise = null;
  });

  return activeRunPromise;
}
