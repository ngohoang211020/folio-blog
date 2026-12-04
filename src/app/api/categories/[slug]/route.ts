import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { deleteCategory } from "@/lib/content-fs";

export const dynamic = "force-dynamic";

export async function DELETE(
  _request: NextRequest,
  { params }: { params: Promise<{ slug: string }> }
) {
  try {
    const { slug } = await params;
    await deleteCategory(slug);
    return NextResponse.json({ deleted: true, slug });
  } catch (error) {
    return handleApiError(error);
  }
}
