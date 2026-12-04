import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { getAllPosts, savePost } from "@/lib/content-fs";
import type { PostInput, PostStatus } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const sp = request.nextUrl.searchParams;
    const category = sp.get("category") ?? undefined;
    const tag = sp.get("tag") ?? undefined;
    const statusParam = sp.get("status");
    const status =
      statusParam === "published" || statusParam === "draft" || statusParam === "all"
        ? (statusParam as PostStatus | "all")
        : undefined;
    const includeDrafts = sp.get("includeDrafts") === "true" || status === "all" || status === "draft";
    const query = sp.get("q") ?? undefined;

    const posts = await getAllPosts({ category, tag, status, includeDrafts, query });
    return NextResponse.json({ posts });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function POST(request: NextRequest) {
  try {
    const body = (await request.json()) as PostInput;
    const post = await savePost(body);
    return NextResponse.json({ post }, { status: 201 });
  } catch (error) {
    return handleApiError(error);
  }
}
