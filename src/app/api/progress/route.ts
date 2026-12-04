import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import {
  SESSION_COOKIE_NAME,
  getAccountBySessionToken,
  upsertAccountProgress,
  type UpsertProgressInput,
} from "@/lib/accounts";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  try {
    const token = request.cookies.get(SESSION_COOKIE_NAME)?.value;
    const user = await getAccountBySessionToken(token);
    if (!user) {
      return NextResponse.json({ error: "Authentication required" }, { status: 401 });
    }
    return NextResponse.json({ progress: user.progress });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PUT(request: NextRequest) {
  try {
    const token = request.cookies.get(SESSION_COOKIE_NAME)?.value;
    const user = await getAccountBySessionToken(token);
    if (!user) {
      return NextResponse.json({ error: "Authentication required" }, { status: 401 });
    }
    const body = (await request.json()) as UpsertProgressInput;
    const result = await upsertAccountProgress(user.id, body);
    return NextResponse.json(result);
  } catch (error) {
    return handleApiError(error);
  }
}
