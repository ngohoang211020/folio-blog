import type { NextRequest } from "next/server";
import { SESSION_COOKIE_NAME, getAccountBySessionToken } from "./accounts";

/** The signed-in account for an API request, or null. */
export async function getRequestUser(request: NextRequest) {
  return getAccountBySessionToken(request.cookies.get(SESSION_COOKIE_NAME)?.value);
}
