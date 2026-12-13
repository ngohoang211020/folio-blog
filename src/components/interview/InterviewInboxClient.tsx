"use client";

import React, { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { CheckCircle2, ExternalLink, Radar, RefreshCw, Sparkles, Trash2 } from "lucide-react";
import type { InterviewRadarConfig, InterviewRadarRun } from "@/lib/interview-radar";
import { INTERVIEW_REFERENCES } from "@/lib/interview-topics";
import type { InterviewQuestionMeta } from "@/lib/types";
import { InterviewShell } from "./InterviewShell";
import { DifficultyBadge, TopicBadge } from "./InterviewBits";
import { useLocale } from "../LocaleProvider";
import { interviewStrings } from "./interview-i18n";

type RadarView = Omit<InterviewRadarConfig, "seenUrls"> & { seenCount: number };

function fmt(iso: string | undefined, locale: string, never: string) {
  if (!iso) return never;
  return new Date(iso).toLocaleString(locale === "vi" ? "vi-VN" : "en-US", {
    month: "short",
    day: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
}

function runSummary(run: InterviewRadarRun, template: string) {
  return template
    .replace("{scanned}", String(run.scanned))
    .replace("{created}", String(run.created))
    .replace("{skipped}", String(run.skipped));
}

export function InterviewInboxClient({
  questions,
  drafts,
  radar: initialRadar,
  aiProvider,
  readOnly,
}: {
  questions: InterviewQuestionMeta[];
  drafts: InterviewQuestionMeta[];
  radar: RadarView;
  aiProvider: "claude" | "gemini" | null;
  readOnly: boolean;
}) {
  const { locale } = useLocale();
  const s = interviewStrings(locale);
  const router = useRouter();
  const [radar, setRadar] = useState(initialRadar);
  const [scanning, setScanning] = useState(false);
  const [busy, setBusy] = useState<string | null>(null);
  const [message, setMessage] = useState<string | null>(null);

  const saveConfig = async (patch: Partial<RadarView>) => {
    const res = await fetch("/api/interview/radar", {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(patch),
    });
    if (res.ok) {
      const data = (await res.json()) as { config: RadarView };
      setRadar(data.config);
    }
  };

  const scanNow = async () => {
    setScanning(true);
    setMessage(null);
    try {
      const res = await fetch("/api/interview/radar/run", { method: "POST" });
      const data = (await res.json()) as { run?: InterviewRadarRun; error?: string };
      if (data.run) {
        setMessage(runSummary(data.run, s.runResult));
        setRadar((r) => ({ ...r, lastRunAt: data.run!.finishedAt, history: [data.run!, ...r.history] }));
      } else {
        setMessage(data.error ?? "Scan failed");
      }
      router.refresh();
    } finally {
      setScanning(false);
    }
  };

  const publish = async (slug: string) => {
    setBusy(slug);
    await fetch(`/api/interview/${slug}`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ status: "published" }),
    });
    setBusy(null);
    router.refresh();
  };

  const discard = async (slug: string) => {
    if (!window.confirm(s.deleteDraftConfirm)) return;
    setBusy(slug);
    await fetch(`/api/interview/${slug}`, { method: "DELETE" });
    setBusy(null);
    router.refresh();
  };

  const aiConfigured = Boolean(aiProvider);
  const aiActive = aiConfigured && radar.useAi;
  const providerName = aiProvider === "gemini" ? "Gemini" : "Claude";

  return (
    <InterviewShell
      questions={questions}
      draftCount={drafts.length}
      active={{ section: "inbox" }}
      activeLabel={s.navInbox}
    >
      <header className="mb-6 border-b border-dashed border-[var(--border)] pb-6">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div className="max-w-2xl">
            <h1 className="flex items-center gap-3 font-serif text-3xl font-bold tracking-tight text-[var(--ink)] sm:text-4xl">
              <Radar className="h-7 w-7 text-[var(--accent)]" />
              {s.inboxTitle}
            </h1>
            <p className="mt-2 text-sm leading-relaxed text-[var(--ink-muted)]">{s.inboxSubtitle}</p>
          </div>
          {!readOnly && (
            <button
              type="button"
              onClick={scanNow}
              disabled={scanning}
              className="inline-flex items-center gap-1.5 rounded-lg border border-black/15 bg-[var(--accent)] px-3.5 py-2 text-sm font-semibold text-white shadow-[2px_2px_0_0_var(--shadow-color)] hover:bg-[var(--accent-hover)] disabled:opacity-60"
            >
              <RefreshCw className={`h-4 w-4 ${scanning ? "animate-spin" : ""}`} />
              {scanning ? s.scanning : s.scanNow}
            </button>
          )}
        </div>
        {message && (
          <p className="mt-3 rounded-lg bg-[var(--surface-soft)] px-3 py-2 font-mono text-xs text-[var(--ink)]">
            {message}
          </p>
        )}
      </header>

      {/* Settings */}
      <section className="paper-card mb-6 rounded-xl p-4 text-sm">
        <div className="flex flex-wrap items-center gap-x-6 gap-y-3">
          <label className="inline-flex items-center gap-2">
            <input
              type="checkbox"
              checked={radar.enabled}
              disabled={readOnly}
              onChange={(e) => saveConfig({ enabled: e.target.checked })}
            />
            <span className="font-semibold">{s.radarEnabled}</span>
          </label>
          <label className="inline-flex items-center gap-2">
            <span className="text-[var(--ink-muted)]">{s.every}</span>
            <select
              value={Math.round(radar.intervalMinutes / 60)}
              disabled={readOnly}
              onChange={(e) => saveConfig({ intervalMinutes: Number(e.target.value) * 60 })}
              className="rounded-md border border-[var(--border)] bg-[var(--surface)] px-2 py-1"
            >
              {[6, 12, 24, 48, 168].map((h) => (
                <option key={h} value={h}>
                  {h}
                  {s.hours}
                </option>
              ))}
            </select>
          </label>
          <label className="inline-flex items-center gap-2">
            <span className="text-[var(--ink-muted)]">{s.perRun}</span>
            <select
              value={radar.maxPerRun}
              disabled={readOnly}
              onChange={(e) => saveConfig({ maxPerRun: Number(e.target.value) })}
              className="rounded-md border border-[var(--border)] bg-[var(--surface)] px-2 py-1"
            >
              {[1, 2, 3, 4, 5, 6, 8, 10].map((n) => (
                <option key={n} value={n}>
                  {n}
                </option>
              ))}
            </select>
          </label>
          <label className="inline-flex items-center gap-2">
            <input
              type="checkbox"
              checked={radar.useAi}
              disabled={readOnly || !aiConfigured}
              onChange={(e) => saveConfig({ useAi: e.target.checked })}
            />
            <span className="font-semibold">{s.useAi.replace("{provider}", aiConfigured ? providerName : "AI")}</span>
          </label>
        </div>
        <p
          className={`mt-3 flex items-start gap-1.5 text-xs ${
            aiActive ? "text-emerald-700 dark:text-emerald-400" : "text-[var(--ink-muted)]"
          }`}
        >
          <Sparkles className="mt-0.5 h-3.5 w-3.5 shrink-0" />
          {(aiActive ? s.aiOn : aiConfigured ? s.aiDisabled : s.aiOff).replace("{provider}", providerName)}
        </p>
        <p className="mt-1 font-mono text-[0.6875rem] text-[var(--ink-muted)]">
          {s.lastRun}: {fmt(radar.lastRunAt, locale, s.never)} · {s.nextRun}:{" "}
          {radar.enabled ? fmt(radar.nextRunAt, locale, "—") : "—"}
        </p>
      </section>

      {/* Drafts */}
      {drafts.length === 0 ? (
        <p className="paper-card mb-8 rounded-xl p-8 text-center text-sm text-[var(--ink-muted)]">
          {s.emptyInbox}
        </p>
      ) : (
        <ul className="mb-8 space-y-3">
          {drafts.map((q) => (
            <li key={q.slug} className="paper-card rounded-xl p-4">
              <div className="mb-2 flex flex-wrap items-center gap-1.5">
                <TopicBadge topic={q.topic} locale={locale} />
                <DifficultyBadge level={q.difficulty} s={s} />
                {q.sourceName && (
                  <span className="text-[0.6875rem] text-[var(--ink-muted)]">· {q.sourceName}</span>
                )}
                <span className="ml-auto font-mono text-[0.625rem] text-[var(--ink-muted)]">
                  {fmt(q.createdAt, locale, "")}
                </span>
              </div>
              <Link
                href={`/interview/${q.slug}`}
                className="block font-serif text-lg font-bold leading-snug text-[var(--ink)] hover:text-[var(--accent)]"
              >
                {q.title}
              </Link>
              {q.spokenAnswer && (
                <p className="mt-1 line-clamp-2 text-sm text-[var(--ink-muted)]">{q.spokenAnswer}</p>
              )}
              <div className="mt-3 flex flex-wrap items-center gap-2 text-xs">
                {q.sourceUrl && (
                  <a
                    href={q.sourceUrl}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex items-center gap-1 text-[var(--ink-muted)] hover:text-[var(--accent)]"
                  >
                    <ExternalLink className="h-3.5 w-3.5" />
                    {s.source}
                  </a>
                )}
                {!readOnly && (
                  <span className="ml-auto flex items-center gap-2">
                    <Link
                      href={`/interview/edit/${q.slug}`}
                      className="rounded-md border border-[var(--border)] px-2 py-1 hover:text-[var(--ink)]"
                    >
                      {s.edit}
                    </Link>
                    <button
                      type="button"
                      disabled={busy === q.slug}
                      onClick={() => discard(q.slug)}
                      className="inline-flex items-center gap-1 rounded-md border border-[var(--border)] px-2 py-1 hover:border-rose-500 hover:text-rose-600 disabled:opacity-50"
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                      {s.discard}
                    </button>
                    <button
                      type="button"
                      disabled={busy === q.slug}
                      onClick={() => publish(q.slug)}
                      className="inline-flex items-center gap-1 rounded-md bg-emerald-600 px-2.5 py-1 font-semibold text-white hover:bg-emerald-700 disabled:opacity-50"
                    >
                      <CheckCircle2 className="h-3.5 w-3.5" />
                      {s.publish}
                    </button>
                  </span>
                )}
              </div>
            </li>
          ))}
        </ul>
      )}

      <div className="grid gap-6 lg:grid-cols-2">
        {/* Sources */}
        <section>
          <h2 className="mb-2 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.sourcesTitle}
          </h2>
          <ul className="paper-card divide-y divide-[var(--border)] rounded-xl text-sm">
            {radar.sources.map((src) => (
              <li key={src.id} className="flex items-center gap-2 px-3 py-2">
                <input
                  type="checkbox"
                  checked={src.enabled}
                  disabled={readOnly}
                  onChange={(e) =>
                    saveConfig({
                      sources: radar.sources.map((x) =>
                        x.id === src.id ? { ...x, enabled: e.target.checked } : x
                      ),
                    })
                  }
                />
                <span className="min-w-0 flex-1 truncate">{src.name}</span>
                <TopicBadge topic={src.topic} locale={locale} />
              </li>
            ))}
          </ul>
          <h2 className="mb-2 mt-5 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.references}
          </h2>
          <ul className="space-y-1 text-sm">
            {INTERVIEW_REFERENCES.map((r) => (
              <li key={r.url}>
                <a
                  href={r.url}
                  target="_blank"
                  rel="noreferrer"
                  className="font-semibold text-[var(--accent)] hover:underline"
                >
                  {r.name} ↗
                </a>
                <span className="text-[var(--ink-muted)]"> · {r.note[locale]}</span>
              </li>
            ))}
          </ul>
        </section>

        {/* History */}
        <section>
          <h2 className="mb-2 font-mono text-[0.6875rem] font-bold uppercase tracking-widest text-[var(--ink-muted)]">
            {s.historyTitle}
          </h2>
          {radar.history.length === 0 ? (
            <p className="text-sm text-[var(--ink-muted)]">{s.never}</p>
          ) : (
            <ul className="paper-card divide-y divide-[var(--border)] rounded-xl text-xs">
              {radar.history.slice(0, 10).map((run) => (
                <li key={run.id} className="px-3 py-2">
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-mono">{fmt(run.finishedAt, locale, "")}</span>
                    <span className="rounded bg-[var(--surface-soft)] px-1.5 font-mono text-[0.625rem] uppercase">
                      {run.trigger}
                      {run.usedAi ? ` · ${run.aiProvider === "gemini" ? "Gemini" : run.aiProvider === "claude" ? "Claude" : "AI"}` : ""}
                    </span>
                  </div>
                  <div className="mt-0.5 text-[var(--ink-muted)]">{runSummary(run, s.runResult)}</div>
                  {run.errors.length > 0 && (
                    <div className="mt-0.5 truncate text-rose-600" title={run.errors.join("\n")}>
                      {run.errors[0]}
                    </div>
                  )}
                </li>
              ))}
            </ul>
          )}
        </section>
      </div>
    </InterviewShell>
  );
}
