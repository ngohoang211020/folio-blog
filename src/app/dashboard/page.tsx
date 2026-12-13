import type { Metadata } from "next";
import { getCurrentAccount } from "@/lib/accounts";
import { getAllPosts } from "@/lib/content-fs";
import { listInterviewQuestions } from "@/lib/interview-store";
import { getActivity, getInterviewMarks } from "@/lib/user-activity";
import { DashboardClient, type DashboardData } from "@/components/dashboard/DashboardClient";

export const dynamic = "force-dynamic";

export const metadata: Metadata = { title: "My dashboard" };

export default async function DashboardPage() {
  const user = await getCurrentAccount();
  if (!user) return <DashboardClient data={null} />;

  const [events, marks, questions, posts] = await Promise.all([
    getActivity(user.id, 400),
    getInterviewMarks(user.id),
    listInterviewQuestions(),
    getAllPosts(),
  ]);

  const data: DashboardData = {
    displayName: user.displayName,
    events,
    marks,
    questions: questions.map((q) => ({ slug: q.slug, title: q.title, topic: q.topic, kind: q.kind })),
    postTitles: Object.fromEntries(posts.map((p) => [p.slug, p.title])),
    totalPosts: posts.length,
    readPosts: Object.values(user.progress ?? {}).filter((e) => e.type === "post" && e.completed).length,
  };
  return <DashboardClient data={data} />;
}
