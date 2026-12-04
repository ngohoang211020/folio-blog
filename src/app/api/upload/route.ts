import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { saveUploadedFile } from "@/lib/content-fs";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  try {
    const formData = await request.formData();
    const file = formData.get("file");

    if (!(file instanceof File)) {
      return NextResponse.json(
        { error: "Missing 'file' field in multipart form data." },
        { status: 400 }
      );
    }

    const title = formData.get("title");
    const category = formData.get("category");
    const description = formData.get("description");

    const item = await saveUploadedFile(file, {
      title: typeof title === "string" ? title : undefined,
      category: typeof category === "string" ? category : undefined,
      description: typeof description === "string" ? description : undefined,
    });

    return NextResponse.json(item, { status: 201 });
  } catch (error) {
    return handleApiError(error);
  }
}
