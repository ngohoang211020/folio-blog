import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { requireAdmin } from "@/lib/admin-auth";
import { runInterviewRadar } from "@/lib/interview-radar";

export const dynamic = "force-dynamic";

/** "Scan now" from the Inbox page. Scheduled runs go through the cron/scheduler. */
export async function POST(request: NextRequest) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const run = await runInterviewRadar("manual");
    return NextResponse.json({ run });
  } catch (error) {
    return handleApiError(error);
  }
}
