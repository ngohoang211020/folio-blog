import type { InterviewDifficulty, InterviewKind, InterviewTopic } from "./types";

export interface InterviewTopicInfo {
  slug: InterviewTopic;
  label: { en: string; vi: string };
  color: string;
  group: InterviewTopicGroup;
}

export type InterviewTopicGroup =
  | "java"
  | "backend"
  | "architecture"
  | "distributed"
  | "cloud"
  | "soft"
  | "coding";

export const INTERVIEW_GROUPS: { slug: InterviewTopicGroup; label: { en: string; vi: string } }[] = [
  { slug: "java", label: { en: "Java", vi: "Java" } },
  { slug: "backend", label: { en: "Backend & Data", vi: "Backend & Dữ liệu" } },
  { slug: "architecture", label: { en: "Architecture", vi: "Kiến trúc" } },
  { slug: "distributed", label: { en: "Distributed systems", vi: "Hệ phân tán" } },
  { slug: "cloud", label: { en: "Cloud & DevOps", vi: "Cloud & DevOps" } },
  { slug: "soft", label: { en: "Soft skills & AI", vi: "Kỹ năng mềm & AI" } },
];

export const INTERVIEW_TOPICS: InterviewTopicInfo[] = [
  { slug: "core-java", group: "java", label: { en: "Java Core", vi: "Java Core" }, color: "#C2410C" },
  { slug: "jvm", group: "java", label: { en: "JVM & GC", vi: "JVM & GC" }, color: "#B45309" },
  { slug: "concurrency", group: "java", label: { en: "Concurrency", vi: "Concurrency" }, color: "#7C3AED" },
  { slug: "data-structures", group: "java", label: { en: "Data Structures", vi: "Cấu trúc dữ liệu" }, color: "#A16207" },
  { slug: "spring", group: "backend", label: { en: "Spring Framework", vi: "Spring Framework" }, color: "#16A34A" },
  { slug: "api", group: "backend", label: { en: "API Design", vi: "Thiết kế API" }, color: "#0D9488" },
  { slug: "backend", group: "backend", label: { en: "Backend Fundamentals", vi: "Backend cơ bản" }, color: "#2563EB" },
  { slug: "database", group: "backend", label: { en: "Database", vi: "Database" }, color: "#0891B2" },
  { slug: "design-patterns", group: "architecture", label: { en: "Design Patterns", vi: "Design Patterns" }, color: "#9333EA" },
  { slug: "system-design", group: "architecture", label: { en: "System Design & Architecture", vi: "System Design & Kiến trúc" }, color: "#4F46E5" },
  { slug: "microservices", group: "distributed", label: { en: "Microservices", vi: "Microservices" }, color: "#DB2777" },
  { slug: "messaging", group: "distributed", label: { en: "Messaging & Events", vi: "Messaging & Event" }, color: "#BE185D" },
  { slug: "resilience", group: "distributed", label: { en: "Resilience & Networking", vi: "Resilience & Mạng" }, color: "#DC2626" },
  { slug: "observability-security", group: "distributed", label: { en: "Observability & Security", vi: "Observability & Bảo mật" }, color: "#0F766E" },
  { slug: "devops", group: "cloud", label: { en: "DevOps & Kubernetes", vi: "DevOps & Kubernetes" }, color: "#EA580C" },
  { slug: "aws", group: "cloud", label: { en: "AWS", vi: "AWS" }, color: "#D97706" },
  { slug: "ai-dev", group: "soft", label: { en: "AI-assisted Development", vi: "Làm việc với AI" }, color: "#8B5CF6" },
  { slug: "behavioral", group: "soft", label: { en: "Behavioral", vi: "Behavioral" }, color: "#64748B" },
  { slug: "coding", group: "coding", label: { en: "LeetCode", vi: "LeetCode" }, color: "#059669" },
];

/** Topics shown in the "Interview questions" section (everything except LeetCode). */
export const QUESTION_TOPICS = INTERVIEW_TOPICS.filter((t) => t.slug !== "coding");

export const INTERVIEW_TOPIC_SLUGS = INTERVIEW_TOPICS.map((t) => t.slug);

export const INTERVIEW_DIFFICULTIES: InterviewDifficulty[] = ["easy", "medium", "hard"];

export function normalizeInterviewTopic(value: unknown): InterviewTopic {
  return typeof value === "string" && (INTERVIEW_TOPIC_SLUGS as string[]).includes(value)
    ? (value as InterviewTopic)
    : "core-java";
}

export function normalizeInterviewDifficulty(value: unknown): InterviewDifficulty {
  return value === "easy" || value === "hard" ? value : "medium";
}

export function normalizeInterviewKind(value: unknown, topic?: InterviewTopic): InterviewKind {
  if (value === "coding" || value === "concept") return value;
  return topic === "coding" ? "coding" : "concept";
}

export function getInterviewTopic(slug: string): InterviewTopicInfo | undefined {
  return INTERVIEW_TOPICS.find((t) => t.slug === slug);
}

/** "LeetCode 146 — LRU Cache" → { number: 146, name: "LRU Cache" } */
export function parseLeetcodeTitle(title: string): { number?: number; name: string } {
  const m = title.match(/^LeetCode\s+(\d+)\s*[—–-]\s*(.+)$/i);
  return m ? { number: Number(m[1]), name: m[2].trim() } : { name: title };
}

/**
 * Hand-picked study sites. Link-only: these are commercial / copyrighted
 * question banks without feeds, so the Interview Radar does not scrape them.
 */
export interface InterviewReference {
  name: string;
  url: string;
  note: { en: string; vi: string };
  topics: InterviewTopic[];
}

export const INTERVIEW_REFERENCES: InterviewReference[] = [
  {
    name: "Refactoring.Guru — Design Patterns",
    url: "https://refactoring.guru/design-patterns",
    note: { en: "Illustrated GoF patterns with Java examples", vi: "GoF patterns có hình minh hoạ + ví dụ Java" },
    topics: ["design-patterns"],
  },
  {
    name: "roadmap.sh — System Design",
    url: "https://roadmap.sh/system-design",
    note: { en: "Topic map to check coverage", vi: "Roadmap để check độ phủ kiến thức" },
    topics: ["system-design", "microservices", "messaging", "resilience", "backend"],
  },
  {
    name: "Hello Interview",
    url: "https://www.hellointerview.com/",
    note: { en: "System design breakdowns + mock interviews", vi: "Phân tích system design + mock interview" },
    topics: ["system-design", "microservices", "behavioral"],
  },
  {
    name: "Aced — Interview questions",
    url: "https://www.aced.io/questions",
    note: { en: "Question bank to self-test", vi: "Bộ câu hỏi để tự kiểm tra" },
    topics: ["core-java", "spring", "database", "system-design", "behavioral"],
  },
];

export function referencesForTopic(topic?: string): InterviewReference[] {
  if (!topic) return INTERVIEW_REFERENCES;
  return INTERVIEW_REFERENCES.filter((r) => (r.topics as string[]).includes(topic));
}
