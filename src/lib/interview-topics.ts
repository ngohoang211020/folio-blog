import type { InterviewDifficulty, InterviewKind, InterviewTopic } from "./types";

export interface InterviewTopicInfo {
  slug: InterviewTopic;
  label: { en: string; vi: string };
  color: string;
}

export const INTERVIEW_TOPICS: InterviewTopicInfo[] = [
  { slug: "core-java", label: { en: "Core Java", vi: "Java cốt lõi" }, color: "#C2410C" },
  { slug: "jvm", label: { en: "JVM & GC", vi: "JVM & GC" }, color: "#B45309" },
  { slug: "concurrency", label: { en: "Concurrency", vi: "Đồng thời" }, color: "#7C3AED" },
  { slug: "spring", label: { en: "Spring / Boot", vi: "Spring / Boot" }, color: "#16A34A" },
  { slug: "database", label: { en: "Database", vi: "Cơ sở dữ liệu" }, color: "#0891B2" },
  { slug: "system-design", label: { en: "System Design", vi: "Thiết kế hệ thống" }, color: "#4F46E5" },
  { slug: "microservices", label: { en: "Microservices", vi: "Microservices" }, color: "#DB2777" },
  { slug: "behavioral", label: { en: "Behavioral", vi: "Hành vi / Leadership" }, color: "#64748B" },
  { slug: "coding", label: { en: "Coding (LeetCode)", vi: "Coding (LeetCode)" }, color: "#059669" },
];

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
