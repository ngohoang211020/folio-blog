import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import { getD1 } from "./cf-env";
import { CONTENT_DIR, ValidationError, isReadOnlyMode } from "./content-fs";
import type { InterviewMark } from "./types";

/**
 * Per-account interview marks (known / review) and an activity log that feeds
 * the personal dashboard. D1 tables `user_interview_marks` + `user_activity`
 * (migration 0006) when bound; otherwise one JSON file per user under
 * content/accounts/activity/ (gitignored with the rest of content/accounts).
 */

export type ActivityKind =
  | "post_view" //      opened a post (first time that day)
  | "post_read" //      finished / marked a post as read
  | "chapter_view"
  | "chapter_read"
  | "interview_mark" // ticked known / review on a question (ref = slug, detail = mark)
  | "interview_practice"; // revealed / graded a card in practice mode

export interface ActivityEvent {
  kind: ActivityKind;
  ref: string;
  detail?: string;
  at: string; // ISO timestamp
}

export interface InterviewMarkEntry {
  mark: InterviewMark;
  updatedAt: string;
}

const ACTIVITY_DIR = path.join(CONTENT_DIR, "accounts", "activity");
const MAX_FS_EVENTS = 5000;
const KINDS: ActivityKind[] = [
  "post_view",
  "post_read",
  "chapter_view",
  "chapter_read",
  "interview_mark",
  "interview_practice",
];

interface FsActivityFile {
  marks: Record<string, InterviewMarkEntry>;
  events: ActivityEvent[];
}

function assertSlug(slug: string): string {
  const clean = String(slug ?? "").trim();
  if (!clean || clean.length > 200 || !/^[a-z0-9][a-z0-9-_/:.]*$/i.test(clean) || clean.includes("..")) {
    throw new ValidationError("Invalid reference.");
  }
  return clean;
}

function fsPath(userId: string): string {
  if (!/^[a-z0-9_]+$/i.test(userId)) throw new ValidationError("Invalid user id.");
  return path.join(ACTIVITY_DIR, `${userId}.json`);
}

async function readFsFile(userId: string): Promise<FsActivityFile> {
  const file = fsPath(userId);
  if (!fs.existsSync(file)) return { marks: {}, events: [] };
  try {
    const parsed = JSON.parse(await fsp.readFile(file, "utf8")) as Partial<FsActivityFile>;
    return {
      marks: parsed.marks && typeof parsed.marks === "object" ? parsed.marks : {},
      events: Array.isArray(parsed.events) ? parsed.events : [],
    };
  } catch {
    return { marks: {}, events: [] };
  }
}

// Serialize FS writes per process so concurrent requests don't clobber the file.
let fsQueue: Promise<unknown> = Promise.resolve();
function mutateFs<T>(userId: string, fn: (data: FsActivityFile) => T): Promise<T> {
  const run = fsQueue.then(async () => {
    if (isReadOnlyMode()) throw new ValidationError("Filesystem writes are disabled in read-only mode.");
    const data = await readFsFile(userId);
    const result = fn(data);
    if (data.events.length > MAX_FS_EVENTS) data.events = data.events.slice(-MAX_FS_EVENTS);
    await fsp.mkdir(ACTIVITY_DIR, { recursive: true });
    await fsp.writeFile(fsPath(userId), JSON.stringify(data), "utf8");
    return result;
  });
  fsQueue = run.catch(() => undefined);
  return run;
}

// ---------------------------------------------------------------------------
// Interview marks
// ---------------------------------------------------------------------------

export async function getInterviewMarks(userId: string): Promise<Record<string, InterviewMarkEntry>> {
  const db = await getD1();
  if (db) {
    const { results } = await db
      .prepare("SELECT slug, mark, updated_at FROM user_interview_marks WHERE user_id = ?")
      .bind(userId)
      .all<{ slug: string; mark: string; updated_at: string }>();
    const out: Record<string, InterviewMarkEntry> = {};
    for (const r of results ?? []) {
      if (r.mark === "known" || r.mark === "review") out[r.slug] = { mark: r.mark, updatedAt: r.updated_at };
    }
    return out;
  }
  return (await readFsFile(userId)).marks;
}

/** Set or clear (mark = null) a question mark, and log it for the dashboard. */
export async function setInterviewMark(
  userId: string,
  slug: string,
  mark: InterviewMark | null
): Promise<void> {
  const clean = assertSlug(slug);
  if (mark !== null && mark !== "known" && mark !== "review") {
    throw new ValidationError("Mark must be known, review or null.");
  }
  const now = new Date().toISOString();
  const db = await getD1();
  if (db) {
    const stmts = [
      mark
        ? db
            .prepare(
              `INSERT INTO user_interview_marks (user_id, slug, mark, updated_at) VALUES (?, ?, ?, ?)
               ON CONFLICT(user_id, slug) DO UPDATE SET mark = excluded.mark, updated_at = excluded.updated_at`
            )
            .bind(userId, clean, mark, now)
        : db.prepare("DELETE FROM user_interview_marks WHERE user_id = ? AND slug = ?").bind(userId, clean),
    ];
    if (mark) {
      stmts.push(
        db
          .prepare(
            "INSERT INTO user_activity (user_id, kind, ref, detail, created_at) VALUES (?, 'interview_mark', ?, ?, ?)"
          )
          .bind(userId, clean, mark, now)
      );
    }
    await db.batch(stmts);
    return;
  }
  await mutateFs(userId, (data) => {
    if (mark) {
      data.marks[clean] = { mark, updatedAt: now };
      data.events.push({ kind: "interview_mark", ref: clean, detail: mark, at: now });
    } else {
      delete data.marks[clean];
    }
  });
}

/** One-time import of marks a user made before logging in (localStorage). Existing marks win. */
export async function importInterviewMarks(
  userId: string,
  marks: Record<string, unknown>
): Promise<number> {
  const existing = await getInterviewMarks(userId);
  let imported = 0;
  for (const [slug, mark] of Object.entries(marks).slice(0, 500)) {
    if (existing[slug] || (mark !== "known" && mark !== "review")) continue;
    try {
      await setInterviewMark(userId, slug, mark);
      imported += 1;
    } catch {
      // skip invalid slugs
    }
  }
  return imported;
}

// ---------------------------------------------------------------------------
// Activity log
// ---------------------------------------------------------------------------

export async function logActivity(
  userId: string,
  kind: ActivityKind,
  ref: string,
  detail?: string
): Promise<void> {
  if (!KINDS.includes(kind)) throw new ValidationError("Unknown activity kind.");
  const clean = assertSlug(ref);
  const now = new Date().toISOString();
  const db = await getD1();
  if (db) {
    await db
      .prepare("INSERT INTO user_activity (user_id, kind, ref, detail, created_at) VALUES (?, ?, ?, ?, ?)")
      .bind(userId, kind, clean, detail ?? null, now)
      .run();
    return;
  }
  await mutateFs(userId, (data) => {
    data.events.push({ kind, ref: clean, detail, at: now });
  });
}

/** Never let activity logging break the request that triggered it. */
export async function logActivitySafe(
  userId: string,
  kind: ActivityKind,
  ref: string,
  detail?: string
): Promise<void> {
  try {
    await logActivity(userId, kind, ref, detail);
  } catch (err) {
    console.error("[activity] log failed:", err);
  }
}

export async function getActivity(userId: string, sinceDays = 400): Promise<ActivityEvent[]> {
  const since = new Date(Date.now() - sinceDays * 86_400_000).toISOString();
  const db = await getD1();
  if (db) {
    const { results } = await db
      .prepare(
        `SELECT kind, ref, detail, created_at FROM user_activity
         WHERE user_id = ? AND created_at >= ? ORDER BY created_at ASC LIMIT 20000`
      )
      .bind(userId, since)
      .all<{ kind: ActivityKind; ref: string; detail: string | null; created_at: string }>();
    return (results ?? []).map((r) => ({
      kind: r.kind,
      ref: r.ref,
      detail: r.detail ?? undefined,
      at: r.created_at,
    }));
  }
  return (await readFsFile(userId)).events.filter((e) => e.at >= since);
}
