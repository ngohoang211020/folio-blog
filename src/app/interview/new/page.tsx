import type { Metadata } from "next";
import { isCurrentUserAdmin } from "@/lib/accounts";
import { isReadOnlyMode } from "@/lib/content-fs";
import { getInterviewTopic } from "@/lib/interview-topics";
import { InterviewEditor } from "@/components/interview/InterviewEditor";

export const dynamic = "force-dynamic";

export const metadata: Metadata = { title: "New Interview Question" };

export default async function NewInterviewQuestionPage({
  searchParams,
}: {
  searchParams: Promise<{ topic?: string }>;
}) {
  const { topic } = await searchParams;
  return (
    <InterviewEditor
      readOnly={isReadOnlyMode() || !(await isCurrentUserAdmin())}
      defaultTopic={topic && getInterviewTopic(topic) ? topic : undefined}
    />
  );
}
