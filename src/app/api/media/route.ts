import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { listMedia } from "@/lib/content-fs";
import type { MediaType } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const typeParam = request.nextUrl.searchParams.get("type");
    const filter: MediaType | "all" =
      typeParam === "image" || typeParam === "video" || typeParam === "pdf"
        ? typeParam
        : "all";
    const items = await listMedia(filter);
    return NextResponse.json({ items });
  } catch (error) {
    return handleApiError(error);
  }
}
