import { NextRequest, NextResponse } from "next/server";
import { buildSessionCookieOptions } from "@/lib/accounts";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  const response = NextResponse.json({ ok: true });
  response.cookies.set({
    ...buildSessionCookieOptions(request, true),
    value: "",
  });
  return response;
}
