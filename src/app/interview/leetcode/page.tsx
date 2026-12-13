import type { Metadata } from "next";
import { isCurrentUserAdmin } from "@/lib/accounts";
import { isReadOnlyMode } from "@/lib/content-fs";
import { loadInterviewBank } from "@/lib/interview-store";
import { LeetcodeClient } from "@/components/interview/LeetcodeClient";
import { PLAYGROUND_SLUGS } from "@/lib/leetcode-playground";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "LeetCode Practice",
};

export default async function LeetcodePage({
  searchParams,
}: {
  searchParams: Promise<{ pattern?: string }>;
}) {
  const { pattern } = await searchParams;
  const { questions, draftCount } = await loadInterviewBank();
  const valid =
    pattern && questions.some((q) => q.kind === "coding" && q.tags.includes(pattern))
      ? pattern
      : undefined;
  return (
    <LeetcodeClient
      key={valid ?? "all"}
      questions={questions}
      pattern={valid}
      readOnly={isReadOnlyMode() || !(await isCurrentUserAdmin())}
      draftCount={draftCount}
      playgroundSlugs={PLAYGROUND_SLUGS}
    />
  );
}
