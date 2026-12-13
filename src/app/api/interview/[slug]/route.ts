import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { requireAdmin } from "@/lib/admin-auth";
import {
  deleteInterviewQuestion,
  getInterviewQuestion,
  saveInterviewQuestion,
  setInterviewQuestionStatus,
} from "@/lib/interview-store";
import type { InterviewQuestionInput } from "@/lib/types";

export const dynamic = "force-dynamic";

type Ctx = { params: Promise<{ slug: string }> };

export async function GET(request: NextRequest, { params }: Ctx) {
  try {
    const { slug } = await params;
    const question = await getInterviewQuestion(slug);
    if (question?.status === "draft" && (await requireAdmin(request))) {
      return NextResponse.json({ error: "Question not found" }, { status: 404 });
    }
    if (!question) {
      return NextResponse.json({ error: "Question not found" }, { status: 404 });
    }
    return NextResponse.json({ question });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(request: NextRequest, { params }: Ctx) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const { slug } = await params;
    const body = (await request.json()) as InterviewQuestionInput;
    const question = await saveInterviewQuestion({
      ...body,
      previousSlug: slug,
      slug: body.slug ?? slug,
    });
    return NextResponse.json({ question });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function DELETE(request: NextRequest, { params }: Ctx) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const { slug } = await params;
    await deleteInterviewQuestion(slug);
    return NextResponse.json({ deleted: true, slug });
  } catch (error) {
    return handleApiError(error);
  }
}

/** Publish / unpublish: `{ "status": "published" | "draft" }`. */
export async function PATCH(request: NextRequest, { params }: Ctx) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const { slug } = await params;
    const body = (await request.json()) as { status?: string };
    const status = body.status === "draft" ? "draft" : "published";
    const question = await setInterviewQuestionStatus(slug, status);
    return NextResponse.json({ question });
  } catch (error) {
    return handleApiError(error);
  }
}
