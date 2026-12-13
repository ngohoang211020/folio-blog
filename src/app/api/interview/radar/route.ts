import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import {
  getInterviewRadarConfig,
  hasInterviewAiKey,
  isInterviewRadarRunning,
  saveInterviewRadarConfig,
  type InterviewRadarConfig,
} from "@/lib/interview-radar";

export const dynamic = "force-dynamic";

function publicConfig(config: InterviewRadarConfig) {
  const { seenUrls, ...rest } = config;
  return { ...rest, seenCount: seenUrls.length };
}

export async function GET() {
  try {
    const [config, aiConfigured] = await Promise.all([getInterviewRadarConfig(), hasInterviewAiKey()]);
    return NextResponse.json({
      config: publicConfig(config),
      aiConfigured,
      running: isInterviewRadarRunning(),
    });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(request: NextRequest) {
  try {
    const body = (await request.json()) as Partial<
      Pick<InterviewRadarConfig, "enabled" | "intervalMinutes" | "maxPerRun" | "useAi" | "sources">
    >;
    const config = await saveInterviewRadarConfig(body);
    return NextResponse.json({ config: publicConfig(config) });
  } catch (error) {
    return handleApiError(error);
  }
}
