export async function register() {
  const isWorkers =
    typeof navigator !== "undefined" &&
    navigator.userAgent === "Cloudflare-Workers";
  if (!isWorkers && process.env.NEXT_RUNTIME === "nodejs") {
    const { startRadarScheduler } = await import("@/lib/radar-scheduler");
    startRadarScheduler();
  }
}
