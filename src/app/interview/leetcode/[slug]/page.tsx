import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getInterviewQuestion, loadInterviewBank } from "@/lib/interview-store";
import { getPlaygroundSpec } from "@/lib/leetcode-playground";
import { PlaygroundClient } from "@/components/interview/playground/PlaygroundClient";

export const dynamic = "force-dynamic";

type Props = { params: Promise<{ slug: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const q = await getInterviewQuestion(slug).catch(() => null);
  return { title: q ? `${q.title} · Playground` : "Playground" };
}

export default async function LeetcodePlaygroundPage({ params }: Props) {
  const { slug } = await params;
  const spec = getPlaygroundSpec(slug);
  if (!spec) notFound();
  const [question, { questions, draftCount }] = await Promise.all([
    getInterviewQuestion(slug).catch(() => null),
    loadInterviewBank(),
  ]);
  if (!question) notFound();
  return (
    <PlaygroundClient question={question} spec={spec} questions={questions} draftCount={draftCount} />
  );
}
