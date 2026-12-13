import type { D1Database } from "./cf-env";
import {
  normalizeInterviewDifficulty,
  normalizeInterviewKind,
  normalizeInterviewTopic,
} from "./interview-topics";
import type { InterviewQuestion, InterviewQuestionMeta } from "./types";

export interface InterviewRow {
  slug: string;
  title: string;
  topic: string;
  kind: string;
  difficulty: string;
  tags_json: string;
  spoken_answer: string;
  leetcode_url: string | null;
  complexity: string | null;
  sort_order: number;
  created_at: string;
  updated_at: string;
  content?: string;
}

const META_COLUMNS =
  "slug, title, topic, kind, difficulty, tags_json, spoken_answer, leetcode_url, complexity, sort_order, created_at, updated_at";

function parseTags(raw: string | null | undefined): string[] {
  if (!raw) return [];
  try {
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed.map((t) => String(t)) : [];
  } catch {
    return [];
  }
}

function rowToMeta(row: InterviewRow): InterviewQuestionMeta {
  const topic = normalizeInterviewTopic(row.topic);
  return {
    slug: row.slug,
    title: row.title,
    topic,
    kind: normalizeInterviewKind(row.kind, topic),
    difficulty: normalizeInterviewDifficulty(row.difficulty),
    tags: parseTags(row.tags_json),
    spokenAnswer: row.spoken_answer ?? "",
    leetcodeUrl: row.leetcode_url ?? undefined,
    complexity: row.complexity ?? undefined,
    order: Number(row.sort_order) || 0,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export async function d1ListInterviewQuestions(db: D1Database): Promise<InterviewQuestionMeta[]> {
  const { results } = await db
    .prepare(`SELECT ${META_COLUMNS} FROM interview_questions ORDER BY topic, sort_order, title`)
    .all<InterviewRow>();
  return (results ?? []).map(rowToMeta);
}

export async function d1GetInterviewQuestion(
  db: D1Database,
  slug: string
): Promise<InterviewQuestion | null> {
  const row = await db
    .prepare(`SELECT ${META_COLUMNS}, content FROM interview_questions WHERE slug = ?`)
    .bind(slug)
    .first<InterviewRow>();
  if (!row) return null;
  return { ...rowToMeta(row), content: row.content ?? "" };
}

export async function d1InterviewSlugExists(db: D1Database, slug: string): Promise<boolean> {
  const row = await db
    .prepare("SELECT slug FROM interview_questions WHERE slug = ?")
    .bind(slug)
    .first<{ slug: string }>();
  return Boolean(row);
}

export async function d1UpsertInterviewQuestion(
  db: D1Database,
  q: InterviewQuestion,
  previousSlug?: string
): Promise<void> {
  const statements = [];
  if (previousSlug && previousSlug !== q.slug) {
    statements.push(
      db.prepare("DELETE FROM interview_questions WHERE slug = ?").bind(previousSlug)
    );
  }
  statements.push(
    db
      .prepare(
        `INSERT INTO interview_questions (${META_COLUMNS}, content)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(slug) DO UPDATE SET
           title = excluded.title, topic = excluded.topic, kind = excluded.kind,
           difficulty = excluded.difficulty, tags_json = excluded.tags_json,
           spoken_answer = excluded.spoken_answer, leetcode_url = excluded.leetcode_url,
           complexity = excluded.complexity, sort_order = excluded.sort_order,
           updated_at = excluded.updated_at, content = excluded.content`
      )
      .bind(
        q.slug,
        q.title,
        q.topic,
        q.kind,
        q.difficulty,
        JSON.stringify(q.tags),
        q.spokenAnswer,
        q.leetcodeUrl ?? null,
        q.complexity ?? null,
        q.order,
        q.createdAt,
        q.updatedAt,
        q.content
      )
  );
  await db.batch(statements);
}

export async function d1DeleteInterviewQuestion(db: D1Database, slug: string): Promise<boolean> {
  const exists = await d1InterviewSlugExists(db, slug);
  if (!exists) return false;
  await db.prepare("DELETE FROM interview_questions WHERE slug = ?").bind(slug).run();
  return true;
}
