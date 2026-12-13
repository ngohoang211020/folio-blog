export type ContentBadge = "Diagram" | "Video" | "Math" | "Code" | "PDF";

export type PostStatus = "published" | "draft";

export type ContentLang = "en" | "vi";

export interface Category {
  slug: string;
  name: string;
  description: string;
  color: string;
  icon: string;
}

export interface CategoryWithCounts extends Category {
  postCount: number;
  bookCount: number;
}

export interface PostMeta {
  slug: string;
  title: string;
  excerpt: string;
  category: string;
  tags: string[];
  coverImage?: string;
  status: PostStatus;
  createdAt: string;
  updatedAt: string;
  readingTime: number;
  badges: ContentBadge[];
  featured?: boolean;
  series?: string;
  part?: number;
  lang: ContentLang;
  translationSlug?: string;
  sourceUrl?: string;
  sourceName?: string;
  autoFetched?: boolean;
}

export interface Post extends PostMeta {
  content: string;
}

export interface PostInput {
  slug?: string;
  previousSlug?: string;
  title: string;
  excerpt?: string;
  category: string;
  tags?: string[];
  coverImage?: string;
  status?: PostStatus;
  featured?: boolean;
  series?: string;
  part?: number;
  lang?: ContentLang;
  translationSlug?: string;
  sourceUrl?: string;
  sourceName?: string;
  autoFetched?: boolean;
  content: string;
}

export interface BookMeta {
  slug: string;
  title: string;
  subtitle: string;
  description: string;
  category: string;
  tags: string[];
  coverImage?: string;
  accentColor: string;
  status: PostStatus;
  createdAt: string;
  updatedAt: string;
}

export interface BookChapterMeta {
  slug: string;
  bookSlug: string;
  title: string;
  part: string;
  order: number;
  excerpt: string;
  status: PostStatus;
  createdAt: string;
  updatedAt: string;
  readingTime: number;
  badges: ContentBadge[];
}

export interface BookChapter extends BookChapterMeta {
  content: string;
}

export interface BookWithChapters extends BookMeta {
  chapters: BookChapterMeta[];
  totalReadingTime: number;
}

export interface BookInput {
  slug?: string;
  title: string;
  subtitle?: string;
  description?: string;
  category: string;
  tags?: string[];
  coverImage?: string;
  accentColor?: string;
  status?: PostStatus;
}

export interface BookUpdateInput {
  title?: string;
  subtitle?: string;
  description?: string;
  category?: string;
  tags?: string[];
  coverImage?: string;
  accentColor?: string;
  status?: PostStatus;
  chapterOrder?: string[];
}

export interface ChapterInput {
  slug?: string;
  previousSlug?: string;
  title: string;
  part?: string;
  order?: number;
  excerpt?: string;
  status?: PostStatus;
  content: string;
}

export type MediaType = "image" | "video" | "pdf";

export interface LibraryDocumentMeta {
  relPath: string;
  title: string;
  category: string;
  description?: string;
  uploadedAt: string;
}

export interface MediaItem {
  filename: string;
  relPath: string;
  url: string;
  type: MediaType;
  size: number;
  createdAt: string;
  title?: string;
  category?: string;
  description?: string;
  markdownSnippet: string;
}

export interface SearchResult {
  id: string;
  type: "post" | "book" | "chapter" | "category";
  title: string;
  subtitle: string;
  url: string;
  category?: string;
  badge?: string;
  excerpt?: string;
}

export interface TocHeading {
  id: string;
  text: string;
  level: number;
}

export type RadarSourceType = "rss" | "devto" | "hn";

export interface RadarSource {
  id: string;
  name: string;
  type: RadarSourceType;
  url: string;
  defaultCategory: string;
  enabled: boolean;
  maxItems?: number;
  custom?: boolean;
}

export interface RadarRunLog {
  id: string;
  startedAt: string;
  finishedAt: string;
  trigger: "manual" | "interval" | "cron" | "cli";
  fetchedCount: number;
  addedCount: number;
  skippedCount: number;
  errors: string[];
  addedSlugs: string[];
}

export interface RadarConfig {
  enabled: boolean;
  intervalMinutes: number;
  autoPublish: boolean;
  maxPostsPerRun: number;
  topics: string[];
  sources: RadarSource[];
  seenUrls: string[];
  lastRunAt?: string;
  nextRunAt?: string;
  history: RadarRunLog[];
}

export type ReaderThemeId =
  | "oat"
  | "paper"
  | "sepia"
  | "sage"
  | "dusk"
  | "espresso"
  | "amoled"
  | "spring"
  | "summer"
  | "autumn"
  | "winter"
  | "rainy"
  | "christmas";

export type WeatherEffectType =
  | "none"
  | "petals"
  | "sunbeams"
  | "leaves"
  | "snow"
  | "rain"
  | "christmas";

export type ReaderFontFamily = "serif" | "sans";

export type ReaderLineHeight = "compact" | "normal" | "relaxed";

export interface ReaderPreferences {
  themeId: ReaderThemeId;
  fontSize: number; // percentage: 85 to 135
  lightness: number; // percentage: 60 to 115
  warmFilter: boolean;
  weatherEffects: boolean;
  fontFamily: ReaderFontFamily;
  lineHeight: ReaderLineHeight;
}

export interface ReadingProgressEntry {
  key: string; // "post:<slug>" or "chapter:<bookSlug>/<chapterSlug>"
  type: "post" | "chapter";
  slug: string;
  bookSlug?: string;
  progress: number; // 0..100
  completed: boolean;
  manualStatus?: "read" | "unread";
  lastReadAt: string;
  completedAt?: string;
}

export interface AccountProfile {
  id: string;
  username: string;
  displayName: string;
  createdAt: string;
  preferences: ReaderPreferences;
  progress: Record<string, ReadingProgressEntry>;
  /** Set by /api/auth responses: true for the site owner. */
  isAdmin?: boolean;
}

// ============================================================================
// Interview Prep
// ============================================================================

export type InterviewTopic =
  | "core-java"
  | "jvm"
  | "concurrency"
  | "data-structures"
  | "spring"
  | "api"
  | "backend"
  | "database"
  | "design-patterns"
  | "system-design"
  | "microservices"
  | "messaging"
  | "resilience"
  | "observability-security"
  | "devops"
  | "aws"
  | "ai-dev"
  | "behavioral"
  | "coding";

export type InterviewKind = "concept" | "coding";

export type InterviewDifficulty = "easy" | "medium" | "hard";

/** Drafts (e.g. auto-imported by the Interview Radar) stay out of the main bank until reviewed. */
export type InterviewStatus = "published" | "draft";

export interface InterviewQuestionMeta {
  slug: string;
  /** The question as the interviewer would ask it. */
  title: string;
  topic: InterviewTopic;
  kind: InterviewKind;
  difficulty: InterviewDifficulty;
  tags: string[];
  /** Short 30–90 second spoken-style answer, plain text (used for read-aloud). */
  spokenAnswer: string;
  /** For coding problems: LeetCode (or similar) link. */
  leetcodeUrl?: string;
  /** For coding problems: e.g. "O(n) time · O(1) space". */
  complexity?: string;
  order: number;
  status: InterviewStatus;
  /** Article the question was derived from (Interview Radar imports). */
  sourceUrl?: string;
  sourceName?: string;
  /** True when created by the Interview Radar cron rather than by hand. */
  autoGenerated?: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface InterviewQuestion extends InterviewQuestionMeta {
  /** Full written answer in Markdown (code, diagrams, follow-ups). */
  content: string;
}

export interface InterviewQuestionInput {
  slug?: string;
  previousSlug?: string;
  title: string;
  topic?: InterviewTopic;
  kind?: InterviewKind;
  difficulty?: InterviewDifficulty;
  tags?: string[];
  spokenAnswer?: string;
  leetcodeUrl?: string;
  complexity?: string;
  order?: number;
  status?: InterviewStatus;
  sourceUrl?: string;
  sourceName?: string;
  autoGenerated?: boolean;
  content?: string;
}

export type InterviewMark = "known" | "review";
