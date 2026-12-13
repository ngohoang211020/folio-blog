import type { Metadata } from "next";
import { isReadOnlyMode } from "@/lib/content-fs";
import { listInterviewQuestions } from "@/lib/interview-store";
import { InterviewClient } from "@/components/interview/InterviewClient";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Interview Prep",
};

export default async function InterviewPage() {
  const questions = await listInterviewQuestions();
  return <InterviewClient questions={questions} readOnly={isReadOnlyMode()} />;
}
