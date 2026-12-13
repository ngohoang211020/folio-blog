import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { getRequestUser } from "@/lib/session-user";
import { getInterviewMarks, importInterviewMarks, setInterviewMark } from "@/lib/user-activity";
import type { InterviewMark } from "@/lib/types";

export const dynamic = "force-dynamic";

const unauthorized = () =>
  NextResponse.json({ error: "Sign in to track your progress" }, { status: 401 });

function flatten(entries: Awaited<ReturnType<typeof getInterviewMarks>>) {
  return Object.fromEntries(Object.entries(entries).map(([slug, e]) => [slug, e.mark]));
}

/** The signed-in user's known/review marks: `{ marks: { [slug]: "known" | "review" } }`. */
export async function GET(request: NextRequest) {
  try {
    const user = await getRequestUser(request);
    if (!user) return unauthorized();
    return NextResponse.json({ marks: flatten(await getInterviewMarks(user.id)) });
  } catch (error) {
    return handleApiError(error);
  }
}

/** Set one mark: `{ slug, mark: "known" | "review" | null }`. */
export async function PUT(request: NextRequest) {
  try {
    const user = await getRequestUser(request);
    if (!user) return unauthorized();
    const body = (await request.json()) as { slug?: string; mark?: InterviewMark | null };
    await setInterviewMark(user.id, String(body.slug ?? ""), body.mark ?? null);
    return NextResponse.json({ ok: true });
  } catch (error) {
    return handleApiError(error);
  }
}

/** Import marks made on this browser before signing in: `{ marks: {...} }`. */
export async function POST(request: NextRequest) {
  try {
    const user = await getRequestUser(request);
    if (!user) return unauthorized();
    const body = (await request.json()) as { marks?: Record<string, unknown> };
    const imported = await importInterviewMarks(user.id, body.marks ?? {});
    return NextResponse.json({ imported, marks: flatten(await getInterviewMarks(user.id)) });
  } catch (error) {
    return handleApiError(error);
  }
}
