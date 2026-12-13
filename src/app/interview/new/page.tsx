import type { Metadata } from "next";
import { isReadOnlyMode } from "@/lib/content-fs";
import { InterviewEditor } from "@/components/interview/InterviewEditor";

export const dynamic = "force-dynamic";

export const metadata: Metadata = { title: "New Interview Question" };

export default function NewInterviewQuestionPage() {
  return <InterviewEditor readOnly={isReadOnlyMode()} />;
}
