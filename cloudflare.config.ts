import { bindings, defineConfig, defineWorker, triggers } from "cf/config";

export default defineConfig({
  accountId: "4157d96a46e92b6a9504b1b19fc0fcda",
  worker: defineWorker({
    name: "folio-blog",
    entrypoint: "./worker/index.ts",
    compatibilityDate: "2026-12-04",
    compatibilityFlags: ["nodejs_compat"],
    observability: {
      enabled: true,
      traces: {
        enabled: true,
      },
    },
    triggers: [triggers.scheduled({ schedule: "0 */6 * * *" })],
    assets: {
      htmlHandling: "none",
      notFoundHandling: "none",
      runWorkerFirst: [
        "/*",
        "!/_next/static/*",
        "!/*/_next/static/*",
        "!/media/*",
        "!/icons/*",
        "!/sw.js",
        "!/pdf.worker.min.mjs",
      ],
    },
    env: {
      ASSETS: bindings.assets(),
      DB: bindings.d1({
        name: "folio-blog-db",
        id: "5ccc509b-dd73-4bf9-b75f-563624e54712",
      }),
    },
  }),
});
