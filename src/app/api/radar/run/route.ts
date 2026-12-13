import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { hasCronSecret, requireAdmin } from "@/lib/admin-auth";
import { runRadarFetch } from "@/lib/radar-engine";

export const dynamic = "force-dynamic";

/**
 * Manual Topic Radar run. Allowed for the site owner (session cookie) or an
 * external cron sending `Authorization: Bearer $RADAR_CRON_SECRET`.
 * The built-in Workers cron calls runRadarFetch directly and does not use this.
 */
export async function POST(request: NextRequest) {
  try {
    const cron = await hasCronSecret(request);
    if (!cron) {
      const denied = await requireAdmin(request);
      if (denied) return denied;
    }
    const result = await runRadarFetch(cron ? "cron" : "manual");
    return NextResponse.json(result);
  } catch (error) {
    return handleApiError(error);
  }
}

/** External cron trigger (GET). Requires RADAR_CRON_SECRET to be set and sent. */
export async function GET(request: NextRequest) {
  try {
    if (!(await hasCronSecret(request))) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    const result = await runRadarFetch("cron");
    return NextResponse.json(result);
  } catch (error) {
    return handleApiError(error);
  }
}
