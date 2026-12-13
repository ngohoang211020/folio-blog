import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { isCurrentUserAdmin } from "@/lib/accounts";
import { isReadOnlyMode } from "@/lib/content-fs";
import { getInterviewQuestion } from "@/lib/interview-store";
import { InterviewEditor } from "@/components/interview/InterviewEditor";

export const dynamic = "force-dynamic";

export const metadata: Metadata = { title: "Edit Interview Question" };

export default async function EditInterviewQuestionPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const question = await getInterviewQuestion(slug).catch(() => null);
  if (!question) notFound();
  return <InterviewEditor initial={question} readOnly={isReadOnlyMode() || !(await isCurrentUserAdmin())} />;
}
