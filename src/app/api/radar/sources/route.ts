import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { requireAdmin } from "@/lib/admin-auth";
import { addCustomRadarSource, removeRadarSource } from "@/lib/radar-engine";
import type { RadarSourceType } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const body = (await request.json()) as {
      name: string;
      url: string;
      type?: RadarSourceType;
      defaultCategory?: string;
    };
    const config = await addCustomRadarSource({
      name: body.name,
      url: body.url,
      type: body.type,
      defaultCategory: body.defaultCategory ?? "backend",
    });
    return NextResponse.json({ config }, { status: 201 });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function DELETE(request: NextRequest) {
  try {
    const denied = await requireAdmin(request);
    if (denied) return denied;
    const id = request.nextUrl.searchParams.get("id");
    if (!id) {
      return NextResponse.json({ error: "Missing source id" }, { status: 400 });
    }
    const config = await removeRadarSource(id);
    return NextResponse.json({ config });
  } catch (error) {
    return handleApiError(error);
  }
}
