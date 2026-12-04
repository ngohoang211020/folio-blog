import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { deleteChapter, getChapter, saveChapter } from "@/lib/content-fs";
import type { ChapterInput } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(
  _request: NextRequest,
  { params }: { params: Promise<{ bookSlug: string; chapterSlug: string }> }
) {
  try {
    const { bookSlug, chapterSlug } = await params;
    const chapter = await getChapter(bookSlug, chapterSlug);
    if (!chapter) {
      return NextResponse.json({ error: "Chapter not found" }, { status: 404 });
    }
    return NextResponse.json({ chapter });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(
  request: NextRequest,
  { params }: { params: Promise<{ bookSlug: string; chapterSlug: string }> }
) {
  try {
    const { bookSlug, chapterSlug } = await params;
    const body = (await request.json()) as ChapterInput;
    const chapter = await saveChapter(bookSlug, {
      ...body,
      previousSlug: chapterSlug,
      slug: body.slug ?? chapterSlug,
    });
    return NextResponse.json({ chapter });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function DELETE(
  _request: NextRequest,
  { params }: { params: Promise<{ bookSlug: string; chapterSlug: string }> }
) {
  try {
    const { bookSlug, chapterSlug } = await params;
    await deleteChapter(bookSlug, chapterSlug);
    return NextResponse.json({ deleted: true, bookSlug, chapterSlug });
  } catch (error) {
    return handleApiError(error);
  }
}
