import type { Metadata } from "next";
import { isReadOnlyMode } from "@/lib/content-fs";
import { getInterviewRadarConfig, hasInterviewAiKey } from "@/lib/interview-radar";
import { listInterviewQuestions } from "@/lib/interview-store";
import { InterviewInboxClient } from "@/components/interview/InterviewInboxClient";

export const dynamic = "force-dynamic";

export const metadata: Metadata = { title: "Interview Radar Inbox" };

export default async function InterviewInboxPage() {
  const [all, config, aiConfigured] = await Promise.all([
    listInterviewQuestions({ status: "all" }),
    getInterviewRadarConfig(),
    hasInterviewAiKey(),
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
      aiConfigured={aiConfigured}
      readOnly={isReadOnlyMode()}
    />
  );
}
