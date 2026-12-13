import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import {
  buildSessionCookieOptions,
  createSessionToken,
  registerUser,
  withAdminFlag,
} from "@/lib/accounts";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  try {
    const body = (await request.json()) as {
      username: string;
      password: string;
      displayName?: string;
    };
    const user = await registerUser(body);
    const token = await createSessionToken(user.id);
    const response = NextResponse.json({ user: await withAdminFlag(user) }, { status: 201 });
    response.cookies.set({
      ...buildSessionCookieOptions(request),
      value: token,
    });
    return response;
  } catch (error) {
    return handleApiError(error);
  }
}
