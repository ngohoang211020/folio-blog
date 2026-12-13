import { isReadOnlyMode } from "./content-fs";
import { runInterviewRadarIfDue } from "./interview-radar";
import { getRadarConfig, runRadarFetch } from "./radar-engine";

declare global {
  var __folioRadarTimer: ReturnType<typeof setInterval> | undefined;
  var __folioRadarBootTimer: ReturnType<typeof setTimeout> | undefined;
}

const POLL_CHECK_MS = 5 * 60 * 1000; // Check every 5 minutes if nextRunAt has elapsed

async function checkAndRunIfDue(): Promise<void> {
  if (isReadOnlyMode()) return;
  try {
    const config = await getRadarConfig();
    const nextDue = config.nextRunAt ? new Date(config.nextRunAt).getTime() : 0;
    if (config.enabled && (!nextDue || Date.now() >= nextDue)) {
      await runRadarFetch("interval");
    }
  } catch {
    // Non-fatal background check
  }
  try {
    await runInterviewRadarIfDue("interval");
  } catch {
    // Non-fatal background check
  }
}

export function startRadarScheduler(): void {
  if (process.env.NEXT_PHASE === "phase-production-build") return;
  if (isReadOnlyMode()) return;
  if (globalThis.__folioRadarTimer) return;

  // Non-blocking check 20s after boot so cold start stays instant
  globalThis.__folioRadarBootTimer = setTimeout(() => {
    void checkAndRunIfDue();
  }, 20_000);
  globalThis.__folioRadarBootTimer.unref?.();

  globalThis.__folioRadarTimer = setInterval(() => {
    void checkAndRunIfDue();
  }, POLL_CHECK_MS);
  globalThis.__folioRadarTimer.unref?.();
}
