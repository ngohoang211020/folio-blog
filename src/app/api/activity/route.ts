import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { getRequestUser } from "@/lib/session-user";
import { logActivity } from "@/lib/user-activity";

export const dynamic = "force-dynamic";

/** Client-side events that have no server write of their own (practice mode). */
export async function POST(request: NextRequest) {
  try {
    const user = await getRequestUser(request);
    if (!user) return NextResponse.json({ error: "Authentication required" }, { status: 401 });
    const body = (await request.json()) as { kind?: string; ref?: string; detail?: string };
    if (body.kind !== "interview_practice") {
      return NextResponse.json({ error: "Unsupported activity" }, { status: 400 });
    }
    await logActivity(user.id, "interview_practice", String(body.ref ?? ""), body.detail?.slice(0, 20));
    return NextResponse.json({ ok: true });
  } catch (error) {
    return handleApiError(error);
  }
}
