import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import matter from "gray-matter";
import { getD1 } from "./cf-env";
import {
  CONTENT_DIR,
  NotFoundError,
  ReadOnlyModeError,
  ValidationError,
  isReadOnlyMode,
} from "./content-fs";
import {
  d1DeleteInterviewQuestion,
  d1GetInterviewQuestion,
  d1InterviewSlugExists,
  d1ListInterviewQuestions,
  d1UpsertInterviewQuestion,
} from "./interview-d1";
import {
  INTERVIEW_TOPIC_SLUGS,
  normalizeInterviewDifficulty,
  normalizeInterviewKind,
  normalizeInterviewTopic,
} from "./interview-topics";
import { slugify } from "./slugify";
import type {
  InterviewQuestion,
  InterviewQuestionInput,
  InterviewQuestionMeta,
} from "./types";

/**
 * Interview Prep storage. Same dual pattern as content-fs:
 * Cloudflare D1 (`interview_questions`) when bound, otherwise
 * Markdown files under content/interview/<slug>.md.
 */
export const INTERVIEW_DIR = path.join(CONTENT_DIR, "interview");

function assertValidSlug(raw: string): string {
  const cleaned = raw.trim();
  if (!cleaned || !/^[a-z0-9][a-z0-9-_]*$/i.test(cleaned) || cleaned.includes("..")) {
    throw new ValidationError(`Invalid question slug: "${raw}"`);
  }
  return cleaned;
}

function str(value: unknown): string | undefined {
  return typeof value === "string" && value.trim() ? value.trim() : undefined;
}

function normalizeTags(value: unknown): string[] {
  if (Array.isArray(value)) {
    return value.map((t) => String(t).trim()).filter(Boolean);
  }
  if (typeof value === "string") {
    return value.split(",").map((t) => t.trim()).filter(Boolean);
  }
  return [];
}

function normalizeDate(value: unknown, fallback: Date): string {
  if (value instanceof Date && !Number.isNaN(value.getTime())) return value.toISOString();
  if (typeof value === "string") {
    const d = new Date(value);
    if (!Number.isNaN(d.getTime())) return d.toISOString();
  }
  return fallback.toISOString();
}

function sortQuestions<T extends InterviewQuestionMeta>(list: T[]): T[] {
  return list.sort((a, b) => {
    const ta = INTERVIEW_TOPIC_SLUGS.indexOf(a.topic);
    const tb = INTERVIEW_TOPIC_SLUGS.indexOf(b.topic);
    if (ta !== tb) return ta - tb;
    if (a.order !== b.order) return a.order - b.order;
    return a.title.localeCompare(b.title);
  });
}

async function parseQuestionFile(filePath: string): Promise<InterviewQuestion> {
  const [raw, stat] = await Promise.all([fsp.readFile(filePath, "utf8"), fsp.stat(filePath)]);
  const parsed = matter(raw);
  const d = parsed.data as Record<string, unknown>;
  const slug = path.basename(filePath, ".md");
  const topic = normalizeInterviewTopic(d.topic);
  const order = Number(d.order);
  return {
    slug,
    title: str(d.title) ?? slug,
    topic,
    kind: normalizeInterviewKind(d.kind, topic),
    difficulty: normalizeInterviewDifficulty(d.difficulty),
    tags: normalizeTags(d.tags),
    spokenAnswer: str(d.spokenAnswer) ?? "",
    leetcodeUrl: str(d.leetcodeUrl),
    complexity: str(d.complexity),
    order: Number.isFinite(order) ? order : 0,
    createdAt: normalizeDate(d.createdAt, stat.birthtime),
    updatedAt: normalizeDate(d.updatedAt, stat.mtime),
    content: parsed.content.trimStart(),
  };
}

export async function listInterviewQuestions(): Promise<InterviewQuestionMeta[]> {
  const db = await getD1();
  if (db) return sortQuestions(await d1ListInterviewQuestions(db));

  if (!fs.existsSync(INTERVIEW_DIR)) return [];
  const entries = await fsp.readdir(INTERVIEW_DIR, { withFileTypes: true });
  const files = entries
    .filter((e) => e.isFile() && e.name.endsWith(".md"))
    .map((e) => path.join(INTERVIEW_DIR, e.name));
  const questions = await Promise.all(files.map(parseQuestionFile));
  return sortQuestions(questions.map(({ content: _omit, ...meta }) => meta));
}

export async function getInterviewQuestion(slug: string): Promise<InterviewQuestion | null> {
  const valid = assertValidSlug(slug);
  const db = await getD1();
  if (db) return d1GetInterviewQuestion(db, valid);

  const filePath = path.join(INTERVIEW_DIR, `${valid}.md`);
  if (!fs.existsSync(filePath)) return null;
  return parseQuestionFile(filePath);
}

async function slugExists(slug: string): Promise<boolean> {
  const db = await getD1();
  if (db) return d1InterviewSlugExists(db, slug);
  return fs.existsSync(path.join(INTERVIEW_DIR, `${slug}.md`));
}

async function resolveUniqueSlug(base: string, exclude?: string): Promise<string> {
  let candidate = base;
  let counter = 2;
  while (candidate !== exclude && (await slugExists(candidate))) {
    candidate = `${base}-${counter}`;
    counter += 1;
  }
  return candidate;
}

export async function saveInterviewQuestion(
  input: InterviewQuestionInput
): Promise<InterviewQuestion> {
  const title = input.title?.trim();
  if (!title) throw new ValidationError("Question title is required.");

  const db = await getD1();
  if (!db && isReadOnlyMode()) {
    throw new ReadOnlyModeError(
      "Filesystem writes are disabled in read-only deployment mode."
    );
  }

  const previousSlug = input.previousSlug ? assertValidSlug(input.previousSlug) : undefined;
  const requested = slugify(input.slug?.trim() || title);
  const existing = previousSlug ? await getInterviewQuestion(previousSlug) : null;
  if (previousSlug && !existing) {
    throw new NotFoundError(`Question "${previousSlug}" not found.`);
  }
  const slug = await resolveUniqueSlug(requested, previousSlug);

  const now = new Date().toISOString();
  const topic = normalizeInterviewTopic(input.topic);
  const order = Number(input.order);
  const question: InterviewQuestion = {
    slug,
    title,
    topic,
    kind: normalizeInterviewKind(input.kind, topic),
    difficulty: normalizeInterviewDifficulty(input.difficulty),
    tags: normalizeTags(input.tags),
    spokenAnswer: input.spokenAnswer?.trim() ?? "",
    leetcodeUrl: str(input.leetcodeUrl),
    complexity: str(input.complexity),
    order: Number.isFinite(order) ? order : existing?.order ?? 100,
    createdAt: existing?.createdAt ?? now,
    updatedAt: now,
    content: input.content ?? "",
  };

  if (db) {
    await d1UpsertInterviewQuestion(db, question, previousSlug);
    return question;
  }

  await fsp.mkdir(INTERVIEW_DIR, { recursive: true });
  const frontmatter: Record<string, unknown> = {
    title: question.title,
    topic: question.topic,
    kind: question.kind,
    difficulty: question.difficulty,
    tags: question.tags,
    order: question.order,
    spokenAnswer: question.spokenAnswer,
    leetcodeUrl: question.leetcodeUrl,
    complexity: question.complexity,
    createdAt: question.createdAt,
    updatedAt: question.updatedAt,
  };
  for (const key of Object.keys(frontmatter)) {
    if (frontmatter[key] === undefined) delete frontmatter[key];
  }
  const body = question.content.endsWith("\n") ? question.content : `${question.content}\n`;
  await fsp.writeFile(
    path.join(INTERVIEW_DIR, `${slug}.md`),
    matter.stringify(body, frontmatter),
    "utf8"
  );
  if (previousSlug && previousSlug !== slug) {
    const prevPath = path.join(INTERVIEW_DIR, `${previousSlug}.md`);
    if (fs.existsSync(prevPath)) await fsp.unlink(prevPath);
  }
  return question;
}

export async function deleteInterviewQuestion(slug: string): Promise<void> {
  const valid = assertValidSlug(slug);
  const db = await getD1();
  if (db) {
    const deleted = await d1DeleteInterviewQuestion(db, valid);
    if (!deleted) throw new NotFoundError(`Question "${valid}" not found.`);
    return;
  }
  if (isReadOnlyMode()) {
    throw new ReadOnlyModeError("Filesystem writes are disabled in read-only deployment mode.");
  }
  const filePath = path.join(INTERVIEW_DIR, `${valid}.md`);
  if (!fs.existsSync(filePath)) throw new NotFoundError(`Question "${valid}" not found.`);
  await fsp.unlink(filePath);
}
