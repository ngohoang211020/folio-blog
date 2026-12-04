#!/usr/bin/env node

const baseUrl = (process.env.FOLIO_URL || "http://localhost:3000").replace(/\/$/, "");
const secret = process.env.RADAR_CRON_SECRET?.trim();

const headers = { "Content-Type": "application/json" };
if (secret) {
  headers.Authorization = `Bearer ${secret}`;
}

try {
  const res = await fetch(`${baseUrl}/api/radar/run`, {
    method: "POST",
    headers,
    signal: AbortSignal.timeout(30_000),
  });
  const text = await res.text();
  if (!res.ok) {
    console.error(`[folio-radar] HTTP ${res.status}: ${text}`);
    process.exit(1);
  }
  const data = JSON.parse(text);
  const run = data.run || {};
  console.log(
    JSON.stringify(
      {
        status: "ok",
        fetchedCount: run.fetchedCount ?? 0,
        addedCount: run.addedCount ?? 0,
        skippedCount: run.skippedCount ?? 0,
        addedSlugs: run.addedSlugs ?? [],
        errors: run.errors ?? [],
      },
      null,
      2
    )
  );
} catch (err) {
  console.error("[folio-radar] Failed:", err instanceof Error ? err.message : err);
  process.exit(1);
}
