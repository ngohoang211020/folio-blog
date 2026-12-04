export async function register() {
  if (process.env.NEXT_RUNTIME === "nodejs") {
    const { startRadarScheduler } = await import("@/lib/radar-scheduler");
    startRadarScheduler();
  }
}
