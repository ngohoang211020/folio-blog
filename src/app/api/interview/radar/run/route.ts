import { NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { runInterviewRadar } from "@/lib/interview-radar";

export const dynamic = "force-dynamic";

/** "Scan now" from the Inbox page. Scheduled runs go through the cron/scheduler. */
export async function POST() {
  try {
    const run = await runInterviewRadar("manual");
    return NextResponse.json({ run });
  } catch (error) {
    return handleApiError(error);
  }
}
