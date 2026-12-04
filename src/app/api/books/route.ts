import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { createBook, getAllBooks } from "@/lib/content-fs";
import type { BookInput } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const sp = request.nextUrl.searchParams;
    const category = sp.get("category") ?? undefined;
    const includeDrafts = sp.get("includeDrafts") === "true";
    const books = await getAllBooks({ category, includeDrafts });
    return NextResponse.json({ books });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function POST(request: NextRequest) {
  try {
    const body = (await request.json()) as BookInput;
    const book = await createBook(body);
    return NextResponse.json({ book }, { status: 201 });
  } catch (error) {
    return handleApiError(error);
  }
}
