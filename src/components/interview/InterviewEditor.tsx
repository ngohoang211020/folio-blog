"use client";

import React, { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { INTERVIEW_TOPICS } from "@/lib/interview-topics";
import type {
  InterviewDifficulty,
  InterviewKind,
  InterviewQuestion,
  InterviewTopic,
} from "@/lib/types";
import { MarkdownRenderer } from "../markdown/MarkdownRenderer";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";

const field =
  "w-full rounded-lg border border-[var(--border)] bg-[var(--bg)] px-3 py-2 text-sm text-[var(--ink)] outline-none focus:border-[var(--accent)]";
const labelCls = "mb-1 block text-xs font-semibold text-[var(--ink-muted)]";

export function InterviewEditor({
  initial,
  readOnly,
  defaultTopic,
}: {
  defaultTopic?: string;
  initial?: InterviewQuestion;
  readOnly: boolean;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const router = useRouter();

  const [title, setTitle] = useState(initial?.title ?? "");
  const [topic, setTopic] = useState<InterviewTopic>(
    initial?.topic ?? (defaultTopic as InterviewTopic | undefined) ?? "core-java"
  );
  const [kind, setKind] = useState<InterviewKind>(
    initial?.kind ?? (defaultTopic === "coding" ? "coding" : "concept")
  );
  const [difficulty, setDifficulty] = useState<InterviewDifficulty>(
    initial?.difficulty ?? "medium"
  );
  const [tags, setTags] = useState(initial?.tags.join(", ") ?? "");
  const [order, setOrder] = useState(String(initial?.order ?? 100));
  const [spokenAnswer, setSpokenAnswer] = useState(initial?.spokenAnswer ?? "");
  const [content, setContent] = useState(initial?.content ?? "");
  const [leetcodeUrl, setLeetcodeUrl] = useState(initial?.leetcodeUrl ?? "");
  const [complexity, setComplexity] = useState(initial?.complexity ?? "");
  const [preview, setPreview] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const onSave = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setError(null);
    const payload = {
      title,
      topic,
      kind,
      difficulty,
      tags: tags.split(",").map((t) => t.trim()).filter(Boolean),
      order: Number(order),
      spokenAnswer,
      content,
      leetcodeUrl,
      complexity,
    };
    const res = await fetch(initial ? `/api/interview/${initial.slug}` : "/api/interview", {
      method: initial ? "PUT" : "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });
    const data = (await res.json().catch(() => ({}))) as {
      question?: InterviewQuestion;
      error?: string;
    };
    if (!res.ok || !data.question) {
      setError(data.error ?? `HTTP ${res.status}`);
      setSaving(false);
      return;
    }
    router.push(`/interview/${data.question.slug}`);
    router.refresh();
  };

  return (
    <main className="mx-auto max-w-4xl px-4 py-8 pb-24 sm:px-6 lg:px-8">
      <h1 className="mb-6 font-serif text-3xl font-bold text-[var(--ink)]">
        {initial ? s.editorEdit : s.editorNew}
      </h1>
      {readOnly && (
        <p className="mb-4 rounded-lg bg-amber-100 px-3 py-2 text-sm text-amber-900">{s.readOnly}</p>
      )}
      <form onSubmit={onSave} className="space-y-4">
        <div>
          <label className={labelCls}>{s.fQuestion}</label>
          <input value={title} onChange={(e) => setTitle(e.target.value)} className={field} required />
        </div>
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
          <div>
            <label className={labelCls}>{s.fTopic}</label>
            <select
              value={topic}
              onChange={(e) => {
                const next = e.target.value as InterviewTopic;
                setTopic(next);
                if (next === "coding") setKind("coding");
              }}
              className={field}
            >
              {INTERVIEW_TOPICS.map((t) => (
                <option key={t.slug} value={t.slug}>
                  {t.label[locale]}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className={labelCls}>{s.fKind}</label>
            <select value={kind} onChange={(e) => setKind(e.target.value as InterviewKind)} className={field}>
              <option value="concept">{s.kindConcept}</option>
              <option value="coding">{s.kindCoding}</option>
            </select>
          </div>
          <div>
            <label className={labelCls}>{s.fDifficulty}</label>
            <select
              value={difficulty}
              onChange={(e) => setDifficulty(e.target.value as InterviewDifficulty)}
              className={field}
            >
              <option value="easy">{s.easy}</option>
              <option value="medium">{s.medium}</option>
              <option value="hard">{s.hard}</option>
            </select>
          </div>
          <div>
            <label className={labelCls}>{s.fOrder}</label>
            <input type="number" value={order} onChange={(e) => setOrder(e.target.value)} className={field} />
          </div>
        </div>
        <div>
          <label className={labelCls}>{s.fTags}</label>
          <input value={tags} onChange={(e) => setTags(e.target.value)} className={field} />
        </div>
        {kind === "coding" && (
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div>
              <label className={labelCls}>{s.fLeetcode}</label>
              <input value={leetcodeUrl} onChange={(e) => setLeetcodeUrl(e.target.value)} className={field} />
            </div>
            <div>
              <label className={labelCls}>{s.fComplexity}</label>
              <input
                value={complexity}
                onChange={(e) => setComplexity(e.target.value)}
                placeholder="O(n) time · O(1) space"
                className={field}
              />
            </div>
          </div>
        )}
        <div>
          <label className={labelCls}>{s.fSpoken}</label>
          <textarea
            value={spokenAnswer}
            onChange={(e) => setSpokenAnswer(e.target.value)}
            rows={5}
            className={field}
          />
        </div>
        <div>
          <div className="mb-1 flex items-center justify-between">
            <label className={labelCls}>{s.fContent}</label>
            <button
              type="button"
              onClick={() => setPreview((v) => !v)}
              className="text-xs font-semibold text-[var(--accent)]"
            >
              {preview ? s.write : s.preview}
            </button>
          </div>
          {preview ? (
            <div className="paper-card rounded-xl p-4">
              <MarkdownRenderer content={content} textSize="base" />
            </div>
          ) : (
            <textarea
              value={content}
              onChange={(e) => setContent(e.target.value)}
              rows={18}
              className={`${field} font-mono text-[0.8125rem]`}
            />
          )}
        </div>
        {error && <p className="text-sm text-rose-600">{error}</p>}
        <div className="flex items-center gap-2">
          <button
            type="submit"
            disabled={saving || readOnly}
            className="rounded-lg border border-black/15 bg-[var(--accent)] px-4 py-2 text-sm font-semibold text-white hover:bg-[var(--accent-hover)] disabled:opacity-50"
          >
            {saving ? s.saving : s.save}
          </button>
          <Link
            href={initial ? `/interview/${initial.slug}` : "/interview"}
            className="rounded-lg border border-[var(--border)] px-4 py-2 text-sm text-[var(--ink)]"
          >
            {s.cancel}
          </Link>
        </div>
      </form>
    </main>
  );
}
