import type { Metadata } from "next";
import { OfflineFallbackClient } from "@/components/OfflineFallbackClient";

export const metadata: Metadata = {
  title: "Offline Mode",
};

export default function OfflinePage() {
  return <OfflineFallbackClient />;
}
