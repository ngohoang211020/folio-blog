"use client";

import React, { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { ArrowLeft, ArrowRight, CheckCircle2, Code2, ExternalLink, Gauge, PenSquare, Radar, Trash2 } from "lucide-react";
import type { InterviewQuestion, InterviewQuestionMeta } from "@/lib/types";
import { getInterviewTopic } from "@/lib/interview-topics";
import { InterviewShell } from "./InterviewShell";
import { MarkdownRenderer } from "../markdown/MarkdownRenderer";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";
import { DifficultyBadge, MarkButtons, SpeakButton, SpeechSettings, TopicBadge } from "./InterviewBits";
import { useInterviewMarks } from "./useInterviewMarks";
import { toSpeakableText, useSpeech } from "./useSpeech";

export function InterviewQuestionView({
  question,
  prev,
  next,
  readOnly,
  draftCount,
  questions,
  hasPlayground = false,
}: {
  questions: InterviewQuestionMeta[];
  /** A runnable Java playground exists at /interview/leetcode/<slug>. */
  hasPlayground?: boolean;
  question: InterviewQuestion;
  prev: InterviewQuestionMeta | null;
  next: InterviewQuestionMeta | null;
  readOnly: boolean;
  draftCount?: number;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const speech = useSpeech();
  const router = useRouter();
  const { marks, setMark } = useInterviewMarks();
  const [deleting, setDeleting] = useState(false);
  const isCoding = question.kind === "coding";
  const topicInfo = getInterviewTopic(question.topic);
  const isDraft = question.status === "draft";
  const backHref = isDraft
    ? "/interview/inbox"
    : isCoding
      ? "/interview/leetcode"
      : `/interview?topic=${question.topic}`;
  const [publishing, setPublishing] = useState(false);

  const onPublish = async () => {
    setPublishing(true);
    const res = await fetch(`/api/interview/${question.slug}`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ status: "published" }),
    });
    setPublishing(false);
    if (res.ok) router.refresh();
  };

  const onDelete = async () => {
    if (!window.confirm(s.deleteConfirm)) return;
    setDeleting(true);
    const res = await fetch(`/api/interview/${question.slug}`, { method: "DELETE" });
    if (res.ok) {
      router.push("/interview");
      router.refresh();
    } else {
      setDeleting(false);
    }
  };

  return (
    <InterviewShell
      draftCount={draftCount}
      questions={questions}
      active={
        isDraft
          ? { section: "inbox" }
          : isCoding
            ? { section: "leetcode" }
            : { section: "questions", topic: question.topic }
      }
      activeLabel={isDraft ? s.navInbox : isCoding ? s.navLeetcode : topicInfo?.label[locale]}
    >
    <article className="max-w-4xl">
      <div className="mb-6 flex items-center justify-between gap-2 text-xs text-[var(--ink-muted)]">
        <Link href={backHref} className="inline-flex items-center gap-1 hover:text-[var(--ink)]">
          <ArrowLeft className="h-3.5 w-3.5" />
          {isDraft ? s.navInbox : isCoding ? s.navLeetcode : topicInfo?.label[locale] ?? s.back}
        </Link>
        {!readOnly && (
          <div className="flex items-center gap-2">
            <Link
              href={`/interview/edit/${question.slug}`}
              className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] px-2 py-1 hover:text-[var(--ink)]"
            >
              <PenSquare className="h-3.5 w-3.5" />
              {s.edit}
            </Link>
            <button
              type="button"
              disabled={deleting}
              onClick={onDelete}
              className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] px-2 py-1 hover:border-rose-500 hover:text-rose-600 disabled:opacity-50"
            >
              <Trash2 className="h-3.5 w-3.5" />
              {s.delete}
            </button>
          </div>
        )}
      </div>

      {(isDraft || question.sourceUrl) && (
        <div
          className={`mb-5 flex flex-wrap items-center justify-between gap-3 rounded-xl border px-4 py-3 text-xs ${
            isDraft
              ? "border-amber-400/60 bg-amber-50/60 text-amber-900 dark:bg-amber-500/10 dark:text-amber-200"
              : "border-[var(--border)] text-[var(--ink-muted)]"
          }`}
        >
          <div className="flex min-w-0 items-center gap-2">
            <Radar className="h-4 w-4 shrink-0" />
            <span className="min-w-0">
              {isDraft && <strong className="mr-1">{s.draftBanner}</strong>}
              {question.sourceUrl && (
                <a
                  href={question.sourceUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="inline-flex items-center gap-1 font-semibold underline-offset-2 hover:underline"
                >
                  {s.source}: {question.sourceName ?? new URL(question.sourceUrl).hostname}
                  <ExternalLink className="h-3 w-3" />
                </a>
              )}
            </span>
          </div>
          {isDraft && !readOnly && (
            <button
              type="button"
              onClick={onPublish}
              disabled={publishing}
              className="inline-flex items-center gap-1 rounded-md bg-emerald-600 px-2.5 py-1 font-semibold text-white hover:bg-emerald-700 disabled:opacity-50"
            >
              <CheckCircle2 className="h-3.5 w-3.5" />
              {s.publish}
            </button>
          )}
        </div>
      )}

      <header className="mb-6 border-b border-dashed border-[var(--border)] pb-6">
        <div className="mb-3 flex flex-wrap items-center gap-1.5">
          <TopicBadge topic={question.topic} locale={locale} />
          <DifficultyBadge level={question.difficulty} s={s} />
          <span className="rounded border border-[var(--border)] px-1.5 py-0.5 font-mono text-[0.625rem] font-bold uppercase text-[var(--ink-muted)]">
            {question.kind === "coding" ? s.kindCoding : s.kindConcept}
          </span>
          {question.tags.map((tag) => (
            <span key={tag} className="text-[0.6875rem] text-[var(--ink-muted)]">
              #{tag}
            </span>
          ))}
        </div>
        <h1 className="font-serif text-2xl font-bold leading-tight tracking-tight text-[var(--ink)] sm:text-4xl">
          {question.title}
        </h1>
        {(question.leetcodeUrl || question.complexity) && (
          <div className="mt-3 flex flex-wrap items-center gap-3 text-xs text-[var(--ink-muted)]">
            {question.leetcodeUrl && (
              <a
                href={question.leetcodeUrl}
                target="_blank"
                rel="noreferrer"
                className="inline-flex items-center gap-1 font-semibold text-[var(--accent)] hover:underline"
              >
                <ExternalLink className="h-3.5 w-3.5" />
                {s.leetcode}
              </a>
            )}
            {question.complexity && (
              <span className="inline-flex items-center gap-1">
                <Gauge className="h-3.5 w-3.5" />
                {s.complexity}: <code className="font-mono">{question.complexity}</code>
              </span>
            )}
          </div>
        )}
        <div className="mt-4 flex flex-wrap items-center gap-2">
          {hasPlayground && (
            <Link
              href={`/interview/leetcode/${question.slug}`}
              className="inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-emerald-700"
            >
              <Code2 className="h-3.5 w-3.5" />
              {locale === "vi" ? "Mở playground (code & chạy test)" : "Open playground (code & run tests)"}
            </Link>
          )}
          <SpeakButton
            id="question"
            text={question.title}
            label={s.listenQuestion}
            speech={speech}
            s={s}
          />
          <MarkButtons
            mark={marks[question.slug]}
            onChange={(m) => setMark(question.slug, m)}
            s={s}
          />
        </div>
        <div className="mt-3">
          <SpeechSettings speech={speech} s={s} />
        </div>
      </header>

      {question.spokenAnswer && (
        <section className="mb-8 rounded-xl border border-[var(--border)] bg-[var(--surface-soft)] p-5">
          <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
            <h2 className="text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--accent)]">
              {s.spokenAnswer}
            </h2>
            <SpeakButton
              id="spoken"
              text={question.spokenAnswer}
              label={s.listenAnswer}
              speech={speech}
              s={s}
              variant="solid"
            />
          </div>
          <p className="whitespace-pre-line text-[0.9375rem] leading-relaxed text-[var(--ink)]">
            {question.spokenAnswer}
          </p>
        </section>
      )}

      <section>
        <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
          <h2 className="text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.fullAnswer}
          </h2>
          <SpeakButton
            id="full"
            text={toSpeakableText(question.content)}
            label={s.listenFull}
            speech={speech}
            s={s}
          />
        </div>
        <MarkdownRenderer content={question.content} textSize="base" />
      </section>

      <nav className="mt-12 grid grid-cols-2 gap-3 border-t border-dashed border-[var(--border)] pt-6">
        {prev ? (
          <Link
            href={`/interview/${prev.slug}`}
            className="paper-card rounded-xl p-3 text-sm hover:border-[var(--accent)]"
          >
            <div className="mb-1 inline-flex items-center gap-1 text-[0.6875rem] text-[var(--ink-muted)]">
              <ArrowLeft className="h-3 w-3" /> {s.prev}
            </div>
            <div className="line-clamp-2 font-semibold text-[var(--ink)]">{prev.title}</div>
          </Link>
        ) : (
          <span />
        )}
        {next ? (
          <Link
            href={`/interview/${next.slug}`}
            className="paper-card rounded-xl p-3 text-right text-sm hover:border-[var(--accent)]"
          >
            <div className="mb-1 inline-flex items-center gap-1 text-[0.6875rem] text-[var(--ink-muted)]">
              {s.next} <ArrowRight className="h-3 w-3" />
            </div>
            <div className="line-clamp-2 font-semibold text-[var(--ink)]">{next.title}</div>
          </Link>
        ) : (
          <span />
        )}
      </nav>
    </article>
    </InterviewShell>
  );
}
