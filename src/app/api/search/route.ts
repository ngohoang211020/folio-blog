import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { searchAllContent } from "@/lib/content-fs";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const q = request.nextUrl.searchParams.get("q") ?? "";
    const results = await searchAllContent(q);
    return NextResponse.json({ results });
  } catch (error) {
    return handleApiError(error);
  }
}
