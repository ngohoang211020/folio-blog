import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import {
  SESSION_COOKIE_NAME,
  getAccountBySessionToken,
  upsertAccountProgress,
  type UpsertProgressInput,
} from "@/lib/accounts";
import { logActivitySafe } from "@/lib/user-activity";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const token = request.cookies.get(SESSION_COOKIE_NAME)?.value;
    const user = await getAccountBySessionToken(token);
    if (!user) {
      return NextResponse.json({ error: "Authentication required" }, { status: 401 });
    }
    return NextResponse.json({ progress: user.progress });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(request: NextRequest) {
  try {
    const token = request.cookies.get(SESSION_COOKIE_NAME)?.value;
    const user = await getAccountBySessionToken(token);
    if (!user) {
      return NextResponse.json({ error: "Authentication required" }, { status: 401 });
    }
    const body = (await request.json()) as UpsertProgressInput;
    const prev = user.progress?.[body.key];
    const result = await upsertAccountProgress(user.id, body);

    // Dashboard activity: first open of the day, and the moment it becomes "read".
    const type = result.entry.type;
    const today = new Date().toISOString().slice(0, 10);
    if (!prev || prev.lastReadAt.slice(0, 10) !== today) {
      await logActivitySafe(user.id, type === "chapter" ? "chapter_view" : "post_view", body.key);
    }
    if (result.entry.completed && !prev?.completed) {
      await logActivitySafe(user.id, type === "chapter" ? "chapter_read" : "post_read", body.key);
    }
    return NextResponse.json(result);
  } catch (error) {
    return handleApiError(error);
  }
}
