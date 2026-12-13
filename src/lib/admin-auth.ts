import { NextRequest, NextResponse } from "next/server";
import { SESSION_COOKIE_NAME, getAccountBySessionToken, isAdminAccount } from "./accounts";
import { getCfEnvVar } from "./cf-env";

/**
 * Guard for admin-only API routes. Returns a 401/403 response to send back,
 * or null when the request may proceed.
 *
 *   const denied = await requireAdmin(request);
 *   if (denied) return denied;
 */
export async function requireAdmin(request: NextRequest): Promise<NextResponse | null> {
  const token = request.cookies.get(SESSION_COOKIE_NAME)?.value;
  const account = await getAccountBySessionToken(token);
  if (!account) {
    return NextResponse.json({ error: "Authentication required" }, { status: 401 });
  }
  if (!(await isAdminAccount(account))) {
    return NextResponse.json({ error: "Only the site owner can do this" }, { status: 403 });
  }
  return null;
}

/**
 * True when the request carries the external-cron secret
 * (`Authorization: Bearer $RADAR_CRON_SECRET`). Never true when the secret is unset.
 */
export async function hasCronSecret(request: NextRequest): Promise<boolean> {
  const secret = await getCfEnvVar("RADAR_CRON_SECRET");
  if (!secret) return false;
  return request.headers.get("authorization") === `Bearer ${secret}`;
}

/** Admin session or valid cron secret. */
export async function requireAdminOrCron(request: NextRequest): Promise<NextResponse | null> {
  if (await hasCronSecret(request)) return null;
  return requireAdmin(request);
}
