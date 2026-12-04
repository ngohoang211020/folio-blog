import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { getCategories, isReadOnlyMode } from "@/lib/content-fs";
import { getRadarConfig, isRadarRunning, saveRadarConfig } from "@/lib/radar-engine";
import type { RadarConfig } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET() {
  try {
    const [config, categories] = await Promise.all([
      getRadarConfig(),
      getCategories(),
    ]);
    return NextResponse.json({
      config,
      categories,
      readOnly: isReadOnlyMode(),
      running: isRadarRunning(),
    });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(request: NextRequest) {
  try {
    const body = (await request.json()) as Partial<
      Pick<
        RadarConfig,
        "enabled" | "intervalMinutes" | "autoPublish" | "maxPostsPerRun" | "topics" | "sources"
      >
    >;
    const config = await saveRadarConfig(body);
    return NextResponse.json({ config });
  } catch (error) {
    return handleApiError(error);
  }
}
