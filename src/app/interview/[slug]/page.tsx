import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { isCurrentUserAdmin } from "@/lib/accounts";
import { isReadOnlyMode } from "@/lib/content-fs";
import { getInterviewQuestion, loadInterviewBank } from "@/lib/interview-store";
import { InterviewQuestionView } from "@/components/interview/InterviewQuestionView";
import { getPlaygroundSpec } from "@/lib/leetcode-playground";

export const dynamic = "force-dynamic";

type Props = { params: Promise<{ slug: string }> };

async function load(slug: string) {
  try {
    return await getInterviewQuestion(slug);
  } catch {
    return null;
  }
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const q = await load(slug);
  return { title: q ? q.title : "Question Not Found" };
}

export default async function InterviewQuestionPage({ params }: Props) {
  const { slug } = await params;
  const [question, { questions: all, draftCount }] = await Promise.all([
    load(slug),
    loadInterviewBank(),
  ]);
  const isAdmin = await isCurrentUserAdmin();
  // Unreviewed Radar drafts are only visible to the owner.
  if (!question || (question.status === "draft" && !isAdmin)) notFound();

  // prev/next within the same section (same topic for questions, all LeetCode problems)
  const siblings = all.filter((q) =>
    question.kind === "coding" ? q.kind === "coding" : q.topic === question.topic
  );
  const idx = siblings.findIndex((q) => q.slug === question.slug);
  const prev = idx > 0 ? siblings[idx - 1] : null;
  const next = idx >= 0 && idx < siblings.length - 1 ? siblings[idx + 1] : null;

  return (
    <InterviewQuestionView
      question={question}
      questions={all}
      prev={prev}
      next={next}
      readOnly={isReadOnlyMode() || !isAdmin}
      draftCount={draftCount}
      hasPlayground={getPlaygroundSpec(question.slug) !== null}
    />
  );
}
