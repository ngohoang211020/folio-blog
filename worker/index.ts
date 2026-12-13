import handler from "vinext/server/fetch-handler";
import { runInterviewRadarIfDue } from "../src/lib/interview-radar";
import { runRadarFetch } from "../src/lib/radar-engine";

interface VinextHandler {
  fetch(request: Request, env: unknown, ctx: unknown): Promise<Response>;
}

export default {
  async fetch(request: Request, env: unknown, ctx: unknown): Promise<Response> {
    return (handler as VinextHandler).fetch(request, env, ctx);
  },
  async scheduled(
    _controller: unknown,
    _env: unknown,
    ctx: { waitUntil(promise: Promise<unknown>): void }
  ): Promise<void> {
    ctx.waitUntil(
      runRadarFetch("cron").catch((err) => {
        console.error("[Folio Radar Cron] failed:", err);
      })
    );
    ctx.waitUntil(
      runInterviewRadarIfDue("cron").catch((err) => {
        console.error("[Interview Radar Cron] failed:", err);
      })
    );
  },
};
