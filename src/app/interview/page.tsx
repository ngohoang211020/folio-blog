import type { Metadata } from "next";
import { isCurrentUserAdmin } from "@/lib/accounts";
import { isReadOnlyMode } from "@/lib/content-fs";
import { getInterviewTopic } from "@/lib/interview-topics";
import { loadInterviewBank } from "@/lib/interview-store";
import { InterviewClient } from "@/components/interview/InterviewClient";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Interview Prep",
};

export default async function InterviewPage({
  searchParams,
}: {
  searchParams: Promise<{ topic?: string }>;
}) {
  const { topic } = await searchParams;
  const valid = topic && topic !== "coding" && getInterviewTopic(topic) ? topic : undefined;
  const { questions, draftCount } = await loadInterviewBank();
  return (
    <InterviewClient
      key={valid ?? "all"}
      questions={questions}
      topic={valid}
      readOnly={isReadOnlyMode() || !(await isCurrentUserAdmin())}
      draftCount={draftCount}
    />
  );
}
