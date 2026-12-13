import type { Metadata } from "next";
import { isCurrentUserAdmin } from "@/lib/accounts";
import { getCategories, isReadOnlyMode } from "@/lib/content-fs";
import { getRadarConfig } from "@/lib/radar-engine";
import { RadarClient } from "@/components/RadarClient";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Topic Radar",
};

export default async function RadarPage() {
  const [config, categories] = await Promise.all([
    getRadarConfig(),
    getCategories(),
  ]);

  return (
    <RadarClient
      initialConfig={config}
      categories={categories}
      readOnly={isReadOnlyMode() || !(await isCurrentUserAdmin())}
    />
  );
}
