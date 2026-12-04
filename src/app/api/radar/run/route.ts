import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { runRadarFetch } from "@/lib/radar-engine";

export const dynamic = "force-dynamic";

function isAuthorizedCron(request: NextRequest): boolean {
  const secret = process.env.RADAR_CRON_SECRET?.trim();
  if (!secret) return true;
  const auth = request.headers.get("authorization");
  if (auth === `Bearer ${secret}`) return true;
  if (request.nextUrl.searchParams.get("secret") === secret) return true;
  return false;
}

export async function POST(request: NextRequest) {
  try {
    const hasSecretHeader = Boolean(request.headers.get("authorization"));
    if (process.env.RADAR_CRON_SECRET && hasSecretHeader && !isAuthorizedCron(request)) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    const trigger = hasSecretHeader ? "cron" : "manual";
    const result = await runRadarFetch(trigger);
    return NextResponse.json(result);
  } catch (error) {
    return handleApiError(error);
  }
}

export async function GET(request: NextRequest) {
  try {
    if (!isAuthorizedCron(request)) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    const result = await runRadarFetch("cron");
    return NextResponse.json(result);
  } catch (error) {
    return handleApiError(error);
  }
}
