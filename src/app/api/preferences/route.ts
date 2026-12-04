import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import {
  SESSION_COOKIE_NAME,
  getAccountBySessionToken,
  updateAccountPreferences,
} from "@/lib/accounts";
import type { ReaderPreferences } from "@/lib/types";

export const dynamic = "force-dynamic";

export async function PUT(request: NextRequest) {
  try {
    const token = request.cookies.get(SESSION_COOKIE_NAME)?.value;
    const user = await getAccountBySessionToken(token);
    if (!user) {
      return NextResponse.json({ error: "Authentication required" }, { status: 401 });
    }
    const body = (await request.json()) as Partial<ReaderPreferences>;
    const preferences = await updateAccountPreferences(user.id, body);
    return NextResponse.json({ preferences });
  } catch (error) {
    return handleApiError(error);
  }
}
