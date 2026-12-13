import type { Metadata } from "next";
import { isCurrentUserAdmin } from "@/lib/accounts";
import { isReadOnlyMode } from "@/lib/content-fs";
import { getInterviewRadarConfig, getInterviewAiProvider } from "@/lib/interview-radar";
import { listInterviewQuestions } from "@/lib/interview-store";
import { InterviewInboxClient } from "@/components/interview/InterviewInboxClient";

export const dynamic = "force-dynamic";

export const metadata: Metadata = { title: "Interview Radar Inbox" };

export default async function InterviewInboxPage() {
  const [all, config, aiProvider] = await Promise.all([
    listInterviewQuestions({ status: "all" }),
    getInterviewRadarConfig(),
    getInterviewAiProvider(),
  ]);
  const questions = all.filter((q) => q.status !== "draft");
  const drafts = all
    .filter((q) => q.status === "draft")
    .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  const { seenUrls, ...radar } = config;
  return (
    <InterviewInboxClient
      questions={questions}
      drafts={drafts}
      radar={{ ...radar, seenCount: seenUrls.length }}
      aiProvider={aiProvider}
      readOnly={isReadOnlyMode() || !(await isCurrentUserAdmin())}
    />
  );
}
