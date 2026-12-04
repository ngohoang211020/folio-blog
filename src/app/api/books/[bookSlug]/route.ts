import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { deleteBook, getBookBySlug, updateBook } from "@/lib/content-fs";
import type { BookUpdateInput } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function GET(
  _request: NextRequest,
  { params }: { params: Promise<{ bookSlug: string }> }
) {
  try {
    const { bookSlug } = await params;
    const book = await getBookBySlug(bookSlug, true);
    if (!book) {
      return NextResponse.json({ error: "Book not found" }, { status: 404 });
    }
    return NextResponse.json({ book });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(
  request: NextRequest,
  { params }: { params: Promise<{ bookSlug: string }> }
) {
  try {
    const { bookSlug } = await params;
    const body = (await request.json()) as BookUpdateInput;
    const book = await updateBook(bookSlug, body);
    return NextResponse.json({ book });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function DELETE(
  _request: NextRequest,
  { params }: { params: Promise<{ bookSlug: string }> }
) {
  try {
    const { bookSlug } = await params;
    await deleteBook(bookSlug);
    return NextResponse.json({ deleted: true, bookSlug });
  } catch (error) {
    return handleApiError(error);
  }
}
