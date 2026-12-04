import { NextResponse } from "next/server";
import { getCategories, isReadOnlyMode } from "@/lib/content-fs";
import { SITE_CONFIG } from "@/lib/site-config";

export const dynamic = "force-dynamic";

export async function GET() {
  const categories = await getCategories();
  return NextResponse.json({
    ...SITE_CONFIG,
    readOnly: isReadOnlyMode(),
    categories,
  });
}
