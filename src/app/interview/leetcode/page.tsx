import type { Metadata } from "next";
import { isReadOnlyMode } from "@/lib/content-fs";
import { listInterviewQuestions } from "@/lib/interview-store";
import { LeetcodeClient } from "@/components/interview/LeetcodeClient";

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
  const questions = await listInterviewQuestions();
  const valid =
    pattern && questions.some((q) => q.kind === "coding" && q.tags.includes(pattern))
      ? pattern
      : undefined;
  return (
    <LeetcodeClient
      key={valid ?? "all"}
      questions={questions}
      pattern={valid}
      readOnly={isReadOnlyMode()}
    />
  );
}
