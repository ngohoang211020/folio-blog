import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { saveChapter } from "@/lib/content-fs";
import type { ChapterInput } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function POST(
  request: NextRequest,
  { params }: { params: Promise<{ bookSlug: string }> }
) {
  try {
    const { bookSlug } = await params;
    const body = (await request.json()) as ChapterInput;
    const chapter = await saveChapter(bookSlug, body);
    return NextResponse.json({ chapter }, { status: 201 });
  } catch (error) {
    return handleApiError(error);
  }
}
