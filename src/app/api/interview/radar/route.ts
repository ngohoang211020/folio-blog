import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { requireAdmin } from "@/lib/admin-auth";
import {
  getInterviewRadarConfig,
  getInterviewAiProvider,
  isInterviewRadarRunning,
  saveInterviewRadarConfig,
  type InterviewRadarConfig,
} from "@/lib/interview-radar";

export const dynamic = "force-dynamic";

function publicConfig(config: InterviewRadarConfig) {
  const { seenUrls, ...rest } = config;
  return { ...rest, seenCount: seenUrls.length };
}

export async function GET(request: NextRequest) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const [config, aiProvider] = await Promise.all([getInterviewRadarConfig(), getInterviewAiProvider()]);
    return NextResponse.json({
      config: publicConfig(config),
      aiProvider,
      aiConfigured: Boolean(aiProvider),
      running: isInterviewRadarRunning(),
    });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(request: NextRequest) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const body = (await request.json()) as Partial<
      Pick<InterviewRadarConfig, "enabled" | "intervalMinutes" | "maxPerRun" | "useAi" | "sources">
    >;
    const config = await saveInterviewRadarConfig(body);
    return NextResponse.json({ config: publicConfig(config) });
  } catch (error) {
    return handleApiError(error);
  }
}
