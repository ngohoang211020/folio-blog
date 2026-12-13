"use client";

import React, { useMemo, useState } from "react";
import Link from "next/link";
import { ChevronDown, Code2, GraduationCap, MessagesSquare } from "lucide-react";
import { INTERVIEW_GROUPS, QUESTION_TOPICS } from "@/lib/interview-topics";
import type { InterviewMark, InterviewQuestionMeta } from "@/lib/types";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";
import { useInterviewMarks } from "./useInterviewMarks";

export interface ShellActive {
  section: "questions" | "leetcode";
  topic?: string;
  pattern?: string;
}

function Progress({ done, total }: { done: number; total: number }) {
  const pct = total ? Math.round((done / total) * 100) : 0;
  return (
    <span className="ml-auto flex shrink-0 items-center gap-1.5">
      <span
        className={`w-9 text-right font-mono text-[10px] ${
          pct === 100 ? "font-bold text-emerald-600" : "text-[var(--ink-muted)]"
        }`}
      >
        {done}/{total}
      </span>
    </span>
  );
}

function knownOf(list: InterviewQuestionMeta[], marks: Record<string, InterviewMark>) {
  return list.filter((q) => marks[q.slug] === "known").length;
}

export function topPatterns(questions: InterviewQuestionMeta[]): [string, number][] {
  const counts = new Map<string, number>();
  for (const q of questions) {
    if (q.kind !== "coding") continue;
    for (const t of q.tags) counts.set(t, (counts.get(t) ?? 0) + 1);
  }
  return [...counts.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]));
}

function SidebarNav({
  questions,
  active,
  onNavigate,
}: {
  questions: InterviewQuestionMeta[];
  active: ShellActive;
  onNavigate?: () => void;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const { marks } = useInterviewMarks();

  const concepts = useMemo(() => questions.filter((q) => q.kind !== "coding"), [questions]);
  const coding = useMemo(() => questions.filter((q) => q.kind === "coding"), [questions]);
  const patterns = useMemo(() => topPatterns(questions), [questions]);

  const item = (isActive: boolean) =>
    `flex items-center gap-2 rounded-lg px-2.5 py-1.5 text-[13px] transition-colors ${
      isActive
        ? "bg-[var(--accent-soft)] font-semibold text-[var(--accent)]"
        : "text-[var(--ink)] hover:bg-[var(--surface-soft)]"
    }`;

  return (
    <nav className="space-y-5 text-sm">
      <div>
        <Link
          href="/interview"
          onClick={onNavigate}
          className={item(active.section === "questions" && !active.topic)}
        >
          <MessagesSquare className="h-4 w-4 shrink-0" />
          <span className="font-semibold">{s.navQuestions}</span>
          <Progress done={knownOf(concepts, marks)} total={concepts.length} />
        </Link>
        <div className="mt-2 space-y-3 border-l border-[var(--border)] pl-2.5 ml-[17px]">
          {INTERVIEW_GROUPS.map((g) => {
            const topics = QUESTION_TOPICS.filter((t) => t.group === g.slug);
            return (
              <div key={g.slug}>
                <div className="mb-1 px-2.5 font-mono text-[10px] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
                  {g.label[locale]}
                </div>
                {topics.map((t) => {
                  const list = concepts.filter((q) => q.topic === t.slug);
                  return (
                    <Link
                      key={t.slug}
                      href={`/interview?topic=${t.slug}`}
                      onClick={onNavigate}
                      className={item(active.section === "questions" && active.topic === t.slug)}
                    >
                      <span
                        className="h-2 w-2 shrink-0 rounded-full"
                        style={{ backgroundColor: t.color }}
                      />
                      <span className="truncate">{t.label[locale]}</span>
                      <Progress done={knownOf(list, marks)} total={list.length} />
                    </Link>
                  );
                })}
              </div>
            );
          })}
        </div>
      </div>

      <div>
        <Link
          href="/interview/leetcode"
          onClick={onNavigate}
          className={item(active.section === "leetcode" && !active.pattern)}
        >
          <Code2 className="h-4 w-4 shrink-0" />
          <span className="font-semibold">{s.navLeetcode}</span>
          <Progress done={knownOf(coding, marks)} total={coding.length} />
        </Link>
        <div className="mt-2 ml-[17px] border-l border-[var(--border)] pl-2.5">
          <div className="mb-1 px-2.5 font-mono text-[10px] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.patterns}
          </div>
          {patterns.map(([tag, count]) => (
            <Link
              key={tag}
              href={`/interview/leetcode?pattern=${encodeURIComponent(tag)}`}
              onClick={onNavigate}
              className={item(active.section === "leetcode" && active.pattern === tag)}
            >
              <span className="truncate">#{tag}</span>
              <span className="ml-auto font-mono text-[10px] text-[var(--ink-muted)]">{count}</span>
            </Link>
          ))}
        </div>
      </div>
    </nav>
  );
}

export function InterviewShell({
  questions,
  active,
  activeLabel,
  children,
}: {
  questions: InterviewQuestionMeta[];
  active: ShellActive;
  activeLabel?: string;
  children: React.ReactNode;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const [mobileOpen, setMobileOpen] = useState(false);

  return (
    <div className="mx-auto max-w-7xl px-4 py-6 pb-24 sm:px-6 lg:px-8 lg:py-8">
      {/* Mobile: section switch + collapsible menu */}
      <div className="mb-5 lg:hidden">
        <div className="mb-2 grid grid-cols-2 gap-1 rounded-xl border border-[var(--border)] bg-[var(--surface)] p-1">
          {(["questions", "leetcode"] as const).map((sec) => (
            <Link
              key={sec}
              href={sec === "questions" ? "/interview" : "/interview/leetcode"}
              className={`flex items-center justify-center gap-1.5 rounded-lg py-1.5 text-xs font-semibold ${
                active.section === sec
                  ? "bg-[var(--accent)] text-white"
                  : "text-[var(--ink-muted)]"
              }`}
            >
              {sec === "questions" ? (
                <MessagesSquare className="h-3.5 w-3.5" />
              ) : (
                <Code2 className="h-3.5 w-3.5" />
              )}
              {sec === "questions" ? s.navQuestions : s.navLeetcode}
            </Link>
          ))}
        </div>
        <button
          type="button"
          onClick={() => setMobileOpen((v) => !v)}
          className="flex w-full items-center justify-between rounded-xl border border-[var(--border)] bg-[var(--surface)] px-3 py-2 text-sm text-[var(--ink)]"
        >
          <span className="truncate">
            <span className="text-[var(--ink-muted)]">{s.menu}: </span>
            <span className="font-semibold">{activeLabel}</span>
          </span>
          <ChevronDown className={`h-4 w-4 transition-transform ${mobileOpen ? "rotate-180" : ""}`} />
        </button>
        {mobileOpen && (
          <div className="paper-card mt-2 max-h-[60vh] overflow-y-auto rounded-xl p-3">
            <SidebarNav
              questions={questions}
              active={active}
              onNavigate={() => setMobileOpen(false)}
            />
          </div>
        )}
      </div>

      <div className="lg:grid lg:grid-cols-[272px_minmax(0,1fr)] lg:gap-10">
        <aside className="hidden lg:block">
          <div className="sticky top-[84px] max-h-[calc(100vh-104px)] overflow-y-auto pb-6 pr-1">
            <Link
              href="/interview"
              className="mb-4 flex items-center gap-2 px-2.5 font-mono text-[11px] font-bold uppercase tracking-widest text-[var(--accent)]"
            >
              <GraduationCap className="h-4 w-4" />
              {s.eyebrow}
            </Link>
            <SidebarNav questions={questions} active={active} />
          </div>
        </aside>
        <div className="min-w-0">{children}</div>
      </div>
    </div>
  );
}
