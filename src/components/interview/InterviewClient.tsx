"use client";

import React, { useMemo, useState } from "react";
import Link from "next/link";
import { Code2, GraduationCap, Mic, Plus, Search } from "lucide-react";
import { INTERVIEW_TOPICS } from "@/lib/interview-topics";
import type { InterviewDifficulty, InterviewQuestionMeta, InterviewTopic } from "@/lib/types";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";
import { DifficultyBadge, MarkBadge, SpeakButton, SpeechSettings, TopicBadge } from "./InterviewBits";
import { InterviewPractice } from "./InterviewPractice";
import { useInterviewMarks } from "./useInterviewMarks";
import { useSpeech } from "./useSpeech";

type StatusFilter = "all" | "new" | "known" | "review";

export function InterviewClient({
  questions,
  readOnly,
}: {
  questions: InterviewQuestionMeta[];
  readOnly: boolean;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const speech = useSpeech();
  const { marks, setMark } = useInterviewMarks();

  const [topic, setTopic] = useState<InterviewTopic | "all">("all");
  const [difficulty, setDifficulty] = useState<InterviewDifficulty | "all">("all");
  const [status, setStatus] = useState<StatusFilter>("all");
  const [query, setQuery] = useState("");
  const [practicing, setPracticing] = useState(false);

  const counts = useMemo(() => {
    const map: Record<string, number> = {};
    for (const q of questions) map[q.topic] = (map[q.topic] ?? 0) + 1;
    return map;
  }, [questions]);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return questions.filter((item) => {
      if (topic !== "all" && item.topic !== topic) return false;
      if (difficulty !== "all" && item.difficulty !== difficulty) return false;
      const mark = marks[item.slug];
      if (status === "new" && mark) return false;
      if ((status === "known" || status === "review") && mark !== status) return false;
      if (q) {
        const hay = `${item.title} ${item.tags.join(" ")} ${item.spokenAnswer}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
  }, [questions, topic, difficulty, status, query, marks]);

  const knownCount = questions.filter((q) => marks[q.slug] === "known").length;
  const reviewCount = questions.filter((q) => marks[q.slug] === "review").length;
  const pct = questions.length ? Math.round((knownCount / questions.length) * 100) : 0;

  const chip = (active: boolean) =>
    `shrink-0 whitespace-nowrap rounded-lg border px-2.5 py-1 text-xs font-semibold transition-colors ${
      active
        ? "border-[var(--accent)] bg-[var(--accent-soft)] text-[var(--accent)]"
        : "border-[var(--border)] text-[var(--ink-muted)] hover:text-[var(--ink)]"
    }`;

  return (
    <main className="mx-auto max-w-6xl px-4 py-8 pb-24 sm:px-6 lg:px-8">
      <header className="mb-6 border-b border-dashed border-[var(--border)] pb-6">
        <div className="mb-2 inline-flex items-center gap-2 font-mono text-[11px] font-bold uppercase tracking-widest text-[var(--accent)]">
          <GraduationCap className="h-4 w-4" />
          {s.eyebrow}
        </div>
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div className="max-w-2xl">
            <h1 className="font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
              {s.title}
            </h1>
            <p className="mt-2 text-sm leading-relaxed text-[var(--ink-muted)]">{s.subtitle}</p>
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

        <div className="mt-5 flex flex-wrap items-center gap-x-6 gap-y-2 text-xs text-[var(--ink-muted)]">
          <div className="flex items-center gap-2">
            <span className="font-semibold text-[var(--ink)]">{s.progress}</span>
            <div className="h-2 w-40 overflow-hidden rounded-full bg-[var(--surface-soft)]">
              <div className="h-full bg-emerald-600" style={{ width: `${pct}%` }} />
            </div>
            <span>
              {knownCount}/{questions.length} {s.known.toLowerCase()} · {reviewCount}{" "}
              {s.review.toLowerCase()}
            </span>
          </div>
          <SpeechSettings speech={speech} s={s} />
        </div>
      </header>

      <div className="mb-3 flex gap-1.5 overflow-x-auto pb-1">
        <button type="button" className={chip(topic === "all")} onClick={() => setTopic("all")}>
          {s.allTopics} · {questions.length}
        </button>
        {INTERVIEW_TOPICS.map((tp) => (
          <button
            key={tp.slug}
            type="button"
            className={chip(topic === tp.slug)}
            onClick={() => setTopic(tp.slug)}
          >
            <span
              className="mr-1.5 inline-block h-2 w-2 rounded-full"
              style={{ backgroundColor: tp.color }}
            />
            {tp.label[locale]} · {counts[tp.slug] ?? 0}
          </button>
        ))}
      </div>

      <div className="mb-6 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[200px] flex-1">
          <Search className="pointer-events-none absolute left-2.5 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[var(--ink-muted)]" />
          <input
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder={s.searchPlaceholder}
            className="w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] py-1.5 pl-8 pr-3 text-sm text-[var(--ink)] outline-none focus:border-[var(--accent)]"
          />
        </label>
        <select
          value={difficulty}
          onChange={(e) => setDifficulty(e.target.value as InterviewDifficulty | "all")}
          aria-label={s.difficulty}
          className="rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2 py-1.5 text-sm text-[var(--ink)]"
        >
          <option value="all">
            {s.difficulty}: {s.any}
          </option>
          <option value="easy">{s.easy}</option>
          <option value="medium">{s.medium}</option>
          <option value="hard">{s.hard}</option>
        </select>
        <select
          value={status}
          onChange={(e) => setStatus(e.target.value as StatusFilter)}
          aria-label={s.status}
          className="rounded-lg border border-[var(--border)] bg-[var(--bg)] px-2 py-1.5 text-sm text-[var(--ink)]"
        >
          <option value="all">
            {s.status}: {s.statusAll}
          </option>
          <option value="new">{s.statusNew}</option>
          <option value="review">{s.statusReview}</option>
          <option value="known">{s.statusKnown}</option>
        </select>
        <span className="text-xs text-[var(--ink-muted)]">
          {filtered.length} {s.questions}
        </span>
      </div>

      {filtered.length === 0 ? (
        <p className="paper-card rounded-xl p-8 text-center text-sm text-[var(--ink-muted)]">
          {s.noMatches}
        </p>
      ) : (
        <ol className="space-y-2.5">
          {filtered.map((q, idx) => (
            <li
              key={q.slug}
              className="paper-card group flex flex-col gap-2 rounded-xl px-4 py-3 sm:flex-row sm:items-center sm:gap-4"
            >
              <span className="hidden w-7 shrink-0 font-mono text-xs text-[var(--ink-muted)] sm:block">
                {String(idx + 1).padStart(2, "0")}
              </span>
              <div className="min-w-0 flex-1">
                <Link
                  href={`/interview/${q.slug}`}
                  className="font-serif text-[17px] font-semibold leading-snug text-[var(--ink)] hover:text-[var(--accent)]"
                >
                  {q.kind === "coding" && (
                    <Code2 className="mr-1.5 inline h-4 w-4 -translate-y-px text-emerald-600" />
                  )}
                  {q.title}
                </Link>
                <div className="mt-1.5 flex flex-wrap items-center gap-1.5">
                  <TopicBadge topic={q.topic} locale={locale} />
                  <DifficultyBadge level={q.difficulty} s={s} />
                  <MarkBadge mark={marks[q.slug]} s={s} />
                  {q.tags.slice(0, 4).map((tag) => (
                    <span key={tag} className="text-[11px] text-[var(--ink-muted)]">
                      #{tag}
                    </span>
                  ))}
                </div>
              </div>
              <div className="flex shrink-0 items-center gap-1.5">
                <SpeakButton
                  id={`q-${q.slug}`}
                  text={q.title}
                  label={s.listenQuestion}
                  speech={speech}
                  s={s}
                />
                <button
                  type="button"
                  title={s.markKnown}
                  onClick={() => setMark(q.slug, marks[q.slug] === "known" ? null : "known")}
                  className={`rounded-lg border px-2 py-1.5 text-xs font-bold ${
                    marks[q.slug] === "known"
                      ? "border-emerald-600 bg-emerald-600 text-white"
                      : "border-[var(--border)] text-[var(--ink-muted)] hover:border-emerald-600"
                  }`}
                >
                  ✓
                </button>
                <button
                  type="button"
                  title={s.markReview}
                  onClick={() => setMark(q.slug, marks[q.slug] === "review" ? null : "review")}
                  className={`rounded-lg border px-2 py-1.5 text-xs font-bold ${
                    marks[q.slug] === "review"
                      ? "border-amber-500 bg-amber-500 text-white"
                      : "border-[var(--border)] text-[var(--ink-muted)] hover:border-amber-500"
                  }`}
                >
                  ↻
                </button>
              </div>
            </li>
          ))}
        </ol>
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
    </main>
  );
}
