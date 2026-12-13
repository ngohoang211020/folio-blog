"use client";

import React, { useMemo, useState } from "react";
import Link from "next/link";
import { CheckCircle2, Circle, Code2, ExternalLink, Mic, Plus, RotateCcw } from "lucide-react";
import { parseLeetcodeTitle } from "@/lib/interview-topics";
import type { InterviewDifficulty, InterviewQuestionMeta } from "@/lib/types";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";
import { DifficultyBadge, SpeechSettings } from "./InterviewBits";
import { applyFilters, EMPTY_FILTERS, FilterBar, type FilterState } from "./InterviewFilters";
import { InterviewPractice } from "./InterviewPractice";
import { InterviewShell } from "./InterviewShell";
import { useInterviewMarks } from "./useInterviewMarks";
import { useSpeech } from "./useSpeech";

const DIFF_COLORS: Record<InterviewDifficulty, string> = {
  easy: "text-emerald-700 dark:text-emerald-400",
  medium: "text-amber-700 dark:text-amber-400",
  hard: "text-rose-700 dark:text-rose-400",
};

export function LeetcodeClient({
  questions,
  pattern,
  readOnly,
  draftCount,
  playgroundSlugs = [],
}: {
  questions: InterviewQuestionMeta[];
  pattern?: string;
  readOnly: boolean;
  draftCount?: number;
  /** Problems with a runnable Java playground (/interview/leetcode/<slug>). */
  playgroundSlugs?: string[];
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const speech = useSpeech();
  const { marks, setMark } = useInterviewMarks();
  const [filters, setFilters] = useState<FilterState>(EMPTY_FILTERS);
  const [practicing, setPracticing] = useState(false);

  const coding = useMemo(() => questions.filter((q) => q.kind === "coding"), [questions]);
  const scope = useMemo(
    () => (pattern ? coding.filter((q) => q.tags.includes(pattern)) : coding),
    [coding, pattern]
  );
  const filtered = useMemo(() => {
    const list = applyFilters(scope, filters, marks);
    return [...list].sort(
      (a, b) =>
        (parseLeetcodeTitle(a.title).number ?? 9999) - (parseLeetcodeTitle(b.title).number ?? 9999)
    );
  }, [scope, filters, marks]);

  const stats = (["easy", "medium", "hard"] as InterviewDifficulty[]).map((d) => {
    const list = coding.filter((q) => q.difficulty === d);
    return { d, total: list.length, done: list.filter((q) => marks[q.slug] === "known").length };
  });
  const solved = coding.filter((q) => marks[q.slug] === "known").length;

  return (
    <InterviewShell
      draftCount={draftCount}
      questions={questions}
      active={{ section: "leetcode", pattern }}
      activeLabel={pattern ? `#${pattern}` : s.allProblems}
    >
      <header className="mb-6 border-b border-dashed border-[var(--border)] pb-6">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div className="max-w-2xl">
            {pattern && (
              <div className="mb-1 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
                {s.leetcodeTitle} · {s.patterns}
              </div>
            )}
            <h1 className="font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
              {pattern ? `#${pattern}` : s.leetcodeTitle}
            </h1>
            <p className="mt-2 text-sm leading-relaxed text-[var(--ink-muted)]">{s.leetcodeSubtitle}</p>
          </div>
          <div className="flex flex-wrap gap-2">
            <button
              type="button"
              onClick={() => setPracticing(true)}
              className="inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-[var(--accent)] px-3.5 py-2 text-sm font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-[var(--accent-hover)]"
            >
              <Mic className="h-4 w-4" />
              {s.practice}
            </button>
            {!readOnly && (
              <Link
                href="/interview/new?topic=coding"
                className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3.5 py-2 text-sm font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
              >
                <Plus className="h-4 w-4" />
                {s.newQuestion}
              </Link>
            )}
          </div>
        </div>

        <div className="mt-5 grid grid-cols-2 gap-2 sm:grid-cols-4 sm:max-w-2xl">
          <div className="rounded-xl border border-[var(--border)] bg-[var(--surface)] px-3 py-2">
            <div className="font-serif text-xl font-bold text-[var(--ink)]">
              {solved}
              <span className="text-sm font-normal text-[var(--ink-muted)]">/{coding.length}</span>
            </div>
            <div className="text-[0.6875rem] text-[var(--ink-muted)]">{s.solved}</div>
          </div>
          {stats.map((st) => (
            <div
              key={st.d}
              className="rounded-xl border border-[var(--border)] bg-[var(--surface)] px-3 py-2"
            >
              <div className={`font-serif text-xl font-bold ${DIFF_COLORS[st.d]}`}>
                {st.done}
                <span className="text-sm font-normal text-[var(--ink-muted)]">/{st.total}</span>
              </div>
              <div className="text-[0.6875rem] text-[var(--ink-muted)]">{s[st.d]}</div>
            </div>
          ))}
        </div>
        <div className="mt-4">
          <SpeechSettings speech={speech} s={s} />
        </div>
      </header>

      <FilterBar value={filters} onChange={setFilters} count={filtered.length} s={s} />

      {filtered.length === 0 ? (
        <p className="paper-card rounded-xl p-8 text-center text-sm text-[var(--ink-muted)]">
          {s.noMatches}
        </p>
      ) : (
        <div className="paper-card overflow-hidden rounded-xl">
          <div className="lc-row lc-head border-b border-[var(--border)] bg-[var(--surface-soft)] px-4 py-2 font-mono text-[0.625rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            <span>{s.status}</span>
            <span>#</span>
            <span>{s.problem}</span>
            <span>{s.patterns}</span>
            <span>{s.difficulty}</span>
            <span />
          </div>
          <ul className="divide-y divide-[var(--border)]">
            {filtered.map((q) => {
              const { number, name } = parseLeetcodeTitle(q.title);
              const mark = marks[q.slug];
              return (
                <li
                  key={q.slug}
                  className="lc-row px-4 py-3 transition-colors hover:bg-[var(--surface-soft)]"
                >
                  <button
                    type="button"
                    title={mark === "known" ? s.clearMark : s.markKnown}
                    onClick={() => setMark(q.slug, mark === "known" ? null : "known")}
                    className="justify-self-start"
                  >
                    {mark === "known" ? (
                      <CheckCircle2 className="h-5 w-5 text-emerald-600" />
                    ) : mark === "review" ? (
                      <RotateCcw className="h-5 w-5 text-amber-500" />
                    ) : (
                      <Circle className="h-5 w-5 text-[var(--border)] hover:text-emerald-600" />
                    )}
                  </button>
                  <span className="hidden font-mono text-sm text-[var(--ink-muted)] md:block">
                    {number ?? "—"}
                  </span>
                  <div className="min-w-0">
                    <Link
                      href={`/interview/${q.slug}`}
                      className="font-semibold text-[var(--ink)] hover:text-[var(--accent)]"
                    >
                      <span className="mr-1.5 font-mono text-xs text-[var(--ink-muted)] md:hidden">
                        {number}.
                      </span>
                      {name}
                    </Link>
                    {q.complexity && (
                      <div className="mt-0.5 truncate font-mono text-[0.6875rem] text-[var(--ink-muted)]">
                        {q.complexity}
                      </div>
                    )}
                    <div className="mt-1 flex flex-wrap gap-1 md:hidden">
                      <DifficultyBadge level={q.difficulty} s={s} />
                      {q.tags.slice(0, 2).map((t) => (
                        <span key={t} className="text-[0.6875rem] text-[var(--ink-muted)]">
                          #{t}
                        </span>
                      ))}
                    </div>
                  </div>
                  <div className="hidden flex-wrap gap-1 md:flex">
                    {q.tags.slice(0, 3).map((t) => (
                      <Link
                        key={t}
                        href={`/interview/leetcode?pattern=${encodeURIComponent(t)}`}
                        className={`rounded-md border px-1.5 py-0.5 text-[0.6875rem] ${
                          t === pattern
                            ? "border-[var(--accent)] text-[var(--accent)]"
                            : "border-[var(--border)] text-[var(--ink-muted)] hover:text-[var(--ink)]"
                        }`}
                      >
                        {t}
                      </Link>
                    ))}
                  </div>
                  <span className={`hidden text-sm font-semibold md:block ${DIFF_COLORS[q.difficulty]}`}>
                    {s[q.difficulty]}
                  </span>
                  <div className="flex items-center gap-2 justify-self-end">
                    {playgroundSlugs.includes(q.slug) && (
                      <Link
                        href={`/interview/leetcode/${q.slug}`}
                        title="Playground"
                        className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] px-1.5 py-1 text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
                      >
                        <Code2 className="h-4 w-4" />
                      </Link>
                    )}
                    {q.leetcodeUrl && (
                      <a
                        href={q.leetcodeUrl}
                        target="_blank"
                        rel="noreferrer"
                        title={s.leetcode}
                        className="text-[var(--ink-muted)] hover:text-[var(--accent)]"
                      >
                        <ExternalLink className="h-4 w-4" />
                      </a>
                    )}
                  </div>
                </li>
              );
            })}
          </ul>
        </div>
      )}

      {practicing && (
        <InterviewPractice
          questions={filtered}
          marks={marks}
          setMark={setMark}
          speech={speech}
          s={s}
          onClose={() => {
            speech.stop();
            setPracticing(false);
          }}
        />
      )}
    </InterviewShell>
  );
}
