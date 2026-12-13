import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { listInterviewQuestions, saveInterviewQuestion } from "@/lib/interview-store";
import type { InterviewQuestionInput } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const raw = request.nextUrl.searchParams.get("status");
    const status = raw === "draft" || raw === "all" ? raw : "published";
    const questions = await listInterviewQuestions({ status });
    return NextResponse.json({ questions });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function POST(request: NextRequest) {
  try {
    const body = (await request.json()) as InterviewQuestionInput;
    const question = await saveInterviewQuestion({ ...body, previousSlug: undefined });
    return NextResponse.json({ question }, { status: 201 });
  } catch (error) {
    return handleApiError(error);
  }
}
