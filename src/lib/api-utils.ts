import { NextResponse } from "next/server";
import { NotFoundError, ReadOnlyModeError, ValidationError } from "./content-fs";

export function handleApiError(error: unknown): NextResponse {
  if (error instanceof ReadOnlyModeError) {
    return NextResponse.json({ error: error.message, readOnly: true }, { status: 403 });
  }
  if (error instanceof ValidationError) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }
  if (error instanceof NotFoundError) {
    return NextResponse.json({ error: error.message }, { status: 404 });
  }
  console.error("[API Error]", error);
  const message = error instanceof Error ? error.message : "Internal server error";
  return NextResponse.json({ error: message }, { status: 500 });
}
