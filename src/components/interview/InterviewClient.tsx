"use client";

import React, { useMemo, useState } from "react";
import Link from "next/link";
import { ArrowRight, ChevronDown, Mic, Plus } from "lucide-react";
import { getInterviewTopic, QUESTION_TOPICS, referencesForTopic } from "@/lib/interview-topics";
import type { InterviewQuestionMeta } from "@/lib/types";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";
import { DifficultyBadge, MarkBadge, SpeakButton, SpeechSettings, TopicBadge } from "./InterviewBits";
import { applyFilters, EMPTY_FILTERS, FilterBar, type FilterState } from "./InterviewFilters";
import { InterviewPractice } from "./InterviewPractice";
import { InterviewShell } from "./InterviewShell";
import { useInterviewMarks } from "./useInterviewMarks";
import { useSpeech } from "./useSpeech";

export function InterviewClient({
  questions,
  topic,
  readOnly,
  draftCount,
}: {
  questions: InterviewQuestionMeta[];
  topic?: string;
  readOnly: boolean;
  draftCount?: number;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const speech = useSpeech();
  const { marks, setMark } = useInterviewMarks();
  const [filters, setFilters] = useState<FilterState>(EMPTY_FILTERS);
  const [open, setOpen] = useState<string | null>(null);
  const [practicing, setPracticing] = useState(false);

  const topicInfo = topic ? getInterviewTopic(topic) : undefined;
  const references = referencesForTopic(topicInfo?.slug);
  const scope = useMemo(
    () =>
      questions.filter((q) => q.kind !== "coding" && (!topicInfo || q.topic === topicInfo.slug)),
    [questions, topicInfo]
  );
  const filtered = useMemo(() => applyFilters(scope, filters, marks), [scope, filters, marks]);

  const known = scope.filter((q) => marks[q.slug] === "known").length;
  const review = scope.filter((q) => marks[q.slug] === "review").length;
  const pct = scope.length ? Math.round((known / scope.length) * 100) : 0;

  // Group by topic when showing everything, so the long list stays scannable.
  const sections = topicInfo
    ? [{ info: topicInfo, items: filtered }]
    : QUESTION_TOPICS.map((info) => ({
        info,
        items: filtered.filter((q) => q.topic === info.slug),
      })).filter((sec) => sec.items.length > 0);

  let counter = 0;

  return (
    <InterviewShell
      draftCount={draftCount}
      questions={questions}
      active={{ section: "questions", topic: topicInfo?.slug }}
      activeLabel={topicInfo ? topicInfo.label[locale] : s.allQuestions}
    >
      <header className="mb-6 border-b border-dashed border-[var(--border)] pb-6">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div className="max-w-2xl">
            {topicInfo && (
              <div className="mb-1 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
                {s.questionsTitle}
              </div>
            )}
            <h1 className="flex items-center gap-3 font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
              {topicInfo && (
                <span
                  className="h-3.5 w-3.5 shrink-0 rounded-full"
                  style={{ backgroundColor: topicInfo.color }}
                />
              )}
              {topicInfo ? topicInfo.label[locale] : s.questionsTitle}
            </h1>
            <p className="mt-2 text-sm leading-relaxed text-[var(--ink-muted)]">
              {s.questionsSubtitle}
            </p>
            {references.length > 0 && (
              <div className="mt-3 flex flex-wrap items-center gap-1.5 text-[0.6875rem]">
                <span className="font-mono font-bold uppercase tracking-widest text-[var(--ink-muted)]">
                  {s.references}
                </span>
                {references.map((r) => (
                  <a
                    key={r.url}
                    href={r.url}
                    target="_blank"
                    rel="noreferrer"
                    title={r.note[locale]}
                    className="rounded-full border border-[var(--border)] px-2 py-0.5 text-[var(--ink)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
                  >
                    {r.name.split(" — ")[0]} ↗
                  </a>
                ))}
              </div>
            )}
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
                href="/interview/new"
                className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3.5 py-2 text-sm font-semibold text-[var(--ink)] hover:border-[var(--accent)]"
              >
                <Plus className="h-4 w-4" />
                {s.newQuestion}
              </Link>
            )}
          </div>
        </div>

        <div className="mt-5 grid grid-cols-3 gap-2 sm:max-w-md">
          {[
            { label: s.questions, value: scope.length, cls: "text-[var(--ink)]" },
            { label: s.known, value: `${known} · ${pct}%`, cls: "text-emerald-700 dark:text-emerald-400" },
            { label: s.review, value: review, cls: "text-amber-700 dark:text-amber-400" },
          ].map((stat) => (
            <div
              key={stat.label}
              className="rounded-xl border border-[var(--border)] bg-[var(--surface)] px-3 py-2"
            >
              <div className={`font-serif text-xl font-bold ${stat.cls}`}>{stat.value}</div>
              <div className="text-[0.6875rem] capitalize text-[var(--ink-muted)]">{stat.label}</div>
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
        <div className="space-y-8">
          {sections.map(({ info, items }) => (
            <section key={info.slug}>
              {!topicInfo && (
                <Link
                  href={`/interview?topic=${info.slug}`}
                  className="mb-3 flex items-center gap-2 font-serif text-lg font-bold text-[var(--ink)] hover:text-[var(--accent)]"
                >
                  <span className="h-2.5 w-2.5 rounded-full" style={{ backgroundColor: info.color }} />
                  {info.label[locale]}
                  <span className="font-sans text-xs font-normal text-[var(--ink-muted)]">
                    {items.length}
                  </span>
                </Link>
              )}
              <ol className="space-y-2">
                {items.map((q) => {
                  counter += 1;
                  const expanded = open === q.slug;
                  const mark = marks[q.slug];
                  return (
                    <li
                      key={q.slug}
                      className="paper-card overflow-hidden rounded-xl"
                      style={{ borderLeft: `3px solid ${info.color}` }}
                    >
                      <div className="flex items-start gap-3 px-4 py-3">
                        <span className="mt-1 w-6 shrink-0 font-mono text-xs text-[var(--ink-muted)]">
                          {String(counter).padStart(2, "0")}
                        </span>
                        <div className="min-w-0 flex-1">
                          <Link
                            href={`/interview/${q.slug}`}
                            className="font-serif text-[1rem] font-semibold leading-snug text-[var(--ink)] hover:text-[var(--accent)] sm:text-[1.0625rem]"
                          >
                            {q.title}
                          </Link>
                          <div className="mt-1.5 flex flex-wrap items-center gap-1.5">
                            {!topicInfo && <TopicBadge topic={q.topic} locale={locale} />}
                            <DifficultyBadge level={q.difficulty} s={s} />
                            <MarkBadge mark={mark} s={s} />
                            {q.tags.slice(0, 3).map((tag) => (
                              <span key={tag} className="text-[0.6875rem] text-[var(--ink-muted)]">
                                #{tag}
                              </span>
                            ))}
                          </div>
                        </div>
                        <div className="flex shrink-0 items-center gap-1">
                          <button
                            type="button"
                            title={s.markKnown}
                            onClick={() => setMark(q.slug, mark === "known" ? null : "known")}
                            className={`h-7 w-7 rounded-lg border text-xs font-bold ${
                              mark === "known"
                                ? "border-emerald-600 bg-emerald-600 text-white"
                                : "border-[var(--border)] text-[var(--ink-muted)] hover:border-emerald-600"
                            }`}
                          >
                            ✓
                          </button>
                          <button
                            type="button"
                            title={s.markReview}
                            onClick={() => setMark(q.slug, mark === "review" ? null : "review")}
                            className={`h-7 w-7 rounded-lg border text-xs font-bold ${
                              mark === "review"
                                ? "border-amber-500 bg-amber-500 text-white"
                                : "border-[var(--border)] text-[var(--ink-muted)] hover:border-amber-500"
                            }`}
                          >
                            ↻
                          </button>
                          <button
                            type="button"
                            aria-expanded={expanded}
                            title={s.quickAnswer}
                            onClick={() => setOpen(expanded ? null : q.slug)}
                            className="h-7 w-7 rounded-lg border border-[var(--border)] text-[var(--ink-muted)] hover:text-[var(--ink)]"
                          >
                            <ChevronDown
                              className={`mx-auto h-4 w-4 transition-transform ${expanded ? "rotate-180" : ""}`}
                            />
                          </button>
                        </div>
                      </div>
                      {expanded && (
                        <div className="border-t border-dashed border-[var(--border)] bg-[var(--surface-soft)] px-4 py-3 sm:pl-[52px]">
                          <div className="mb-2 flex flex-wrap items-center gap-2">
                            <span className="text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--accent)]">
                              {s.quickAnswer}
                            </span>
                            <SpeakButton
                              id={`q-${q.slug}`}
                              text={q.title}
                              label={s.listenQuestion}
                              speech={speech}
                              s={s}
                            />
                            <SpeakButton
                              id={`a-${q.slug}`}
                              text={q.spokenAnswer}
                              label={s.listenAnswer}
                              speech={speech}
                              s={s}
                              variant="solid"
                            />
                          </div>
                          <p className="text-[0.875rem] leading-relaxed text-[var(--ink)]">
                            {q.spokenAnswer}
                          </p>
                          <Link
                            href={`/interview/${q.slug}`}
                            className="mt-2 inline-flex items-center gap-1 text-xs font-semibold text-[var(--accent)] hover:underline"
                          >
                            {s.fullAnswerLink} <ArrowRight className="h-3 w-3" />
                          </Link>
                        </div>
                      )}
                    </li>
                  );
                })}
              </ol>
            </section>
          ))}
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
