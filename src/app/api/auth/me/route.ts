import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { SESSION_COOKIE_NAME, getAccountBySessionToken } from "@/lib/accounts";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const token = request.cookies.get(SESSION_COOKIE_NAME)?.value;
    const user = await getAccountBySessionToken(token);
    return NextResponse.json({ user });
  } catch (error) {
    return handleApiError(error);
  }
}
